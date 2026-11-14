import 'package:flutter/material.dart';

import '../../data/models/auth_state.dart';
import '../../data/models/user_profile_model.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/auth_repository.dart';

/// Context container holding verified signed-in state for consumption by module subtrees.
class AuthenticatedContext {
  final UserProfileModel user;
  final Map<String, dynamic>? claims;

  const AuthenticatedContext({required this.user, this.claims});

  String get uid => user.id;
  UserRole get role => user.role;
  String? get nurseryId => user.nurseryId;
  List<String> get linkedStudentIds => user.linkedStudentIds;
  List<String> get assignedClassroomIds => user.assignedClassroomIds;
  bool get isRoleVerified => user.isRoleVerified;
}

class _AuthenticatedInherited extends InheritedWidget {
  final AuthenticatedContext contextData;

  const _AuthenticatedInherited({
    required this.contextData,
    required super.child,
  });

  @override
  bool updateShouldNotify(_AuthenticatedInherited oldWidget) {
    return contextData.user != oldWidget.contextData.user ||
        contextData.claims != oldWidget.contextData.claims;
  }
}

/// Provides signed-in authentication context down the widget tree.
/// Note: Guards and scopes are UX-only layers to prevent invalid navigation.
/// Backend security rules and cloud functions enforce true data boundaries.
class AuthenticatedScope extends StatelessWidget {
  final AuthRepository? authRepository;
  final Widget child;
  final Widget? unauthenticatedFallback;
  final Widget? loadingFallback;

  const AuthenticatedScope({
    super.key,
    required this.child,
    this.authRepository,
    this.unauthenticatedFallback,
    this.loadingFallback,
  });

  static AuthenticatedContext? of(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<_AuthenticatedInherited>();
    return inherited?.contextData;
  }

  @override
  Widget build(BuildContext context) {
    final repo = authRepository ?? AuthRepositoryProvider.instance;

    return StreamBuilder<AuthState>(
      stream: repo.authStateStream,
      initialData: repo.state,
      builder: (context, snapshot) {
        final state = snapshot.data ?? repo.state;

        if (state.status == AuthStatus.initializing ||
            state.status == AuthStatus.authenticating) {
          return loadingFallback ??
              const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (!state.isAuthenticated || state.currentUser == null) {
          return unauthenticatedFallback ??
              const Scaffold(
                body: Center(child: Text('Authentication Required')),
              );
        }

        final authContext = AuthenticatedContext(
          user: state.currentUser!,
          claims: state.customClaims,
        );

        return _AuthenticatedInherited(contextData: authContext, child: child);
      },
    );
  }
}
