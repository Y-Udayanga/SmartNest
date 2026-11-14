import 'package:flutter/material.dart';

import '../../data/repositories/admin_account_repository.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/admin_reporting_repository.dart';
import '../../data/repositories/admin_events_repository.dart';
import '../../../auth/services/role_navigation_service.dart';

/// Dependencies remain owned by the caller. Routes capture the same scope, so
/// opening a sheet or a fee/detail route cannot silently select another backend.
class AdminScope extends InheritedWidget {
  const AdminScope({
    super.key,
    required this.repository,
    required this.account,
    this.reportingCall,
    this.events,
    required super.child,
  });
  final AdminRepository repository;
  final AdminAccountRepository account;
  final AdminReportingCall? reportingCall;
  final AdminEventsRepository? events;
  static AdminScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AdminScope>();

  static AdminRepository repositoryOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AdminScope>()?.repository ??
      AdminRepository.instance;
  static AdminAccountRepository accountOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AdminScope>()?.account ??
      AdminAccountRepository.defaultInstance;
  static Widget capture(BuildContext context, Widget child) => AdminScope(
    repository: repositoryOf(context),
    account: accountOf(context),
    reportingCall: maybeOf(context)?.reportingCall,
    events: maybeOf(context)?.events,
    child: AdminRouteBoundary(repository: repositoryOf(context), child: child),
  );
  static Future<T?> push<T>(BuildContext context, Widget child) {
    final page = capture(context, child);
    return Navigator.of(context)
        .push<T>(MaterialPageRoute(builder: (_) => page));
  }

  static Future<void> signOut(BuildContext context) async {
    try {
      await accountOf(context).signOut();
      RoleNavigationService.clearSessionNavigationState();
      if (context.mounted) RoleNavigationService.navigateToLogin(context);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign out failed. Please retry.')),
        );
      }
    }
  }

  @override
  bool updateShouldNotify(AdminScope oldWidget) =>
      repository != oldWidget.repository || account != oldWidget.account;
}

/// A previously opened form/detail cannot display another session's cached data.
class AdminRouteBoundary extends StatefulWidget {
  const AdminRouteBoundary({
    super.key,
    required this.repository,
    required this.child,
  });
  final AdminRepository repository;
  final Widget child;
  @override
  State<AdminRouteBoundary> createState() => _AdminRouteBoundaryState();
}

class _AdminRouteBoundaryState extends State<AdminRouteBoundary> {
  late final revision = widget.repository.sessionRevision;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.repository,
    builder: (context, _) =>
        widget.repository.error != null ||
            widget.repository.isLoading ||
            widget.repository.sessionRevision != revision
        ? Material(
            child: SafeArea(
              child: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text(
                    'Your session changed. Close this view and reopen it.',
                  ),
                ),
              ),
            ),
          )
        : widget.child,
  );
}

Future<T?> showAdminBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  Color? backgroundColor,
  bool useSafeArea = false,
}) {
  final repository = AdminScope.repositoryOf(context);
  final account = AdminScope.accountOf(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: backgroundColor,
    useSafeArea: useSafeArea,
    builder: (sheetContext) => AdminScope(
      repository: repository,
      account: account,
      child: AdminRouteBoundary(
        repository: repository,
        child: builder(sheetContext),
      ),
    ),
  );
}

Future<T?> showAdminDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final repository = AdminScope.repositoryOf(context);
  final account = AdminScope.accountOf(context);
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) => AdminScope(
      repository: repository,
      account: account,
      child: AdminRouteBoundary(
        repository: repository,
        child: builder(dialogContext),
      ),
    ),
  );
}
