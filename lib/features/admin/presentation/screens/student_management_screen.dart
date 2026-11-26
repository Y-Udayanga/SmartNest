import 'package:flutter/material.dart';

import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import '../widgets/admin_app_bar.dart';
import '../widgets/admin_scope.dart';
import '../widgets/confirmation_dialog.dart';
import '../widgets/dashboard_summary_card.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/form_text_field.dart';
import '../widgets/form_validation_message.dart';
import '../widgets/search_filter_bar.dart';
import '../widgets/status_chip.dart';
import '../widgets/student_management_card.dart';
import 'fee_management_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class StudentManagementScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const StudentManagementScreen({super.key, this.showAppBarBackButton = false});

  @override
  State<StudentManagementScreen> createState() =>
      _StudentManagementScreenState();
}

class _StudentManagementScreenState extends State<StudentManagementScreen> {
  late final repo = AdminScope.repositoryOf(context);
  final TextEditingController _searchController = TextEditingController();
  final _resultsAnchor = GlobalKey();
  String _selectedFilterId = 'all';
  String _selectedClassroomId = 'all';
  String _sortBy = 'Name (A-Z)';

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _openSummary(String filter) {
    setState(() {
      _selectedFilterId = filter;
      _searchController.clear();
      _selectedClassroomId = 'all';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _resultsAnchor.currentContext;
      if (mounted && target != null)
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
          alignment: 0.1,
        );
    });
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  StudentEnrollmentStatus? get _currentStatusFilter {
    if (_selectedFilterId == 'active') return StudentEnrollmentStatus.active;
    if (_selectedFilterId == 'inactive') {
      return StudentEnrollmentStatus.inactive;
    }
    return null;
  }

  bool get _isRecentOnly => _selectedFilterId == 'recent';

  @override
  Widget build(BuildContext context) {
    var students = repo.getFilteredStudents(
      query: _searchController.text,
      status: _currentStatusFilter,
      classroomId: _selectedClassroomId,
      onlyRecent: _isRecentOnly,
      sortBy: _sortBy,
    );

    if (_selectedFilterId == 'thisMonth') {
      final now = DateTime.now();
      students = students
          .where(
            (student) =>
                student.enrollmentDate.year == now.year &&
                student.enrollmentDate.month == now.month,
          )
          .toList();
    }
    final filterOptions = [
      FilterOption(
        id: 'all',
        label: 'All Students',
        count: repo.totalStudentsCount,
      ),
      FilterOption(
        id: 'active',
        label: 'Active',
        count: repo.activeStudentsCount,
      ),
      FilterOption(
        id: 'recent',
        label: 'Recently Enrolled',
        count: repo.recentlyEnrolledCount,
      ),
      FilterOption(
        id: 'inactive',
        label: 'Archived',
        count: repo.inactiveStudentsCount,
      ),
    ];

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? const AdminAppBar(title: 'Student Management', showBackButton: true)
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. SCREEN HEADER BANNER
              _buildScreenHeader(context),

              const SizedBox(height: 16),

              // 2. STUDENT MANAGEMENT OVERVIEW SUMMARY CARDS
              _buildOverviewSummaryCards(),

              const SizedBox(height: 16),

              // 3. SEARCH & FILTER BAR
              SearchFilterBar(
                searchHint: 'Search student name, ID (e.g. SN-001), parent...',
                searchController: _searchController,
                onSearchChanged: (_) => setState(() {}),
                onClearSearch: () => setState(() {}),
                filterOptions: filterOptions,
                selectedFilterId: _selectedFilterId,
                onFilterSelected: (id) =>
                    setState(() => _selectedFilterId = id),
                trailingAction: _buildSortMenu(),
              ),

              const SizedBox(height: 12),

              // 4. CLASSROOM QUICK FILTER CHIPS
              _buildClassroomFilterChips(),

              const SizedBox(height: 12),

              // 5. RESULTS COUNT & ACTIVE FILTER PILLS
              SizedBox(key: _resultsAnchor, height: 1),
              _buildResultsCountHeader(students.length),

              const SizedBox(height: 10),

              // 6. STUDENT LIST OR EMPTY STATE
              if (students.isEmpty)
                EmptyStateWidget(
                  title: 'No Students Found',
                  description: _searchController.text.isNotEmpty
                      ? 'No student records matched "${_searchController.text}". Try clearing filters or search terms.'
                      : 'No students found in this category.',
                  actionLabel: 'Register New Student',
                  onAction: () => _openStudentForm(context),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: students.length,
                  itemBuilder: (ctx, i) {
                    final student = students[i];
                    return StudentManagementCard(
                      student: student,
                      archiveOnly: repo.usesVerifiedGuardians,
                      onTap: () => _showStudentDetails(context, student),
                      onEdit: student.isArchived || !repo.canManageStudents
                          ? null
                          : () => _openStudentForm(context, student: student),
                      onManageFees: () {
                        AdminScope.push(
                          context,
                          FeeManagementScreen(
                            showBackButton: true,
                            initialStudentId: student.id,
                          ),
                        );
                      },
                      onToggleStatus:
                          student.isArchived || !repo.canManageStudents
                          ? null
                          : () async {
                              final nextStatus =
                                  student.status ==
                                      StudentEnrollmentStatus.active
                                  ? StudentEnrollmentStatus.inactive
                                  : StudentEnrollmentStatus.active;
                              final error = await repo.setStudentStatus(
                                student.id,
                                nextStatus,
                              );
                              if (context.mounted && error != null) {
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(SnackBar(content: Text(error)));
                              }
                            },
                      onDelete: student.isArchived || !repo.canManageStudents
                          ? null
                          : () => _confirmDeleteStudent(context, student),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('register_student_fab'),
        heroTag: 'register_student_fab',
        backgroundColor: context.palette.isDark ? AppColors.skyBlueDark : AppColors.primarySkyBlue,
        foregroundColor: context.palette.isDark ? Colors.white : AppColors.primaryText,
        elevation: 3,
        onPressed: repo.canManageStudents
            ? () => _openStudentForm(context)
            : null,
        icon: const Icon(Icons.person_add_rounded),
        label: Text(
          'Register Student',
          style: AdminTextStyles.button(
            color: context.palette.isDark ? Colors.white : AppColors.primaryText,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  // --- 1. SCREEN HEADER WIDGET ---
  Widget _buildScreenHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.palette.skyTint.withValues(alpha: 0.9),
            context.palette.lavenderTint.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.skyBlueDark.withValues(alpha: 0.2)),
        boxShadow:  [
          BoxShadow(
            color: context.palette.shadow,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Student Management'.tr(),
                          style: AdminTextStyles.welcomeHeading(fontSize: 22),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.skyBlueDark,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${repo.totalStudentsCount} Total',
                            style: AdminTextStyles.badge(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Every child's journey starts here! Track registrations, classroom rosters, and nursery profiles.",
                      style: AdminTextStyles.bodyMedium(
                        fontSize: 13,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Friendly child illustration badge
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.accentPeach, width: 2),
                  boxShadow:  [
                    BoxShadow(
                      color: context.palette.shadow,
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text('🎒', style: TextStyle(fontSize: 28)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.skyBlueDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _openStudentForm(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  'Add Student',
                  style: AdminTextStyles.button(
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.palette.card.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.meeting_room_outlined,
                      size: 15,
                      color: AppColors.mintGreenDark,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${repo.availableClassroomPlaces} places available',
                      style: AdminTextStyles.caption(
                        fontWeight: FontWeight.w600,
                        color: context.palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 2. OVERVIEW SUMMARY CARDS ---
  Widget _buildOverviewSummaryCards() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.25,
      children: [
        DashboardSummaryCard(
          onTap: () => _openSummary('all'),
          title: 'Total Students',
          value: '${repo.totalStudentsCount}',
          subtitle: 'Active & Registered',
          icon: Icons.groups_rounded,
          iconColor: AppColors.skyBlueDark,
          accentBackground: context.palette.skyTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('active'),
          title: 'Active Enrollments',
          value: '${repo.activeStudentsCount}',
          subtitle:
              '${((repo.activeStudentsCount / (repo.totalStudentsCount == 0 ? 1 : repo.totalStudentsCount)) * 100).toStringAsFixed(0)}% Retention',
          badgeText: 'Active',
          badgeColor: AppColors.mintGreenDark,
          icon: Icons.check_circle_outline_rounded,
          iconColor: AppColors.mintGreenDark,
          accentBackground: context.palette.mintTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('thisMonth'),
          title: 'New This Month',
          value: '${repo.newEnrollmentsThisMonth}',
          subtitle: 'Recent Admissions',
          badgeText: 'New',
          badgeColor: AppColors.lavenderDark,
          icon: Icons.cake_outlined,
          iconColor: AppColors.lavenderDark,
          accentBackground: context.palette.lavenderTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('inactive'),
          title: 'Inactive / Archived',
          value: '${repo.inactiveStudentsCount}',
          subtitle: 'Graduated or On Hold',
          badgeText: repo.inactiveStudentsCount > 0 ? 'Archived' : 'None',
          badgeColor: AppColors.yellowDark,
          icon: Icons.archive_outlined,
          iconColor: AppColors.yellowDark,
          accentBackground: context.palette.yellowTint,
        ),
      ],
    );
  }

  // --- 3. CLASSROOM FILTER CHIPS ---
  Widget _buildClassroomFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: Text(
              'All Rooms (${repo.totalStudentsCount})',
              style: AdminTextStyles.badge(
                color: _selectedClassroomId == 'all'
                    ? Colors.white
                    : context.palette.textSecondary,
                fontSize: 12,
              ),
            ),
            selected: _selectedClassroomId == 'all',
            onSelected: (_) => setState(() => _selectedClassroomId = 'all'),
            selectedColor: AppColors.skyBlueDark,
            backgroundColor: context.palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          ...repo.classrooms.map((cls) {
            final isSelected = _selectedClassroomId == cls.id;
            final count = repo.getStudentCountInClassroom(cls.id);
            return Padding(
              padding: const EdgeInsets.only(left: 6.0),
              child: ChoiceChip(
                label: Text(
                  '${cls.emoji} ${cls.name} ($count/${cls.capacity})',
                  style: AdminTextStyles.badge(
                    color: isSelected ? Colors.white : context.palette.textSecondary,
                    fontSize: 12,
                  ),
                ),
                selected: isSelected,
                onSelected: (_) =>
                    setState(() => _selectedClassroomId = cls.id),
                selectedColor: AppColors.skyBlueDark,
                backgroundColor: context.palette.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // --- 4. RESULTS COUNT HEADER ---
  Widget _buildResultsCountHeader(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Showing $count student${count == 1 ? '' : 's'}',
            style: AdminTextStyles.caption(
              fontWeight: FontWeight.w600,
              color: context.palette.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        if (_searchController.text.isNotEmpty ||
            _selectedFilterId != 'all' ||
            _selectedClassroomId != 'all')
          InkWell(
            onTap: () {
              _searchController.clear();
              setState(() {
                _selectedFilterId = 'all';
                _selectedClassroomId = 'all';
              });
            },
            child: Row(
              children: [
                const Icon(
                  Icons.refresh_rounded,
                  size: 14,
                  color: AppColors.skyBlueDark,
                ),
                const SizedBox(width: 4),
                Text(
                  'Reset Filters'.tr(),
                  style: AdminTextStyles.caption(
                    color: AppColors.skyBlueDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else
          Text(
            'Sorted by: $_sortBy',
            style: AdminTextStyles.caption(fontSize: 11.5),
          ),
      ],
    );
  }

  Widget _buildSortMenu() {
    return PopupMenuButton<String>(
      icon: Container(
        height: 46,
        width: 46,
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.palette.border),
        ),
        child:  Icon(
          Icons.sort_rounded,
          color: context.palette.textPrimary,
          size: 20,
        ),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (val) => setState(() => _sortBy = val),
      itemBuilder: (ctx) => [
        PopupMenuItem(value: 'Name (A-Z)', child: Text('Name (A-Z)'.tr())),
        PopupMenuItem(value: 'Name (Z-A)', child: Text('Name (Z-A)'.tr())),
        const PopupMenuItem(
          value: 'Recent Enrollment',
          child: Text('Recent Enrollment'),
        ),
        const PopupMenuItem(value: 'Age', child: Text('Age (Youngest First)')),
      ],
    );
  }

  // --- 5. VIEW STUDENT PROFILE MODAL ---
  void _showStudentDetails(BuildContext context, AdminStudentModel student) {
    final studentInvoices = repo.fees
        .where((f) => f.studentId == student.id)
        .toList();
    final totalInvoiced = studentInvoices.fold(0.0, (sum, f) => sum + f.amount);
    final totalPaid = studentInvoices.fold(0.0, (sum, f) => sum + f.paidAmount);
    final outstanding = totalInvoiced - totalPaid;

    showAdminBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.88,
          decoration:  BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Profile Card
                      Center(
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: context.palette.peachTint,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.accentPeach.withValues(
                                    alpha: 0.6,
                                  ),
                                  width: 2.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                student.avatarEmoji,
                                style: const TextStyle(fontSize: 42),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              student.fullName,
                              style: AdminTextStyles.welcomeHeading(
                                fontSize: 22,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.palette.skyTint,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    student.studentDisplayId,
                                    style: AdminTextStyles.badge(
                                      color: AppColors.skyBlueDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusChip(
                                  label: student.status.label,
                                  type:
                                      student.status ==
                                          StudentEnrollmentStatus.active
                                      ? StatusChipType.active
                                      : student.status ==
                                            StudentEnrollmentStatus.pending
                                      ? StatusChipType.pending
                                      : StatusChipType.inactive,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Section 1: Classroom & Enrollment
                      _buildProfileSectionCard(
                        title: 'Nursery & Classroom Assignment',
                        icon: Icons.school_outlined,
                        accentColor: AppColors.skyBlueDark,
                        children: [
                          _buildDetailRow(
                            'Assigned Classroom',
                            '${student.classroomName} (${student.classroomId})',
                          ),
                          _buildDetailRow(
                            'Date of Birth',
                            '${student.formattedDOB} (${student.age} years old)',
                          ),
                          _buildDetailRow('Gender', student.gender),
                          _buildDetailRow(
                            'Enrollment Date',
                            student.formattedEnrollmentDate,
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Section 2: Guardian & Emergency Contacts
                      _buildProfileSectionCard(
                        title: 'Guardian & Emergency Contacts',
                        icon: Icons.family_restroom_rounded,
                        accentColor: AppColors.mintGreenDark,
                        children: [
                          _buildDetailRow(
                            'Parent / Guardian',
                            '${student.parentName} (${student.relationship})',
                          ),
                          _buildDetailRow('Primary Phone', student.parentPhone),
                          _buildDetailRow(
                            'Email Address',
                            student.parentEmail.isNotEmpty
                                ? student.parentEmail
                                : 'Not provided',
                          ),
                          _buildDetailRow(
                            'Emergency Contact',
                            student.emergencyContact,
                          ),
                          if (student.secondaryEmergencyContact.isNotEmpty)
                            _buildDetailRow(
                              'Secondary Emergency',
                              student.secondaryEmergencyContact,
                            ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Section 3: Health & Dietary Care
                      _buildProfileSectionCard(
                        title: 'Health & Dietary Care',
                        icon: Icons.health_and_safety_outlined,
                        accentColor: AppColors.lavenderDark,
                        children: [
                          _buildDetailRow('Blood Group', student.bloodGroup),
                          _buildDetailRow(
                            'Allergies / Diet',
                            student.allergiesDietary.isNotEmpty
                                ? student.allergiesDietary.join(', ')
                                : 'None declared',
                          ),
                          if (student.emergencyNotes.isNotEmpty)
                            _buildDetailRow(
                              'Emergency Medical Notes',
                              student.emergencyNotes,
                            ),
                          if (student.notes.isNotEmpty)
                            _buildDetailRow('General Notes', student.notes),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Section 4: Associated Fee Summary
                      _buildProfileSectionCard(
                        title: 'Associated Fee Summary',
                        icon: Icons.receipt_long_rounded,
                        accentColor: AppColors.yellowDark,
                        children: [
                          _buildDetailRow(
                            'Total Invoices',
                            '${studentInvoices.length} billed cycle(s)',
                          ),
                          _buildDetailRow(
                            'Total Invoiced',
                            'Rs. ${totalInvoiced.toStringAsFixed(2)}',
                          ),
                          _buildDetailRow(
                            'Total Paid',
                            'Rs. ${totalPaid.toStringAsFixed(2)}',
                          ),
                          _buildDetailRow(
                            'Outstanding Balance',
                            'Rs. ${outstanding.toStringAsFixed(2)}',
                            valueColor: outstanding > 0
                                ? AppColors.error
                                : AppColors.success,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.skyBlueDark,
                                side: const BorderSide(
                                  color: AppColors.skyBlueDark,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed:
                                  student.isArchived || !repo.canManageStudents
                                  ? null
                                  : () {
                                      Navigator.pop(ctx);
                                      _openStudentForm(
                                        context,
                                        student: student,
                                      );
                                    },
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text('Edit Student'.tr()),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primarySkyBlue,
                                foregroundColor: context.palette.textPrimary,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                AdminScope.push(
                                  context,
                                  FeeManagementScreen(
                                    showBackButton: true,
                                    initialStudentId: student.id,
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.receipt_long_rounded,
                                size: 18,
                              ),
                              label: const Text('Fee Ledger'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileSectionCard({
    required String title,
    required IconData icon,
    required Color accentColor,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Text(title, style: AdminTextStyles.cardTitle(fontSize: 14.5)),
            ],
          ),
          const SizedBox(height: 8),
           Divider(height: 1, color: context.palette.border),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: AdminTextStyles.caption(
                color: context.palette.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AdminTextStyles.bodyMedium(
                fontSize: 13.5,
                color: valueColor ?? context.palette.textPrimary,
                fontWeight: valueColor != null
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 6. REGISTER / EDIT STUDENT MODAL FORM ---
  void _openStudentForm(BuildContext context, {AdminStudentModel? student}) {
    if (student?.isArchived == true || !repo.canManageStudents) return;
    final isEditing = student != null;
    final verifiedGuardians = repo.usesVerifiedGuardians;
    final nurseryId = repo.nursery.id;
    var guardianUids = student?.guardianUids.join(', ') ?? '';
    var enrollmentReference = student?.studentDisplayId ?? '';
    var saving = false;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(text: student?.fullName ?? '');
    final parentNameController = TextEditingController(
      text: student?.parentName ?? '',
    );
    final parentPhoneController = TextEditingController(
      text: student?.parentPhone ?? '',
    );
    final parentEmailController = TextEditingController(
      text: student?.parentEmail ?? '',
    );
    final emergencyController = TextEditingController(
      text: student?.emergencyContact ?? '',
    );
    final secondaryEmergencyController = TextEditingController(
      text: student?.secondaryEmergencyContact ?? '',
    );
    final allergiesController = TextEditingController(
      text: student?.allergiesDietary.join(', ') ?? '',
    );
    final emergencyNotesController = TextEditingController(
      text: student?.emergencyNotes ?? '',
    );
    final notesController = TextEditingController(text: student?.notes ?? '');

    DateTime selectedDOB =
        student?.dateOfBirth ??
        DateTime.now().subtract(const Duration(days: 365 * 3));
    DateTime selectedEnrollmentDate = student?.enrollmentDate ?? DateTime.now();
    String selectedGender =
        const ['Girl', 'Boy', 'Other'].contains(student?.gender)
        ? student!.gender
        : 'Girl';
    String selectedRelationship =
        const [
          'Mother',
          'Father',
          'Guardian',
          'Grandparent',
          'Other',
        ].contains(student?.relationship)
        ? student!.relationship
        : 'Mother';
    String selectedBloodGroup =
        const [
          'A+',
          'A-',
          'B+',
          'B-',
          'AB+',
          'AB-',
          'O+',
          'O-',
        ].contains(student?.bloodGroup)
        ? student!.bloodGroup
        : 'A+';
    String selectedAvatarEmoji =
        student?.avatarEmoji ?? (selectedGender == 'Girl' ? '👧' : '👦');

    // Default to first active classroom
    String selectedClassroomId =
        student?.classroomId ??
        (repo.classrooms.isNotEmpty ? repo.classrooms.first.id : '');
    StudentEnrollmentStatus selectedStatus =
        student?.status ?? StudentEnrollmentStatus.active;
    String? formError;

    final avatarOptions = ['👧', '👦', '🧒', '👶', '🌟', '🎨', '🧸', '🦁'];

    showAdminBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final selectedClass = repo.getClassroomById(selectedClassroomId);
            final enrolledInClass = repo.getStudentCountInClassroom(
              selectedClassroomId,
            );
            final capacity = selectedClass?.capacity ?? 0;
            final isClassFull =
                selectedClass != null &&
                enrolledInClass >= capacity &&
                (!isEditing || student.classroomId != selectedClassroomId);
            final availableSpots = capacity - enrolledInClass;

            List<String> commaList(String value) => value
                .split(',')
                .map((item) => item.trim())
                .where((item) => item.isNotEmpty)
                .toList();

            Future<void> submit() async {
              if (saving || !formKey.currentState!.validate()) return;
              if (repo.nursery.id != nurseryId || !repo.canManageStudents) {
                setModalState(
                  () => formError =
                      'The admin session changed. Reopen this form.',
                );
                return;
              }
              final classroom = repo.getClassroomById(selectedClassroomId);
              if (classroom == null &&
                  (!verifiedGuardians || selectedClassroomId.isNotEmpty)) {
                setModalState(() => formError = 'Invalid classroom selected.');
                return;
              }
              if (!verifiedGuardians && isClassFull && classroom != null) {
                setModalState(
                  () => formError =
                      'Classroom "${classroom.name}" is already at full capacity (${classroom.capacity}).',
                );
                return;
              }

              final linkedGuardians = verifiedGuardians
                  ? commaList(guardianUids)
                  : student?.guardianUids ?? const <String>[];
              final draft = AdminStudentModel(
                id:
                    student?.id ??
                    (verifiedGuardians
                        ? ''
                        : 'child_${DateTime.now().millisecondsSinceEpoch}'),
                studentDisplayId: verifiedGuardians
                    ? enrollmentReference.trim()
                    : student?.studentDisplayId ??
                          'SN-${(repo.totalStudentsCount + 1).toString().padLeft(3, '0')}',
                fullName: nameController.text.trim(),
                dateOfBirth: selectedDOB,
                gender: selectedGender,
                avatarEmoji: selectedAvatarEmoji,
                bloodGroup: selectedBloodGroup,
                parentGuardianId: verifiedGuardians
                    ? linkedGuardians.first
                    : student?.parentGuardianId ??
                          'guardian_${DateTime.now().millisecondsSinceEpoch}',
                guardianUids: linkedGuardians,
                parentName: parentNameController.text.trim(),
                relationship: selectedRelationship,
                parentPhone: parentPhoneController.text.trim(),
                parentEmail: parentEmailController.text.trim(),
                classroomId: classroom?.id ?? '',
                classroomName: classroom?.name ?? '',
                enrollmentDate: selectedEnrollmentDate,
                status: selectedStatus,
                emergencyContact: emergencyController.text.trim(),
                secondaryEmergencyContact: secondaryEmergencyController.text
                    .trim(),
                allergiesDietary: commaList(allergiesController.text),
                emergencyNotes: emergencyNotesController.text.trim(),
                notes: notesController.text.trim(),
              );

              setModalState(() {
                saving = true;
                formError = null;
              });
              final err = await repo.saveStudent(draft, creating: !isEditing);
              if (!ctx.mounted ||
                  !context.mounted ||
                  ModalRoute.of(ctx)?.isCurrent != true) {
                return;
              }
              if (err != null) {
                setModalState(() {
                  saving = false;
                  formError = err;
                });
                return;
              }
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isEditing
                        ? 'Updated ${draft.fullName} successfully.'
                        : 'Registered ${draft.fullName} successfully.',
                  ),
                  backgroundColor: AppColors.success,
                ),
              );
            }

            // Live Nursery age calculation
            final now = DateTime.now();
            int computedAge = now.year - selectedDOB.year;
            if (now.month < selectedDOB.month ||
                (now.month == selectedDOB.month && now.day < selectedDOB.day)) {
              computedAge--;
            }
            final isUnderAge = computedAge < 1;
            final isOverAge = computedAge > 6;

            return Container(
              height: MediaQuery.of(context).size.height * 0.92,
              decoration:  BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.palette.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            isEditing
                                ? 'Edit Student Details'
                                : 'Register New Student',
                            style: AdminTextStyles.welcomeHeading(fontSize: 19),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                   Divider(height: 1, color: context.palette.border),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        left: 20,
                        right: 20,
                        top: 16,
                        bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                      ),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (formError != null)
                              FormValidationMessage(
                                message: formError!,
                                onDismiss: () =>
                                    setModalState(() => formError = null),
                              ),

                            // ==================== SECTION 1: PERSONAL INFORMATION ====================
                            _buildFormSectionHeader(
                              '1. Personal Information',
                              Icons.face_rounded,
                              AppColors.skyBlueDark,
                            ),
                            const SizedBox(height: 10),

                            // Avatar selector
                            Text(
                              'Child Avatar',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: avatarOptions.map((emoji) {
                                  final isSelected =
                                      selectedAvatarEmoji == emoji;
                                  return GestureDetector(
                                    onTap: () => setModalState(
                                      () => selectedAvatarEmoji = emoji,
                                    ),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? context.palette.skyTint
                                            : context.palette.background,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.skyBlueDark
                                              : context.palette.border,
                                          width: isSelected ? 2.5 : 1,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        emoji,
                                        style: const TextStyle(fontSize: 22),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Student Full Name
                            FormTextField(
                              label: 'Student Full Name',
                              hint: 'e.g. Amaya Perera',
                              controller: nameController,
                              isRequired: true,
                              prefixIcon: Icons.badge_outlined,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Student full name is required.';
                                }
                                if (val.trim().length < 3) {
                                  return 'Name must be at least 3 characters.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // Date of Birth & Gender
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Date of Birth *'.tr(),
                                        style: AdminTextStyles.formLabel(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () async {
                                          final picked = await showDatePicker(
                                            context: context,
                                            initialDate: selectedDOB,
                                            firstDate: DateTime(2018),
                                            lastDate: DateTime.now(),
                                          );
                                          if (picked != null) {
                                            setModalState(
                                              () => selectedDOB = picked,
                                            );
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: context.palette.border,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${selectedDOB.year}-${selectedDOB.month.toString().padLeft(2, '0')}-${selectedDOB.day.toString().padLeft(2, '0')} ($computedAge yrs)',
                                                  style:
                                                      AdminTextStyles.formText(),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                               Icon(
                                                Icons.calendar_month_outlined,
                                                size: 18,
                                                color: context.palette.textSecondary,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Gender'.tr(),
                                        style: AdminTextStyles.formLabel(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        initialValue: selectedGender,
                                        style: AdminTextStyles.formText(),
                                        decoration: InputDecoration(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            borderSide:  BorderSide(
                                              color: context.palette.border,
                                            ),
                                          ),
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                            value: 'Girl',
                                            child: Text('Girl 👧'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'Boy',
                                            child: Text('Boy 👦'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'Other',
                                            child: Text('Other 🧒'),
                                          ),
                                        ],
                                        onChanged: (val) {
                                          if (val != null) {
                                            setModalState(() {
                                              selectedGender = val;
                                              if (!isEditing) {
                                                selectedAvatarEmoji =
                                                    val == 'Girl' ? '👧' : '👦';
                                              }
                                            });
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            if (isUnderAge || isOverAge)
                              Padding(
                                padding: const EdgeInsets.only(top: 6.0),
                                child: Text(
                                  isUnderAge
                                      ? 'Notice: Child is under 1 year old (Infant care).'
                                      : 'Notice: Child is over 6 years old (Preschool graduation age).',
                                  style: AdminTextStyles.caption(
                                    color: AppColors.yellowDark,
                                  ),
                                ),
                              ),

                            const SizedBox(height: 14),

                            // Blood Group
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Blood Group'.tr(),
                                        style: AdminTextStyles.formLabel(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        initialValue: selectedBloodGroup,
                                        style: AdminTextStyles.formText(),
                                        decoration: InputDecoration(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            borderSide:  BorderSide(
                                              color: context.palette.border,
                                            ),
                                          ),
                                        ),
                                        items:
                                            const [
                                                  'A+',
                                                  'A-',
                                                  'B+',
                                                  'B-',
                                                  'AB+',
                                                  'AB-',
                                                  'O+',
                                                  'O-',
                                                ]
                                                .map(
                                                  (bg) => DropdownMenuItem(
                                                    value: bg,
                                                    child: Text(bg),
                                                  ),
                                                )
                                                .toList(),
                                        onChanged: (val) {
                                          if (val != null) {
                                            setModalState(
                                              () => selectedBloodGroup = val,
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ==================== SECTION 2: GUARDIAN INFORMATION ====================
                            _buildFormSectionHeader(
                              '2. Guardian Information',
                              Icons.family_restroom_rounded,
                              AppColors.mintGreenDark,
                            ),
                            const SizedBox(height: 10),

                            if (verifiedGuardians) ...[
                              TextFormField(
                                initialValue: guardianUids,
                                decoration: const InputDecoration(
                                  labelText: 'Guardian account UIDs',
                                  helperText: 'Separate multiple Firebase account UIDs with commas.',
                                ),
                                onChanged: (value) => guardianUids = value,
                                validator: (value) =>
                                    (value ?? '')
                                        .split(',')
                                        .every((uid) => uid.trim().isEmpty)
                                    ? 'Enter at least one guardian account UID.'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                initialValue: enrollmentReference,
                                decoration: const InputDecoration(
                                  labelText: 'Enrollment reference',
                                ),
                                onChanged: (value) =>
                                    enrollmentReference = value,
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty
                                    ? 'Enter a unique enrollment reference.'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                            ],

                            FormTextField(
                              label: 'Parent or Guardian Full Name',
                              hint: 'e.g. Mr. Sunil Perera',
                              controller: parentNameController,
                              isRequired: true,
                              prefixIcon: Icons.person_outline,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Parent/guardian name is required.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Relationship *',
                                        style: AdminTextStyles.formLabel(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        initialValue: selectedRelationship,
                                        style: AdminTextStyles.formText(),
                                        decoration: InputDecoration(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            borderSide:  BorderSide(
                                              color: context.palette.border,
                                            ),
                                          ),
                                        ),
                                        items:
                                            const [
                                                  'Mother',
                                                  'Father',
                                                  'Guardian',
                                                  'Grandparent',
                                                  'Other',
                                                ]
                                                .map(
                                                  (r) => DropdownMenuItem(
                                                    value: r,
                                                    child: Text(r),
                                                  ),
                                                )
                                                .toList(),
                                        onChanged: (val) {
                                          if (val != null) {
                                            setModalState(
                                              () => selectedRelationship = val,
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FormTextField(
                                    label: 'Guardian Phone',
                                    hint: '+94 77 123 4567',
                                    controller: parentPhoneController,
                                    isRequired: true,
                                    keyboardType: TextInputType.phone,
                                    prefixIcon: Icons.phone_outlined,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Phone is required.';
                                      }
                                      if (val.trim().length < 8) {
                                        return 'Invalid phone number.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Guardian Email (Optional)',
                              hint: 'parent@example.com',
                              controller: parentEmailController,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.email_outlined,
                              validator: (val) {
                                if (val != null && val.trim().isNotEmpty) {
                                  if (!val.contains('@') ||
                                      !val.contains('.')) {
                                    return 'Please enter a valid email address.';
                                  }
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: FormTextField(
                                    label: 'Emergency Contact',
                                    hint: '+94 77 987 6543',
                                    controller: emergencyController,
                                    isRequired: true,
                                    keyboardType: TextInputType.phone,
                                    prefixIcon: Icons.emergency_outlined,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Emergency contact required.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FormTextField(
                                    label: 'Secondary Contact (Opt)',
                                    hint: '+94 71 555 1234',
                                    controller: secondaryEmergencyController,
                                    keyboardType: TextInputType.phone,
                                    prefixIcon: Icons.phone_callback_outlined,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ==================== SECTION 3: NURSERY INFORMATION ====================
                            _buildFormSectionHeader(
                              '3. Nursery Information',
                              Icons.meeting_room_outlined,
                              AppColors.lavenderDark,
                            ),
                            const SizedBox(height: 10),

                            // Assigned Classroom Dropdown
                            Text(
                              'Assigned Classroom *'.tr(),
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  repo.getClassroomById(selectedClassroomId) !=
                                          null ||
                                      verifiedGuardians &&
                                          selectedClassroomId.isEmpty
                                  ? selectedClassroomId
                                  : null,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide:  BorderSide(
                                    color: context.palette.border,
                                  ),
                                ),
                              ),
                              items: [
                                if (verifiedGuardians)
                                  const DropdownMenuItem(
                                    value: '',
                                    child: Text('Unassigned'),
                                  ),
                                ...repo.classrooms.map((c) {
                                  final count = repo.getStudentCountInClassroom(
                                    c.id,
                                  );
                                  final spots = c.capacity - count;
                                  return DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      '${c.emoji} ${c.name} ($count/${c.capacity} • $spots places)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() {
                                    selectedClassroomId = val;
                                    formError = null;
                                  });
                                }
                              },
                            ),
                            if (isClassFull &&
                                (!verifiedGuardians ||
                                    selectedStatus ==
                                        StudentEnrollmentStatus.active))
                              Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  'Warning: Classroom is at max capacity ($capacity students). Cannot assign without expanding room capacity.',
                                  style: AdminTextStyles.caption(
                                    color: AppColors.error,
                                  ),
                                ),
                              )
                            else if (selectedClass != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  'Room Capacity: $enrolledInClass / $capacity ($availableSpots places left)',
                                  style: AdminTextStyles.caption(
                                    color: AppColors.mintGreenDark,
                                  ),
                                ),
                              ),

                            const SizedBox(height: 14),

                            // Enrollment Date & Status Row
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Enrollment Date'.tr(),
                                        style: AdminTextStyles.formLabel(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () async {
                                          final picked = await showDatePicker(
                                            context: context,
                                            initialDate: selectedEnrollmentDate,
                                            firstDate: DateTime(2020),
                                            lastDate: DateTime.now().add(
                                              const Duration(days: 365),
                                            ),
                                          );
                                          if (picked != null) {
                                            setModalState(
                                              () => selectedEnrollmentDate =
                                                  picked,
                                            );
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: context.palette.border,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${selectedEnrollmentDate.year}-${selectedEnrollmentDate.month.toString().padLeft(2, '0')}-${selectedEnrollmentDate.day.toString().padLeft(2, '0')}',
                                                  style:
                                                      AdminTextStyles.formText(),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                               Icon(
                                                Icons.event_outlined,
                                                size: 18,
                                                color: context.palette.textSecondary,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Enrollment Status',
                                        style: AdminTextStyles.formLabel(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<
                                        StudentEnrollmentStatus
                                      >(
                                        isExpanded: true,
                                        initialValue: selectedStatus,
                                        style: AdminTextStyles.formText(),
                                        decoration: InputDecoration(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            borderSide:  BorderSide(
                                              color: context.palette.border,
                                            ),
                                          ),
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                            value:
                                                StudentEnrollmentStatus.active,
                                            child: Text('Active'),
                                          ),
                                          DropdownMenuItem(
                                            value:
                                                StudentEnrollmentStatus.pending,
                                            child: Text('Pending'),
                                          ),
                                          DropdownMenuItem(
                                            value: StudentEnrollmentStatus
                                                .inactive,
                                            child: Text('Archived'),
                                          ),
                                        ],
                                        onChanged: (val) {
                                          if (val != null) {
                                            setModalState(
                                              () => selectedStatus = val,
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ==================== SECTION 4: ADDITIONAL INFORMATION ====================
                            _buildFormSectionHeader(
                              '4. Health & Additional Notes',
                              Icons.notes_rounded,
                              AppColors.yellowDark,
                            ),
                            const SizedBox(height: 10),

                            FormTextField(
                              label: 'Allergies & Dietary Restrictions',
                              hint: 'e.g. Peanuts, Gluten sensitivity, Lactose-free',
                              controller: allergiesController,
                              prefixIcon: Icons.health_and_safety_outlined,
                            ),
                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Emergency Medical Notes',
                              hint: 'Special asthma inhaler protocol, EpiPen instructions, etc.',
                              controller: emergencyNotesController,
                              maxLines: 2,
                              prefixIcon: Icons.medical_services_outlined,
                            ),
                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'General Administrative Notes',
                              hint: 'Nap preferences, comfort toy, pickup authorization list...',
                              controller: notesController,
                              maxLines: 2,
                            ),

                            const SizedBox(height: 24),

                            // Submit Button
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: context.palette.isDark
                                      ? AppColors.skyBlueDark
                                      : AppColors.primarySkyBlue,
                                  foregroundColor: context.palette.isDark
                                      ? Colors.white
                                      : AppColors.primaryText,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: saving ? null : submit,
                                child: Text(
                                  saving
                                      ? 'Saving…'
                                      : (isEditing
                                            ? 'Save Changes'
                                            : 'Complete Registration'),
                                  style: AdminTextStyles.button(
                                    color: context.palette.isDark
                                        ? Colors.white
                                        : AppColors.primaryText,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFormSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: AdminTextStyles.cardTitle(fontSize: 15)),
        ),
      ],
    );
  }

  // --- 7. DELETE / ARCHIVE CONFIRMATION ---
  void _confirmDeleteStudent(
    BuildContext context,
    AdminStudentModel student,
  ) async {
    if (student.isArchived) return;
    final messenger = ScaffoldMessenger.of(context);
    final alwaysArchive = repo.usesVerifiedGuardians;
    final activeInvoices = repo.fees
        .where((f) => f.studentId == student.id && f.outstandingAmount > 0)
        .toList();

    final result = await ConfirmationDialog.show(
      context,
      title: alwaysArchive
          ? 'Archive Student Record?'
          : 'Remove Student Record?',
      message: alwaysArchive
          ? 'Archive "${student.fullName}" and retain their enrollment history?'
          : 'Are you sure you want to remove "${student.fullName}" from the nursery records?',
      consequenceWarning: alwaysArchive
          ? 'The record and its linked attendance, invoices, and observations will be retained.'
          : activeInvoices.isNotEmpty
          ? 'Notice: Student has ${activeInvoices.length} outstanding fee invoice(s). To maintain financial integrity and audit records, the record will be archived instead of deleted.'
          : 'This will remove the student from classroom "${student.classroomName}".',
      confirmLabel: alwaysArchive || activeInvoices.isNotEmpty
          ? 'Archive Record'
          : 'Delete Student',
      confirmColor: alwaysArchive || activeInvoices.isNotEmpty
          ? AppColors.yellowDark
          : AppColors.error,
    );

    if (result == true && mounted) {
      final err = await repo.archiveStudent(student.id);
      if (!mounted) return;
      if (err != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              alwaysArchive || activeInvoices.isNotEmpty
                  ? 'Archived ${student.fullName} safely.'
                  : 'Deleted ${student.fullName}.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}
