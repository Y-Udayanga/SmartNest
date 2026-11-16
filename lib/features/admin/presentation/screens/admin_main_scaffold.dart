import '../../../ai/presentation/screens/ai_chatbot_screen.dart';
import '../../../../core/widgets/dashboard_footer.dart';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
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

  String get _currentTitle {
    switch (_currentIndex) {
      case 0:
        return 'Nursery Administration';
      case 1:
        return 'Student Management';
      case 2:
        return 'Staff Management';
      case 3:
        return 'Classroom Management';
      case 4:
        return 'Nursery Reports';
      default:
        return 'Admin Portal';
    }
  }

  @override
  Widget build(BuildContext context) {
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
        floatingActionButton: const AIChatbotButton(),
        backgroundColor: AppColors.backgroundCream,
        appBar: AdminAppBar(
          title: _currentTitle,
          actions: [
            IconButton(
              icon: const Icon(Icons.person_add_alt_1_rounded),
              tooltip: 'Approve registered account',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const ApproveAccountDialog(),
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.event_available_rounded,
                color: AppColors.skyBlueDark,
              ),
              tooltip: 'Nursery Events',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => _scope(const AdminEventsScreen()),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.yellowDark,
              ),
              tooltip: 'Fee Management',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        _scope(const FeeManagementScreen(showBackButton: true)),
                  ),
                );
              },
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
