import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../widgets/teacher_welcome_header.dart';
import '../widgets/classroom_overview_card.dart';
import '../widgets/dashboard_summary_cards.dart';
import '../widgets/quick_actions_grid.dart';
import '../widgets/today_schedule_timeline.dart';
import '../widgets/attendance_preview_card.dart';
import '../widgets/pending_tasks_section.dart';
import '../widgets/ai_teaching_insight_card.dart';
import '../widgets/teacher_notification_sheet.dart';
import '../widgets/teacher_profile_dialog.dart';
import 'teacher_attendance_marking_screen.dart';
import 'teacher_student_list_screen.dart';
import 'teacher_daily_activities_screen.dart';
import 'teacher_add_daily_activity_screen.dart';
import 'teacher_lesson_plans_screen.dart';
import 'teacher_observations_screen.dart';
import 'teacher_reports_screen.dart';
import '../../../ai/presentation/screens/ai_assistant_home_screen.dart';
import '../../../communication/presentation/screens/conversation_inbox_screen.dart';

class TeacherHomeDashboardScreen extends StatefulWidget {
  final Function(int index)? onNavigateTab;

  const TeacherHomeDashboardScreen({super.key, this.onNavigateTab});

  @override
  State<TeacherHomeDashboardScreen> createState() =>
      _TeacherHomeDashboardScreenState();
}

class _TeacherHomeDashboardScreenState
    extends State<TeacherHomeDashboardScreen> {
  final repo = MockTeacherRepository.instance;

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepositoryUpdated);
    MockAuthRepository.instance.addListener(_onRepositoryUpdated);
  }

  @override
  void dispose() {
    repo.removeListener(_onRepositoryUpdated);
    MockAuthRepository.instance.removeListener(_onRepositoryUpdated);
    super.dispose();
  }

  void _onRepositoryUpdated() {
    if (mounted) setState(() {});
  }

  void _openAttendanceMarking() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherAttendanceMarkingScreen()),
    );
  }

  void _openStudentList() {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(1); // Tab 1 is Students
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const TeacherStudentListScreen(showAppBarBackButton: true),
        ),
      );
    }
  }

  void _openActivities() {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(2); // Tab 2 is Activities
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const TeacherDailyActivitiesScreen(showAppBarBackButton: true),
        ),
      );
    }
  }

  void _openAddDailyActivity() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const TeacherAddDailyActivityScreen(showAppBarBackButton: true),
      ),
    );
  }

  void _openLessonPlans() {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(3); // Tab 3 is Plans
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const TeacherLessonPlansScreen(showAppBarBackButton: true),
        ),
      );
    }
  }

  void _openReports() {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(4); // Tab 4 is Reports
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const TeacherReportsScreen(showAppBarBackButton: true),
        ),
      );
    }
  }

  void _openMessages() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ConversationInboxScreen(
          initialRole: UserRole.teacher,
        ),
      ),
    );
  }

  void _openObservations() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherObservationsScreen()),
    );
  }

  void _handleTaskNavigation(String route) {
    switch (route) {
      case 'attendance':
        _openAttendanceMarking();
        break;
      case 'activity':
        _openAddDailyActivity();
        break;
      case 'observation':
        _openObservations();
        break;
      case 'plans':
        _openLessonPlans();
        break;
      default:
        _openAttendanceMarking();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.skyBlueDark,
          backgroundColor: Colors.white,
          onRefresh: () async {
            setState(() {});
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Welcome Header
                () {
                  final authUser = MockAuthRepository.instance.currentUser;
                  final isTeacherAuth =
                      authUser != null && authUser.role == UserRole.teacher;
                  final teacherDisplayName = isTeacherAuth
                      ? authUser.fullName
                      : repo.teacher.name;
                  final teacherAvatar = isTeacherAuth
                      ? authUser.avatarEmoji
                      : null;

                  return TeacherWelcomeHeader(
                    teacherName: teacherDisplayName,
                    avatarEmoji: teacherAvatar,
                    unreadCount: repo.unreadNotificationCount,
                    onNotificationTap: () =>
                        TeacherNotificationSheet.show(context),
                    onProfileTap: () => TeacherProfileDialog.show(context),
                  );
                }(),

                const SizedBox(height: 18),

                // 2. Classroom Overview Card
                ClassroomOverviewCard(
                  classroom: repo.currentClassroom,
                  availableClassrooms: repo.classrooms,
                  onClassroomSelected: (id) => repo.selectClassroom(id),
                  onAttendanceTap: _openAttendanceMarking,
                ),

                const SizedBox(height: 18),

                // 3. Dashboard Summary Cards (Total Students, Attendance, Planned Activities, Pending Observations)
                SectionHeader(
                  title: 'Classroom Highlights',
                  actionText: 'Details',
                  onActionTap: _openReports,
                ),
                const SizedBox(height: 10),
                DashboardSummaryCards(
                  totalStudents: repo.totalStudentsCount,
                  attendancePercentage: repo.attendancePercentage,
                  presentCount: repo.presentCount,
                  plannedActivities: repo.plannedActivitiesCount,
                  pendingObservations: repo.pendingObservationsCount,
                  onStudentsTap: _openStudentList,
                  onAttendanceTap: _openAttendanceMarking,
                  onActivitiesTap: _openAddDailyActivity,
                  onObservationsTap: _openObservations,
                ),

                const SizedBox(height: 22),

                // 4. Quick Actions Grid
                SectionHeader(
                  title: 'Quick Actions',
                  actionText: 'All Features',
                  onActionTap: () {},
                ),
                const SizedBox(height: 10),
                QuickActionsGrid(
                  onMarkAttendance: _openAttendanceMarking,
                  onViewStudents: _openStudentList,
                  onAddDailyActivity: _openAddDailyActivity,
                  onAddObservation: _openObservations,
                  onManageLessonPlans: _openLessonPlans,
                  onClassroomActivities: _openActivities,
                  onViewMonthlyReport: _openReports,
                  onMessages: _openMessages,
                ),

                const SizedBox(height: 22),

                // 6. Attendance Preview (Progress indicator, unmarked vs absent)
                SectionHeader(
                  title: 'Attendance Overview',
                  actionText: 'Open Register',
                  onActionTap: _openAttendanceMarking,
                ),
                const SizedBox(height: 10),
                AttendancePreviewCard(onOpenAttendance: _openAttendanceMarking),

                const SizedBox(height: 22),

                // 8. SmartNest Teaching Insight (AI-inspired suggestion)
                AiTeachingInsightCard(
                  insightText: repo.currentTeachingInsight,
                  onApplyToLessonPlan: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Applied AI insight to tomorrow\'s lesson plan draft.',
                          style: TeacherTextStyles.caption(color: Colors.white),
                        ),
                        backgroundColor: AppColors.lavenderDark,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                    _openLessonPlans();
                  },
                  onSuggestionRotated: (newInsight) {
                    repo.updateTeachingInsight(newInsight);
                  },
                ),

                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => openAIHome(context),
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Open AI Assistant'),
                  ),
                ),

                const SizedBox(height: 22),

                // 5. Today's Class Schedule
                SectionHeader(
                  title: 'Today\'s Schedule',
                  actionText: 'Manage',
                  onActionTap: _openActivities,
                ),
                const SizedBox(height: 10),
                TodayScheduleTimeline(
                  scheduleItems: repo.todaySchedule,
                  onItemTap: (item) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${item.title} (${item.statusLabel}) • ${item.timeRange}',
                        ),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 22),

                // 7. Pending Teacher Tasks
                SectionHeader(
                  title: 'Teacher Tasks for Today',
                  actionText: '${repo.pendingTasksCount} Pending',
                  onActionTap: () {},
                ),
                const SizedBox(height: 10),
                PendingTasksSection(
                  tasks: repo.tasks,
                  onToggleTask: (taskId) => repo.toggleTask(taskId),
                  onNavigateTask: (route) => _handleTaskNavigation(route),
                ),

                const SizedBox(height: 20),

                // Classroom footer brand note
                Center(
                  child: Text(
                    'SmartNest Teacher Portal • Safe & Supportive Preschool Environment',
                    style: TeacherTextStyles.caption(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
