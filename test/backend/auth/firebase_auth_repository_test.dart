// ignore_for_file: subtype_of_sealed_class, prefer_initializing_formals
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/data/models/auth_exception.dart';
import 'package:smartnest/features/auth/data/models/auth_state.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:smartnest/features/auth/services/firebase_auth_service.dart';

// --- Test Fakes ---

class FakeIdTokenResult extends Fake implements IdTokenResult {
  final Map<String, dynamic> _claims;
  FakeIdTokenResult(this._claims);

  @override
  Map<String, dynamic>? get claims => _claims;
}

class FakeUser extends Fake implements User {
  final String _uid;
  final String _email;
  final String _displayName;
  Map<String, dynamic>? claims;
  bool shouldFailReload = false;
  String reloadErrorCode = 'user-disabled';

  FakeUser({
    String uid = 'test_uid_101',
    String email = 'test@smartnest.com',
    String displayName = 'Kasuni Perera',
    this.claims,
  }) : _uid = uid,
       _email = email,
       _displayName = displayName;

  @override
  String get uid => _uid;

  @override
  String? get email => _email;

  @override
  String? get displayName => _displayName;

  @override
  Future<IdTokenResult> getIdTokenResult([bool forceRefresh = false]) async {
    return FakeIdTokenResult(claims ?? {});
  }

  @override
  Future<void> reload() async {
    if (shouldFailReload) {
      throw FirebaseAuthException(code: reloadErrorCode);
    }
  }

  @override
  Future<void> updateDisplayName(String? name) async {}
}

class FakeUserCredential extends Fake implements UserCredential {
  final User _user;
  FakeUserCredential(this._user);

  @override
  User get user => _user;
}

class FakeFirebaseAuth extends Fake implements FirebaseAuth {
  FakeUser? _currentUser;
  final StreamController<User?> _authController =
      StreamController<User?>.broadcast();
  final StreamController<User?> _tokenController =
      StreamController<User?>.broadcast();

  bool shouldFailSignIn = false;
  String signInErrorCode = 'invalid-credential';
  bool shouldFailCreate = false;
  String createErrorCode = 'email-already-in-use';

  FakeFirebaseAuth({FakeUser? initialUser}) : _currentUser = initialUser;

  @override
  User? get currentUser => _currentUser;

  @override
  Stream<User?> authStateChanges() => _authController.stream;

  @override
  Stream<User?> idTokenChanges() => _tokenController.stream;

  void emitUser(FakeUser? user) {
    _currentUser = user;
    if (!_authController.isClosed) _authController.add(user);
    if (!_tokenController.isClosed) _tokenController.add(user);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (shouldFailSignIn) {
      throw FirebaseAuthException(code: signInErrorCode);
    }
    final user = _currentUser ?? FakeUser(email: email);
    emitUser(user);
    return FakeUserCredential(user);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (shouldFailCreate) {
      throw FirebaseAuthException(code: createErrorCode);
    }
    final user = FakeUser(email: email);
    emitUser(user);
    return FakeUserCredential(user);
  }

  @override
  Future<void> signOut() async {
    emitUser(null);
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {}

  void dispose() {
    _authController.close();
    _tokenController.close();
  }
}

class FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  final Map<String, dynamic>? _data;
  final bool _exists;

  FakeDocumentSnapshot(this._data, {bool exists = true}) : _exists = exists;

  @override
  bool get exists => _exists;

  @override
  Map<String, dynamic>? data() => _data;
}

class FakeDocumentReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  final FakeFirebaseFirestore _store;
  final String _docId;

  FakeDocumentReference(this._store, this._docId);

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    final data = _store._data[_docId];
    return FakeDocumentSnapshot(data, exists: data != null);
  }

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) async* {
    yield await get();
    yield* _store.changes.stream
        .where((id) => id == _docId)
        .asyncMap((_) => get());
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    if (options?.merge == true && _store._data.containsKey(_docId)) {
      _store._data[_docId] = {..._store._data[_docId]!, ...data};
    } else {
      _store._data[_docId] = data;
    }
  }
}

class FakeCollectionReference extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  final FakeFirebaseFirestore _store;

  FakeCollectionReference(this._store);

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    return FakeDocumentReference(_store, path ?? 'auto_id');
  }
}

class FakeFirebaseFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> _data = {};
  final changes = StreamController<String>.broadcast();

  void seedUser(String uid, Map<String, dynamic> data) {
    _data[uid] = data;
    changes.add(uid);
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return FakeCollectionReference(this);
  }
}

// --- Tests ---

void main() {
  late FakeFirebaseAuth fakeAuth;
  late FakeFirebaseFirestore fakeFirestore;
  late FirebaseAuthService authService;
  late FirebaseAuthRepository repository;

  setUp(() {
    fakeAuth = FakeFirebaseAuth();
    fakeFirestore = FakeFirebaseFirestore();
    authService = FirebaseAuthService(auth: fakeAuth, firestore: fakeFirestore);
    repository = FirebaseAuthRepository(
      auth: fakeAuth,
      firestore: fakeFirestore,
      service: authService,
    );
  });

  tearDown(() {
    repository.dispose();
    fakeAuth.dispose();
    fakeFirestore.changes.close();
  });

  test(
    'profile edits and classroom assignments update without signing in again',
    () async {
      final user = FakeUser(
        uid: 'live_teacher',
        claims: {'role': 'teacher', 'nurseryId': 'nursery_01'},
      );
      fakeFirestore.seedUser(user.uid, {
        'fullName': 'First Name',
        'role': 'teacher',
        'nurseryId': 'nursery_01',
      });
      fakeAuth.emitUser(user);
      await repository.login(
        'test@smartnest.com',
        'ValidPass123!',
        delay: Duration.zero,
      );
      await Future<void>.delayed(Duration.zero);
      final updated = repository.userProfileStream.firstWhere(
        (profile) => profile?.fullName == 'Updated Name',
      );
      fakeFirestore.seedUser(user.uid, {
        'fullName': 'Updated Name',
        'role': 'teacher',
        'nurseryId': 'nursery_01',
        'assignedClassroomIds': ['class_01'],
      });
      expect((await updated)!.assignedClassroomIds, ['class_01']);
      expect(repository.currentUser?.fullName, 'Updated Name');
    },
  );

  group('Signed-out state tests', () {
    test('Initial repository state without user is unauthenticated', () async {
      final state = await repository.initialize(delay: Duration.zero);
      expect(state.isUnauthenticated, isTrue);
      expect(state.currentUser, isNull);
      expect(repository.isLoggedIn, isFalse);
    });

    test(
      'logout clears user, sets unauthenticated, and notifies streams',
      () async {
        final user = FakeUser(
          uid: 'user_active',
          claims: {'role': 'parent', 'nurseryId': 'nursery_01'},
        );
        fakeAuth.emitUser(user);

        // Verify sign in
        await repository.login(
          'test@smartnest.com',
          'ValidPass123!',
          delay: Duration.zero,
        );
        expect(repository.isLoggedIn, isTrue);

        // Listen for unauthenticated emission
        final authStateFuture = repository.authStateStream.firstWhere(
          (s) => s.isUnauthenticated,
        );
        final profileFuture = repository.userProfileStream.firstWhere(
          (p) => p == null,
        );

        await repository.logout();

        final emittedState = await authStateFuture;
        final emittedProfile = await profileFuture;

        expect(emittedState.isUnauthenticated, isTrue);
        expect(emittedProfile, isNull);
        expect(repository.currentUser, isNull);
        expect(repository.isLoggedIn, isFalse);
      },
    );
  });

  group('Missing and Malformed Claims Tests (RBAC Quarantine)', () {
    test(
      'Missing claims on login sets pendingRole and NEVER defaults to Parent',
      () async {
        final unverifiedUser = FakeUser(
          uid: 'uid_no_claims',
          email: 'unclaimed@smartnest.com',
          displayName: 'Unclaimed User',
          claims: {},
        );
        fakeAuth.emitUser(unverifiedUser);

        final user = await repository.login(
          'unclaimed@smartnest.com',
          'ValidPass123!',
          delay: Duration.zero,
        );

        expect(repository.state.status, equals(AuthStatus.pendingRole));
        expect(repository.state.isPendingRole, isTrue);
        expect(repository.state.isAuthenticated, isFalse);
        expect(user.isRoleVerified, isFalse);
        expect(user.isPendingApproval, isTrue);
        expect(user.accountStatus, equals('Pending Verification'));
      },
    );

    test('Malformed/unrecognized claim role sets pendingRole and NEVER defaults to Parent', () async {
      final hackerUser = FakeUser(
        uid: 'uid_hacker',
        email: 'hacker@attack.com',
        displayName: 'Intruder',
        claims: {'role': 'superadmin', 'nurseryId': 'nursery_01'},
      );
      fakeAuth.emitUser(hackerUser);

      final user = await repository.login(
        'hacker@attack.com',
        'ValidPass123!',
        delay: Duration.zero,
      );

      expect(repository.state.status, equals(AuthStatus.pendingRole));
      expect(repository.state.isPendingRole, isTrue);
      expect(repository.state.isAuthenticated, isFalse);
      expect(user.isRoleVerified, isFalse);
      expect(user.isPendingApproval, isTrue);
    });

    test('Valid claim role successfully authenticates user', () async {
      final verifiedTeacher = FakeUser(
        uid: 'uid_teacher_01',
        email: 'teacher@smartnest.demo',
        displayName: 'Teacher Dushmanthi',
        claims: {
          'role': 'teacher',
          'nurseryId': 'nursery_colombo_01',
          'assignedClassroomIds': ['class_01'],
        },
      );
      fakeAuth.emitUser(verifiedTeacher);

      final user = await repository.login(
        'teacher@smartnest.demo',
        'ValidPass123!',
        delay: Duration.zero,
      );

      expect(repository.state.status, equals(AuthStatus.authenticated));
      expect(repository.state.isAuthenticated, isTrue);
      expect(user.isRoleVerified, isTrue);
      expect(user.role, equals(UserRole.teacher));
      expect(user.nurseryId, equals('nursery_colombo_01'));
      expect(user.accountStatus, equals('Active'));
    });
  });

  group('Account-Disabled & Network Failure Tests', () {
    test('Catches user-disabled on login, sets error state and throws AuthException', () async {
      fakeAuth.shouldFailSignIn = true;
      fakeAuth.signInErrorCode = 'user-disabled';

      try {
        await repository.login(
          'disabled@smartnest.com',
          'AnyPassword!',
          delay: Duration.zero,
        );
        fail('Should have thrown AuthException');
      } on AuthException catch (e) {
        expect(e.message, contains('disabled'));
      }

      expect(repository.state.status, equals(AuthStatus.error));
      expect(repository.state.errorMessage, contains('disabled'));
    });

    test('Catches network-request-failed on login, sets error state and throws AuthException', () async {
      fakeAuth.shouldFailSignIn = true;
      fakeAuth.signInErrorCode = 'network-request-failed';

      try {
        await repository.login(
          'offline@smartnest.com',
          'AnyPassword!',
          delay: Duration.zero,
        );
        fail('Should have thrown AuthException');
      } on AuthException catch (e) {
        expect(e.message, contains('Network connection failed'));
      }

      expect(repository.state.status, equals(AuthStatus.error));
      expect(
        repository.state.errorMessage,
        contains('Network connection failed'),
      );
    });
  });

  group('Session Refresh & Token Claims Lifecycle Tests', () {
    test('refreshSession transitions user from pendingRole to authenticated when admin issues claims', () async {
      final user = FakeUser(
        uid: 'uid_awaiting_approval',
        email: 'awaiting@smartnest.com',
        displayName: 'Awaiting User',
        claims: {},
      );
      fakeAuth.emitUser(user);

      await repository.login(
        'awaiting@smartnest.com',
        'Pass123!',
        delay: Duration.zero,
      );
      expect(repository.state.status, equals(AuthStatus.pendingRole));
      expect(repository.state.isAuthenticated, isFalse);

      // Admin issues claims in Firebase Admin SDK
      user.claims = {'role': 'parent', 'nurseryId': 'nursery_colombo_01'};

      final refreshedState = await repository.refreshSession();

      expect(refreshedState.status, equals(AuthStatus.authenticated));
      expect(refreshedState.isAuthenticated, isTrue);
      expect(refreshedState.currentUser?.role, equals(UserRole.parent));
      expect(refreshedState.currentUser?.isRoleVerified, isTrue);
      expect(
        refreshedState.currentUser?.nurseryId,
        equals('nursery_colombo_01'),
      );
    });

    test('refreshSession catches disabled user during reload and terminates session', () async {
      final user = FakeUser(
        uid: 'uid_to_be_disabled',
        email: 'soon_disabled@smartnest.com',
        claims: {'role': 'parent', 'nurseryId': 'nursery_01'},
      );
      fakeAuth.emitUser(user);

      await repository.login(
        'soon_disabled@smartnest.com',
        'Pass123!',
        delay: Duration.zero,
      );
      expect(repository.state.isAuthenticated, isTrue);

      // Server disables user
      user.shouldFailReload = true;
      user.reloadErrorCode = 'user-disabled';

      final refreshedState = await repository.refreshSession();

      expect(refreshedState.status, equals(AuthStatus.error));
      expect(refreshedState.errorMessage, contains('disabled'));
      expect(repository.currentUser, isNull);
    });
  });

  group('Public Self-Registration Security Tests', () {
    test(
      'Reject self-registration for administrator role with AuthException',
      () async {
        try {
          await repository.register(
            fullName: 'Malicious Admin Wannabe',
            email: 'wannabe@evil.com',
            requestedRole: UserRole.admin,
            phoneNumber: '+94 77 000 0000',
            password: 'SecretPassword123!',
            delay: Duration.zero,
          );
          fail('Should reject admin registration');
        } on AuthException catch (e) {
          expect(
            e.message,
            contains(
              'Administrator accounts cannot be created through public registration',
            ),
          );
        }
      },
    );

    test('Self-registration assigns pending verification status without privileged claims', () async {
      final newUser = await repository.register(
        fullName: 'Kamal Silva',
        email: 'kamal@smartnest.demo',
        requestedRole: UserRole.parent,
        phoneNumber: '+94 77 345 6789',
        password: 'ValidPassword123!',
        childName: 'Sunil Silva',
        autoSignIn: true,
        delay: Duration.zero,
      );

      expect(newUser.fullName, equals('Kamal Silva'));
      expect(newUser.isRoleVerified, isFalse);
      expect(newUser.accountStatus, equals('Pending Verification'));
      expect(repository.state.status, equals(AuthStatus.pendingRole));
      expect(repository.state.isAuthenticated, isFalse);
    });
  });

  group('Stream Reactivity Tests', () {
    test('tokenClaimsStream emits claims updates', () async {
      final user = FakeUser(
        uid: 'user_stream_test',
        claims: {'role': 'teacher', 'nurseryId': 'nursery_kandy'},
      );

      final claimsExpectation = expectLater(
        repository.tokenClaimsStream,
        emits(equals({'role': 'teacher', 'nurseryId': 'nursery_kandy'})),
      );

      fakeAuth.emitUser(user);
      await claimsExpectation;
    });

    test('userProfileStream emits profile updates', () async {
      final user = FakeUser(
        uid: 'user_stream_test_2',
        displayName: 'Profile Stream Tester',
        claims: {'role': 'parent', 'nurseryId': 'nursery_galle'},
      );

      final profileExpectation = expectLater(
        repository.userProfileStream,
        emits(isNotNull),
      );

      fakeAuth.emitUser(user);
      await profileExpectation;
    });
  });
}
