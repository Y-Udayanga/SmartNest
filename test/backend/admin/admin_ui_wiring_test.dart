import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smartnest/features/admin/data/models/admin_models.dart';
import 'package:smartnest/features/admin/data/repositories/admin_account_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_main_scaffold.dart';
import 'package:smartnest/features/admin/presentation/widgets/admin_scope.dart';
import 'package:smartnest/features/admin/presentation/widgets/fee_forms.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  test(
    'live identity updates and logout use Firebase Auth without demo fallback',
    () async {
      final auth = _FirebaseAuth();
      final account = FirebaseAdminAccountRepository(auth);
      expect(account.identity, isNull);
      auth.changes.add(_User('verified-uid', 'Verified Admin'));
      await Future<void>.delayed(Duration.zero);
      expect(account.identity!.uid, 'verified-uid');
      expect(account.identity!.fullName, 'Verified Admin');
      await account.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(auth.signOutCalls, 1);
      expect(account.identity, isNull);
      account.dispose();
      await auth.changes.close();
    },
  );
  testWidgets('compact admin dashboard fits the supported viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = MockAdminRepository();
    await tester.pumpWidget(
      MaterialApp(home: AdminMainScaffold(repository: repository)),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    repository.dispose();
  });
  testWidgets(
    'dashboard, profile and logout use injected owned account and repository',
    (tester) async {
      final repository = _Repository(), account = _Account();
      await tester.pumpWidget(
        MaterialApp(
          home: AdminMainScaffold(
            repository: repository,
            account: account,
            reportingCall: (_) async => _summary,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Scoped Administrator'), findsWidgets);
      expect(find.textContaining('Dr. Sarah Jenkins'), findsNothing);
      await tester.tap(find.byKey(const Key('admin_profile_button')));
      await tester.pumpAndSettle();
      expect(find.text('Owned Nursery'), findsOneWidget);
      expect(find.text('scoped@example.test'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin_logout_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_logout_button')));
      await tester.pumpAndSettle();
      expect(account.signOutCalls, 1);
      expect(find.text('Sign out failed. Please retry.'), findsOneWidget);
      repository.failure = const AdminRepositoryException(
        AdminErrorCode.permissionDenied,
      );
      repository.notifyListeners();
      await tester.pumpAndSettle();
      expect(
        find.text('You do not have access to these nursery records.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Welcome, Scoped Administrator'),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
      repository.dispose();
      account.dispose();
    },
  );

  testWidgets(
    'fee sheets inherit the scoped adapter and hide data after session changes',
    (tester) async {
      final repository = _Repository(), account = _Account();
      await tester.pumpWidget(
        MaterialApp(
          home: AdminScope(
            repository: repository,
            account: account,
            child: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () => showAdminBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => const InvoiceForm(),
                  ),
                  child: const Text('Open invoice'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open invoice'));
      await tester.pumpAndSettle();
      expect(
        find.text('No active students available. Register a student first.'),
        findsOneWidget,
      );
      repository.revision++;
      repository.notifyListeners();
      await tester.pumpAndSettle();
      expect(
        find.text('No active students available. Register a student first.'),
        findsNothing,
      );
      expect(
        find.text('Your session changed. Close this view and reopen it.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      repository.dispose();
      account.dispose();
    },
  );
}

class _Repository extends AdminRepository {
  int revision = 0;
  AdminRepositoryException? failure;
  @override
  int get sessionRevision => revision;
  @override
  AdminRepositoryException? get error => failure;
  @override
  NurseryModel get nursery => const NurseryModel(
    id: 'owned',
    name: 'Owned Nursery',
    tagline: '',
    address: '',
    phone: '',
    email: '',
    website: '',
    principalName: '',
    licenseNumber: '',
  );
}

class _Account extends AdminAccountRepository {
  int signOutCalls = 0;
  @override
  AdminIdentity get identity => const AdminIdentity(
    uid: 'verified-admin',
    fullName: 'Scoped Administrator',
    email: 'scoped@example.test',
  );
  @override
  Future<void> signOut() async {
    signOutCalls++;
    throw StateError('Test auth is unavailable');
  }
}

final _summary = <String, Object?>{
  'nurseryId': 'owned',
  'currency': 'LKR',
  'timezone': 'Asia/Colombo',
  'generatedAt': '2026-11-12T00:00:00Z',
  'enrollment': {'total': 0, 'newInPeriod': 0, 'byStatus': <String, int>{}},
  'staff': {
    'total': 0,
    'byStatus': <String, int>{},
    'activeByJobTitle': <String, int>{},
  },
  'classrooms': {
    'total': 0,
    'active': 0,
    'capacity': 0,
    'occupied': 0,
    'available': 0,
    'overCapacity': 0,
    'activeStudentsOutsideActiveRooms': 0,
  },
  'invoices': {
    'count': 0,
    'voidedCount': 0,
    'billedMinor': 0,
    'paidMinor': 0,
    'outstandingMinor': 0,
    'overdueMinor': 0,
    'receiptsMinor': 0,
    'retainedVoidedMinor': 0,
  },
  'observations': {
    'availability': 'unavailable',
    'explanation': 'Observation evidence is unavailable.',
  },
};

class _FirebaseAuth extends Fake implements FirebaseAuth {
  final changes = StreamController<User?>();
  int signOutCalls = 0;
  @override
  User? get currentUser => null;
  @override
  Stream<User?> userChanges() => changes.stream;
  @override
  Future<void> signOut() async {
    signOutCalls++;
    changes.add(null);
  }
}

class _User extends Fake implements User {
  _User(this.uid, this.displayName);
  @override
  final String uid;
  @override
  final String displayName;
  @override
  String get email => 'verified@example.test';
}
