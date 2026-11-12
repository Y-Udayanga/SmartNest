import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../auth/data/repositories/mock_auth_repository.dart';
import 'admin_repository.dart';

class AdminIdentity {
  const AdminIdentity({
    required this.uid,
    required this.fullName,
    required this.email,
    this.avatarEmoji = '👩‍💼',
  });
  final String uid, fullName, email, avatarEmoji;
}

/// Identity is display data. Only verified claims in AdminRepository authorize
/// nursery reads and writes; an employment title or displayed name cannot do so.
abstract class AdminAccountRepository extends ChangeNotifier {
  static final defaultInstance = forAdmin(AdminRepository.instance);
  static AdminAccountRepository forAdmin(AdminRepository repository) =>
      repository is MockAdminRepository
      ? DemoAdminAccountRepository()
      : FirebaseAdminAccountRepository(FirebaseAuth.instance);

  AdminIdentity? get identity;
  Future<void> signOut();
}

class FirebaseAdminAccountRepository extends AdminAccountRepository {
  FirebaseAdminAccountRepository(this.auth) {
    _read(auth.currentUser);
    _subscription = auth.userChanges().listen(
      _read,
      onError: (Object _) => _read(null),
    );
  }
  final FirebaseAuth auth;
  StreamSubscription<User?>? _subscription;
  AdminIdentity? _identity;
  bool _disposed = false;
  @override
  AdminIdentity? get identity => _identity;
  void _read(User? user) {
    if (_disposed) return;
    _identity = user == null
        ? null
        : AdminIdentity(
            uid: user.uid,
            fullName: user.displayName?.trim().isNotEmpty == true
                ? user.displayName!
                : 'Nursery Administrator',
            email: user.email ?? '',
          );
    notifyListeners();
  }

  @override
  Future<void> signOut() => auth.signOut();
  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

/// The only bridge to the existing demo auth repository. Never selected in live mode.
class DemoAdminAccountRepository extends AdminAccountRepository {
  DemoAdminAccountRepository() {
    MockAuthRepository.instance.addListener(notifyListeners);
  }
  @override
  AdminIdentity get identity {
    final user =
        MockAuthRepository.instance.currentUser ?? MockAuthRepository.demoAdmin;
    return AdminIdentity(
      uid: user.id,
      fullName: user.fullName,
      email: user.email,
      avatarEmoji: user.avatarEmoji,
    );
  }

  @override
  Future<void> signOut() async {
    await MockAuthRepository.instance.logout();
  }

  @override
  void dispose() {
    MockAuthRepository.instance.removeListener(notifyListeners);
    super.dispose();
  }
}
