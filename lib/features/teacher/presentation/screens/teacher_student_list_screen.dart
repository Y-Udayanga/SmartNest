import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/classroom_model.dart';
import '../widgets/record_activity_dialog.dart';
import 'teacher_attendance_marking_screen.dart';
import 'teacher_observations_screen.dart';
import 'teacher_student_detail_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Classroom and Student List Screen for nursery teachers.
/// Allows browsing assigned classes, searching student records by name/ID/class,
/// viewing summary attendance metrics, filtering by attendance status,
/// inspecting student profiles, and executing student-specific quick actions.
class TeacherStudentListScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final bool showAppBar;

  const TeacherStudentListScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.showAppBar = true,
  });

  @override
  State<TeacherStudentListScreen> createState() => _TeacherStudentListScreenState();
}

class _TeacherStudentListScreenState extends State<TeacherStudentListScreen> {
  final MockTeacherRepository repo = MockTeacherRepository.instance;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _activeFilter = 'All Students'; // 'All Students', 'Present', 'Absent', 'Late', 'Not Marked'

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepoUpdated);
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoUpdated);
    _searchController.dispose();
    super.dispose();
  }

  void _onRepoUpdated() {
    if (mounted) setState(() {});
  }

  List<ChildModel> _getFilteredStudents() {
    final students = repo.currentStudents;
    final query = _searchQuery.trim().toLowerCase();

    return students.where((s) {
      // 1. Search Query Match: name, student ID, or class name
      if (query.isNotEmpty) {
        final matchesName = s.name.toLowerCase().contains(query);
        final matchesId = s.id.toLowerCase().contains(query) ||
            s.studentDisplayId.toLowerCase().contains(query);
        final matchesClass = s.className.toLowerCase().contains(query);
        final matchesParent = s.parentName.toLowerCase().contains(query);

        if (!matchesName && !matchesId && !matchesClass && !matchesParent) {
          return false;
        }
      }

      // 2. Attendance Status Filter
      final att = repo.getStudentAttendance(s.id);
      switch (_activeFilter) {
        case 'Present':
          return att?.status == AttendanceStatus.present;
        case 'Absent':
          return att?.status == AttendanceStatus.absent;
        case 'Late':
          return att?.status == AttendanceStatus.lateArrival;
        case 'Not Marked':
          return att == null || att.status == AttendanceStatus.unmarked;
        case 'All Students':
        default:
          return true;
      }
    }).toList();
  }

  void _navigateToDetail(ChildModel student) {
    repo.setSelectedStudent(student.id);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherStudentDetailScreen(student: student),
      ),
    );
  }

  void _showQuickActionsSheet(ChildModel student) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration:  BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: context.palette.skyTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(student.avatarEmoji, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          style: TeacherTextStyles.cardTitle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${student.studentDisplayId} • ${student.className}',
                          style: TeacherTextStyles.caption(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
               Divider(height: 1, color: context.palette.border),
              const SizedBox(height: 12),
              Text(
                'STUDENT QUICK ACTIONS'.tr(),
                style: TeacherTextStyles.caption(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.palette.textSecondary,
                ).copyWith(letterSpacing: 0.8),
              ),
              const SizedBox(height: 8),

              // Action 1: View Details
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.palette.skyTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.person_outline_rounded, color: AppColors.skyBlueDark, size: 20),
                ),
                title: Text('View Full Profile', style: TeacherTextStyles.bodyText(fontWeight: FontWeight.w600)),
                subtitle: Text('Contact info, medical alerts & holistic summary', style: TeacherTextStyles.caption(fontSize: 11)),
                trailing:  Icon(Icons.chevron_right_rounded, color: context.palette.textMuted),
                onTap: () {
                  Navigator.pop(ctx);
                  _navigateToDetail(student);
                },
              ),

              // Action 2: Add Observation
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.palette.lavenderTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.rate_review_outlined, color: AppColors.lavenderDark, size: 20),
                ),
                title: Text('Add Observation'.tr(), style: TeacherTextStyles.bodyText(fontWeight: FontWeight.w600)),
                subtitle: Text('Record milestone & developmental observation', style: TeacherTextStyles.caption(fontSize: 11)),
                trailing:  Icon(Icons.chevron_right_rounded, color: context.palette.textMuted),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TeacherObservationsScreen(initialStudent: student),
                    ),
                  );
                },
              ),

              // Action 3: Record Activity Participation
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.palette_outlined, color: Color(0xFF2E7D32), size: 20),
                ),
                title: Text('Record Activity Participation'.tr(), style: TeacherTextStyles.bodyText(fontWeight: FontWeight.w600)),
                subtitle: Text('Log lesson engagement and student mood', style: TeacherTextStyles.caption(fontSize: 11)),
                trailing:  Icon(Icons.chevron_right_rounded, color: context.palette.textMuted),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder: (_) => RecordActivityDialog(student: student),
                  );
                },
              ),

              // Action 4: View Attendance
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.how_to_reg_outlined, color: Color(0xFFE65100), size: 20),
                ),
                title: Text('View & Mark Attendance', style: TeacherTextStyles.bodyText(fontWeight: FontWeight.w600)),
                subtitle: Text('Inspect check-in time and temperature records', style: TeacherTextStyles.caption(fontSize: 11)),
                trailing:  Icon(Icons.chevron_right_rounded, color: context.palette.textMuted),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TeacherAttendanceMarkingScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showClassroomSelectionSheet() {
    final assignedClasses = repo.assignedClassrooms;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration:  BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Switch Assigned Classroom',
                style: TeacherTextStyles.cardTitle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Only classrooms assigned to Ms. Nethmi Perera are shown.',
                style: TeacherTextStyles.caption(color: context.palette.textSecondary),
              ),
              const SizedBox(height: 16),
              ...assignedClasses.map((cls) {
                final isSelected = cls.id == repo.selectedClassId;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? context.palette.skyTint.withValues(alpha: 0.5) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppColors.skyBlueDark : context.palette.border,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.skyBlueDark : context.palette.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          cls.emoji,
                          style: TextStyle(
                            fontSize: 22,
                            color: isSelected ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      cls.name,
                      style: TeacherTextStyles.cardTitle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? AppColors.skyBlueDark : context.palette.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${cls.ageGroup} • ${cls.roomNumber} (${cls.totalCapacity} Capacity)',
                      style: TeacherTextStyles.caption(fontSize: 12),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle_rounded, color: AppColors.skyBlueDark)
                        :  Icon(Icons.radio_button_off_rounded, color: context.palette.textMuted),
                    onTap: () {
                      repo.selectClassroom(cls.id);
                      Navigator.pop(ctx);
                    },
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredStudents = _getFilteredStudents();
    final currentClass = repo.currentClassroom;
    final assignedClasses = repo.assignedClassrooms;

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBar
          ? AppBar(
              title: Text(
                'My Classroom',
                style: TeacherTextStyles.cardTitle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              centerTitle: true,
              automaticallyImplyLeading: widget.showAppBarBackButton,
              backgroundColor: context.palette.card,
              elevation: 0,
              actions: [
                IconButton(
                  tooltip: 'Mark Attendance'.tr(),
                  icon: const Icon(Icons.checklist_rtl_rounded, color: AppColors.skyBlueDark),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TeacherAttendanceMarkingScreen(),
                      ),
                    );
                  },
                ),
              ],
            )
          : null,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // 1. Header Banner with Classroom Info & Friendly Illustration
            SliverToBoxAdapter(
              child: _buildHeaderBanner(currentClass),
            ),

            // 2. Classroom Selector Strip
            SliverToBoxAdapter(
              child: _buildClassroomSelector(assignedClasses, currentClass),
            ),

            // 3. Student Overview Metric Cards (Total, Present, Absent, Unmarked)
            SliverToBoxAdapter(
              child: _buildOverviewMetricsSection(),
            ),

            // 4. Search and Filter Chips Bar
            SliverToBoxAdapter(
              child: _buildSearchAndFilterSection(),
            ),

            // 5. Students List or Empty State
            filteredStudents.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final student = filteredStudents[index];
                          return _buildStudentCard(student);
                        },
                        childCount: filteredStudents.length,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  /// 1. Screen Header Banner
  Widget _buildHeaderBanner(ClassroomModel currentClass) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEBF5FB),
            Color(0xFFF3E8FF),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.palette.border.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.skyBlueDark.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.school_rounded, size: 14, color: AppColors.skyBlueDark),
                      const SizedBox(width: 6),
                      Text(
                        'Assigned Classroom'.tr(),
                        style: TeacherTextStyles.caption(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.skyBlueDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  currentClass.name,
                  style: TeacherTextStyles.sectionHeading(fontSize: 21, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${currentClass.ageGroup} • ${currentClass.roomNumber}',
                  style: TeacherTextStyles.bodyText(fontSize: 13, color: context.palette.textSecondary),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: context.palette.mintTint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${repo.totalStudentsCount} Students Enrolled',
                        style: TeacherTextStyles.caption(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mintGreenDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Friendly student/nursery illustration widget
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: context.palette.card.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.skyBlueDark.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 14,
                  child: Text(
                    currentClass.emoji,
                    style: const TextStyle(fontSize: 34),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: context.palette.yellowTint,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('🧸 🎨', style: TextStyle(fontSize: 10)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 2. Classroom Selector
  Widget _buildClassroomSelector(
    List<ClassroomModel> assignedClasses,
    ClassroomModel currentClass,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.swap_horiz_rounded, size: 18, color: AppColors.skyBlueDark),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Select Assigned Class',
                        style: TeacherTextStyles.caption(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: context.palette.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _showClassroomSelectionSheet,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    'View All (${assignedClasses.length})',
                    style: TeacherTextStyles.caption(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.skyBlueDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: assignedClasses.map((cls) {
                final isSelected = cls.id == currentClass.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => repo.selectClassroom(cls.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.skyBlueDark : context.palette.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppColors.skyBlueDark : context.palette.border,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.skyBlueDark.withValues(alpha: 0.25),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          children: [
                            Text(cls.emoji, style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 8),
                            Text(
                              cls.name,
                              style: TeacherTextStyles.caption(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                color: isSelected ? Colors.white : context.palette.textPrimary,
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.check_rounded, color: Colors.white, size: 14),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  /// 3. Student Overview Summary Cards (Total, Present, Absent, Unmarked)
  Widget _buildOverviewMetricsSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'TODAY\'S ATTENDANCE OVERVIEW',
                  style: TeacherTextStyles.caption(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textSecondary,
                  ).copyWith(letterSpacing: 0.8),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${repo.attendancePercentage.toStringAsFixed(0)}% Present',
                style: TeacherTextStyles.caption(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mintGreenDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  title: 'Total',
                  value: '${repo.totalStudentsCount}',
                  icon: Icons.people_alt_rounded,
                  iconColor: AppColors.skyBlueDark,
                  bgColor: const Color(0xFFF0F7FF),
                  borderColor: const Color(0xFFCCE4FF),
                  isActive: _activeFilter == 'All Students',
                  onTap: () => setState(() => _activeFilter = 'All Students'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  title: 'Present',
                  value: '${repo.presentCount}',
                  icon: Icons.check_circle_rounded,
                  iconColor: const Color(0xFF16A34A),
                  bgColor: const Color(0xFFECFDF5),
                  borderColor: const Color(0xFFA7F3D0),
                  isActive: _activeFilter == 'Present',
                  onTap: () => setState(() => _activeFilter = 'Present'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  title: 'Absent',
                  value: '${repo.absentCount}',
                  icon: Icons.cancel_rounded,
                  iconColor: const Color(0xFFDC2626),
                  bgColor: const Color(0xFFFEF2F2),
                  borderColor: const Color(0xFFFECACA),
                  isActive: _activeFilter == 'Absent',
                  onTap: () => setState(() => _activeFilter = 'Absent'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  title: 'Unmarked',
                  value: '${repo.unmarkedCount}',
                  icon: Icons.help_outline_rounded,
                  iconColor: const Color(0xFFD97706),
                  bgColor: const Color(0xFFFFFBEB),
                  borderColor: const Color(0xFFFDE68A),
                  isActive: _activeFilter == 'Not Marked',
                  onTap: () => setState(() => _activeFilter = 'Not Marked'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? iconColor : borderColor,
            width: isActive ? 1.8 : 1.0,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: iconColor.withValues(alpha: 0.18),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(height: 4),
            Text(
              value,
              style: TeacherTextStyles.sectionHeading(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.palette.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TeacherTextStyles.caption(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: context.palette.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  /// 4. Search and Filter Chips Section
  Widget _buildSearchAndFilterSection() {
    final filters = ['All Students', 'Present', 'Absent', 'Late', 'Not Marked'];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Functional Search Bar
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            style: TeacherTextStyles.bodyText(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search by child name, ID, or class...',
              hintStyle: TeacherTextStyles.caption(fontSize: 13.5, color: context.palette.textMuted),
              prefixIcon:  Icon(Icons.search_rounded, color: context.palette.textMuted, size: 22),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon:  Icon(Icons.clear_rounded, size: 18, color: context.palette.textMuted),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              filled: true,
              fillColor: context.palette.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Interactive Filter Chips with Count Badges
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filters.map((f) {
                final isSelected = _activeFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(f),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _activeFilter = f),
                    selectedColor: context.palette.skyTint,
                    backgroundColor: context.palette.background,
                    labelStyle: TeacherTextStyles.caption(
                      color: isSelected ? AppColors.skyBlueDark : context.palette.textSecondary,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: isSelected ? AppColors.skyBlueDark : context.palette.border,
                      width: isSelected ? 1.4 : 1,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  /// 5. Student List Card
  Widget _buildStudentCard(ChildModel student) {
    final att = repo.getStudentAttendance(student.id);
    final hasAllergy = student.allergies.isNotEmpty && !student.allergies.contains('None');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _navigateToDetail(student),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Avatar with friendly emoji and pastel circle
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: context.palette.skyTint,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.skyBlueDark.withValues(alpha: 0.2)),
                      ),
                      child: Center(
                        child: Text(student.avatarEmoji, style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Student Details (Name, ID, Age, Class)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  student.name,
                                  style: TeacherTextStyles.cardTitle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              // Student ID Badge
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: context.palette.background,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: context.palette.border),
                                ),
                                child: Text(
                                  student.studentDisplayId,
                                  style: TeacherTextStyles.caption(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: context.palette.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Age: ${student.age} years • Class: ${student.className}',
                            style: TeacherTextStyles.caption(
                              fontSize: 12.5,
                              color: context.palette.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Dietary or Allergy Tag if relevant
                          if (hasAllergy)
                            Container(
                              margin: const EdgeInsets.only(top: 2),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1F2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '⚠️ Allergy: ${student.allergies.first}',
                                style: TeacherTextStyles.caption(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.error,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                 Divider(height: 1, color: context.palette.border),
                const SizedBox(height: 10),

                // Bottom Row: Current Attendance Indicator + View Details & Actions
                Row(
                  children: [
                    // Attendance status badge
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _buildAttendanceStatusBadge(att),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Secondary Quick-Actions Menu Button
                    IconButton(
                      icon:  Icon(Icons.more_horiz_rounded, color: context.palette.textSecondary),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'More Actions',
                      onPressed: () => _showQuickActionsSheet(student),
                    ),
                    const SizedBox(width: 6),

                    // View Details Button
                    ElevatedButton.icon(
                      onPressed: () => _navigateToDetail(student),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 13),
                      label: Text('View Details'.tr(), style: TeacherTextStyles.button(fontSize: 11.5)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.skyBlueDark,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceStatusBadge(AttendanceRecord? att) {
    if (att == null || att.status == AttendanceStatus.unmarked) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
             Icon(Icons.help_outline_rounded, size: 12, color: context.palette.textSecondary),
            const SizedBox(width: 4),
            Text(
              'Not Marked',
              style: TeacherTextStyles.caption(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: context.palette.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final isPresent = att.status == AttendanceStatus.present;
    final isAbsent = att.status == AttendanceStatus.absent;
    final isLate = att.status == AttendanceStatus.lateArrival;

    Color bg;
    Color border;
    Color text;
    IconData icon;
    String label;

    if (isPresent) {
      bg = const Color(0xFFECFDF5);
      border = const Color(0xFFA7F3D0);
      text = const Color(0xFF16A34A);
      icon = Icons.check_circle_outline_rounded;
      label = att.checkInTime != null ? 'Present (${att.checkInTime})' : 'Present';
    } else if (isAbsent) {
      bg = const Color(0xFFFEF2F2);
      border = const Color(0xFFFECACA);
      text = const Color(0xFFDC2626);
      icon = Icons.cancel_outlined;
      label = 'Absent';
    } else if (isLate) {
      bg = const Color(0xFFFFFBEB);
      border = const Color(0xFFFDE68A);
      text = const Color(0xFFD97706);
      icon = Icons.access_time_rounded;
      label = att.checkInTime != null ? 'Late (${att.checkInTime})' : 'Late Arrival';
    } else {
      bg = const Color(0xFFF3F4F6);
      border = const Color(0xFFE5E7EB);
      text = context.palette.textSecondary;
      icon = Icons.help_outline_rounded;
      label = 'Not Marked';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: text),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: TeacherTextStyles.caption(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: text,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// Friendly "No Students Found" empty state
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: Color(0xFFEFF6FF),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('🔍', style: TextStyle(fontSize: 36)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Students Found'.tr(),
              style: TeacherTextStyles.sectionHeading(fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No students match "$_searchQuery" in ${repo.currentClassroom.name}.'
                  : 'No students found with "$_activeFilter" status in this classroom.',
              style: TeacherTextStyles.bodyText(
                fontSize: 13,
                color: context.palette.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                  _activeFilter = 'All Students';
                });
              },
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text('Reset Search & Filters'.tr(), style: TeacherTextStyles.button(fontSize: 13)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.skyBlueDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
