import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../l10n/app_localizations.dart';

import 'package:flutter/material.dart';

import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/admin_account_repository.dart';
import '../../data/repositories/admin_reporting_repository.dart';
import '../../data/repositories/admin_events_repository.dart';
import '../widgets/admin_scope.dart';
import '../widgets/approve_account_dialog.dart';
import '../widgets/admin_app_bar.dart';
import '../widgets/admin_bottom_navigation.dart';
import 'admin_dashboard_screen.dart';
import 'admin_events_screen.dart';
import 'admin_reports_screen.dart';
import 'classroom_management_screen.dart';
import 'fee_management_screen.dart';
import 'staff_management_screen.dart';
import 'student_management_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AdminMainScaffold extends StatefulWidget {
  final int initialIndex;
  final AdminRepository? repository;
  final AdminAccountRepository? account;
  final AdminReportingCall? reportingCall;
  final AdminEventsRepository? events;

  const AdminMainScaffold({
    super.key,
    this.initialIndex = 0,
    this.repository,
    this.account,
    this.reportingCall,
    this.events,
  });

  @override
  State<AdminMainScaffold> createState() => _AdminMainScaffoldState();
}

class _AdminMainScaffoldState extends State<AdminMainScaffold> {
  late int _currentIndex;
  late final repository = widget.repository ?? AdminRepository.instance;
  late final account =
      widget.account ?? AdminAccountRepository.forAdmin(repository);

  @override
  void dispose() {
    if (widget.account == null) account.dispose();
    super.dispose();
  }

  Widget _scope(Widget child) => AdminScope(
    repository: repository,
    account: account,
    reportingCall: widget.reportingCall,
    events: widget.events,
    child: child,
  );

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4);
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  String _getTitle(AppLocalizations? l10n) {
    switch (_currentIndex) {
      case 0:
        return l10n?.adminDashboardTitle ?? 'Nursery Administration';
      case 1:
        return l10n?.studentManagement ?? 'Student Management';
      case 2:
        return l10n?.staffManagement ?? 'Staff Management';
      case 3:
        return l10n?.classroomManagement ?? 'Classroom Management';
      case 4:
        return l10n?.adminReports ?? 'Nursery Reports';
      default:
        return l10n?.navAdmin ?? 'Admin Portal';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final List<Widget> screens = [
      AdminDashboardScreen(onNavigateTab: _onTabTapped),
      const StudentManagementScreen(showAppBarBackButton: false),
      const StaffManagementScreen(showAppBarBackButton: false),
      const ClassroomManagementScreen(showAppBarBackButton: false),
      AdminReportsScreen(
        showAppBarBackButton: false,
        onNavigateTab: _onTabTapped,
      ),
    ];

    return _scope(
      Scaffold(
        backgroundColor: context.palette.background,
        appBar: AdminAppBar(
          title: MediaQuery.sizeOf(context).width < 480
              ? [
                  l10n?.adminDashboardTitle ?? 'Admin Portal',
                  l10n?.students ?? 'Students',
                  l10n?.staff ?? 'Staff',
                  l10n?.rooms ?? 'Classrooms',
                  l10n?.reports ?? 'Reports',
                ][_currentIndex]
              : _getTitle(l10n),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Admin tools'.tr(),
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (action) {
                if (action == 'approve') {
                  showDialog<void>(
                    context: context,
                    builder: (_) => const ApproveAccountDialog(),
                  );
                } else if (action == 'events') {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _scope(const AdminEventsScreen()),
                    ),
                  );
                } else if (action == 'fees') {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _scope(
                        const FeeManagementScreen(showBackButton: true),
                      ),
                    ),
                  );
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'approve',
                  child: Text('Approve registered account'),
                ),
                PopupMenuItem(value: 'events', child: Text('Nursery Events')),
                PopupMenuItem(value: 'fees', child: Text('Fee Management')),
              ],
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: repository,
          builder: (context, child) {
            final error = repository.error;
            if (error != null) {
              return Center(
                child: Text(error.message, textAlign: TextAlign.center),
              );
            }
            if (repository.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (repository.canWrite) return child!;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    repository.canManageBilling
                        ? 'Nursery records are up to date'
                        : 'Some actions are unavailable for this account.',
                  ),
                ),
                Expanded(child: child!),
              ],
            );
          },
          child: IndexedStack(index: _currentIndex, children: screens),
        ),
        bottomNavigationBar: DashboardFooter(
          navigation: AdminBottomNavigation(
            currentIndex: _currentIndex,
            onTap: _onTabTapped,
          ),
        ),
      ),
    );
  }
}
