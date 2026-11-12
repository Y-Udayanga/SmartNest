import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/admin_repository.dart';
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

  const AdminMainScaffold({super.key, this.initialIndex = 0});

  @override
  State<AdminMainScaffold> createState() => _AdminMainScaffoldState();
}

class _AdminMainScaffoldState extends State<AdminMainScaffold> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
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

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AdminAppBar(
        title: _currentTitle,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.event_available_rounded,
              color: AppColors.skyBlueDark,
            ),
            tooltip: 'Nursery Events',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminEventsScreen()),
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
                      const FeeManagementScreen(showBackButton: true),
                ),
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: AdminRepository.instance,
        builder: (context, child) {
          final repository = AdminRepository.instance;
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
                      ? 'Live classroom, student, staff, and billing management enabled'
                      : repository.canManageClassrooms
                      ? 'Live classroom, student, and staff management enabled'
                      : repository.canManageStudents &&
                            repository.canManageStaff
                      ? 'Live student enrollment and staff management enabled'
                      : repository.canManageStudents
                      ? 'Live student enrollment enabled'
                      : 'Live nursery records · Read only',
                ),
              ),
              Expanded(child: child!),
            ],
          );
        },
        child: IndexedStack(index: _currentIndex, children: screens),
      ),
      bottomNavigationBar: AdminBottomNavigation(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}
