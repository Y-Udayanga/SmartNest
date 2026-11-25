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
import '../widgets/staff_management_card.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class StaffManagementScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const StaffManagementScreen({super.key, this.showAppBarBackButton = false});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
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

  @override
  Widget build(BuildContext context) {
    final staffList = repo.getFilteredStaff(
      query: _searchController.text,
      categoryFilter: _selectedFilterId,
      classroomId: _selectedClassroomId,
      sortBy: _sortBy,
    );

    final filterOptions = [
      FilterOption(id: 'all', label: 'All Staff', count: repo.totalStaffCount),
      FilterOption(
        id: 'teachers',
        label: 'Teachers',
        count: repo.activeTeachersCount,
      ),
      FilterOption(
        id: 'assistants',
        label: 'Assistants',
        count: repo.staff.where((s) => s.jobRole.isAssistantRole).length,
      ),
      FilterOption(
        id: 'other',
        label: 'Other Staff',
        count: repo.otherStaffCount,
      ),
      FilterOption(id: 'active', label: 'Active', count: repo.activeStaffCount),
      FilterOption(
        id: 'inactive',
        label: 'Inactive / On Leave',
        count: repo.staff
            .where((s) => s.employmentStatus != StaffEmploymentStatus.active)
            .length,
      ),
    ];

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? const AdminAppBar(title: 'Teachers & Staff', showBackButton: true)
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

              // 2. STAFF OVERVIEW DASHBOARD SUMMARY CARDS
              _buildOverviewSummaryCards(),

              const SizedBox(height: 16),

              // 3. SEARCH & FILTER BAR
              SearchFilterBar(
                searchHint:
                    'Search staff by name, ID (STF-001), email, role...',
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

              // 4. CLASSROOM FILTER CHIPS
              _buildClassroomFilterChips(),

              const SizedBox(height: 12),

              // 5. RESULTS COUNT & ACTIVE FILTERS HEADER
              SizedBox(key: _resultsAnchor, height: 1),
              _buildResultsCountHeader(staffList.length),

              const SizedBox(height: 10),

              // 6. STAFF LIST OR EMPTY STATE
              if (staffList.isEmpty)
                EmptyStateWidget(
                  title: 'No Staff Records',
                  description: _searchController.text.isNotEmpty
                      ? 'No staff members matched "${_searchController.text}". Try clearing your search or filters.'
                      : 'No staff members registered in this category.',
                  actionLabel: 'Add Staff Member',
                  onAction: () => _openStaffForm(context),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: staffList.length,
                  itemBuilder: (ctx, i) {
                    final stf = staffList[i];
                    return StaffManagementCard(
                      staff: stf,
                      onTap: () => _showStaffDetails(context, stf),
                      onEdit: () => _openStaffForm(context, staff: stf),
                      onManageAssignment: () =>
                          _openAssignmentModal(context, staff: stf),
                      onToggleStatus: () async {
                        final newStatus =
                            stf.employmentStatus == StaffEmploymentStatus.active
                            ? StaffEmploymentStatus.onLeave
                            : StaffEmploymentStatus.active;
                        final error = await repo.changeStaffStatus(
                          stf.id,
                          newStatus,
                        );
                        if (context.mounted && error != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(error)));
                        }
                      },
                      onDelete: () => _confirmDeleteStaff(context, stf),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_staff_fab'),
        heroTag: 'add_staff_fab',
        backgroundColor: context.palette.isDark ? AppColors.skyBlueDark : AppColors.primarySkyBlue,
        foregroundColor: context.palette.isDark ? Colors.white : AppColors.primaryText,
        elevation: 3,
        onPressed: () => _openStaffForm(context),
        icon: const Icon(Icons.person_add_alt_rounded),
        label: Text(
          'Add Staff',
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
            context.palette.lavenderTint.withValues(alpha: 0.9),
            context.palette.skyTint.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.lavenderDark.withValues(alpha: 0.2),
        ),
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
                          'Teachers & Staff',
                          style: AdminTextStyles.welcomeHeading(fontSize: 22),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.lavenderDark,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${repo.totalStaffCount} Members',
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
                      'Meet the people who make learning special! Manage nursery educators, classroom allocations, and staff records.',
                      style: AdminTextStyles.bodyMedium(
                        fontSize: 13,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Friendly teacher-themed illustration badge
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.lavender, width: 2),
                  boxShadow:  [
                    BoxShadow(
                      color: context.palette.shadow,
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text('👩‍🏫', style: TextStyle(fontSize: 28)),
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
                  backgroundColor: AppColors.lavenderDark,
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
                onPressed: () => _openStaffForm(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  'Add Staff',
                  style: AdminTextStyles.button(
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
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
                      Icons.supervised_user_circle_outlined,
                      size: 15,
                      color: AppColors.mintGreenDark,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Ratio: ${repo.staffToChildRatio}',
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
          title: 'Total Staff',
          value: '${repo.totalStaffCount}',
          subtitle: '${repo.activeStaffCount} Active Employed',
          icon: Icons.badge_outlined,
          iconColor: AppColors.skyBlueDark,
          accentBackground: context.palette.skyTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('activeTeachers'),
          title: 'Active Teachers',
          value: '${repo.activeTeachersCount}',
          subtitle: 'Classroom Educators',
          badgeText: 'Teaching',
          badgeColor: AppColors.mintGreenDark,
          icon: Icons.school_outlined,
          iconColor: AppColors.mintGreenDark,
          accentBackground: context.palette.mintTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('other'),
          title: 'Other Staff',
          value: '${repo.otherStaffCount}',
          subtitle: 'Nursing, Support, Admin',
          badgeText: 'Support',
          badgeColor: AppColors.lavenderDark,
          icon: Icons.support_agent_outlined,
          iconColor: AppColors.lavenderDark,
          accentBackground: context.palette.lavenderTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('unassignedTeachers'),
          title: 'Unassigned Teachers',
          value: '${repo.unassignedTeachersCount}',
          subtitle: 'Available for Roster',
          badgeText: repo.unassignedTeachersCount > 0 ? 'Floating' : 'Zero',
          badgeColor: repo.unassignedTeachersCount > 0
              ? AppColors.yellowDark
              : AppColors.mintGreenDark,
          icon: Icons.person_search_outlined,
          iconColor: repo.unassignedTeachersCount > 0
              ? AppColors.yellowDark
              : AppColors.mintGreenDark,
          accentBackground: context.palette.yellowTint,
        ),
      ],
    );
  }

  // --- 3. CLASSROOM FILTER CHIPS ---
  Widget _buildClassroomFilterChips() {
    final unassignedCount = repo.staff
        .where((s) => s.assignedClassroomIds.isEmpty)
        .length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: Text(
              'All Rooms (${repo.totalStaffCount})',
              style: AdminTextStyles.badge(
                color: _selectedClassroomId == 'all'
                    ? Colors.white
                    : context.palette.textSecondary,
                fontSize: 12,
              ),
            ),
            selected: _selectedClassroomId == 'all',
            onSelected: (_) => setState(() => _selectedClassroomId = 'all'),
            selectedColor: AppColors.lavenderDark,
            backgroundColor: context.palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 6),
          ChoiceChip(
            label: Text(
              'Floating / Unassigned ($unassignedCount)',
              style: AdminTextStyles.badge(
                color: _selectedClassroomId == 'unassigned'
                    ? Colors.white
                    : context.palette.textSecondary,
                fontSize: 12,
              ),
            ),
            selected: _selectedClassroomId == 'unassigned',
            onSelected: (_) =>
                setState(() => _selectedClassroomId = 'unassigned'),
            selectedColor: AppColors.lavenderDark,
            backgroundColor: context.palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          ...repo.classrooms.map((cls) {
            final isSelected = _selectedClassroomId == cls.id;
            final count = repo.staff
                .where((s) => s.assignedClassroomIds.contains(cls.id))
                .length;
            return Padding(
              padding: const EdgeInsets.only(left: 6.0),
              child: ChoiceChip(
                label: Text(
                  '${cls.emoji} ${cls.name} ($count staff)',
                  style: AdminTextStyles.badge(
                    color: isSelected ? Colors.white : context.palette.textSecondary,
                    fontSize: 12,
                  ),
                ),
                selected: isSelected,
                onSelected: (_) =>
                    setState(() => _selectedClassroomId = cls.id),
                selectedColor: AppColors.lavenderDark,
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
            'Showing $count staff member${count == 1 ? '' : 's'}',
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
                  color: AppColors.lavenderDark,
                ),
                const SizedBox(width: 4),
                Text(
                  'Reset Filters'.tr(),
                  style: AdminTextStyles.caption(
                    color: AppColors.lavenderDark,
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
        const PopupMenuItem(value: 'Role', child: Text('Job Role')),
        const PopupMenuItem(
          value: 'Experience',
          child: Text('Experience (Most First)'),
        ),
      ],
    );
  }

  // --- 5. VIEW STAFF DETAILS MODAL ---
  void _showStaffDetails(BuildContext context, AdminStaffModel staff) {
    showAdminBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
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
                      // Header Card
                      Center(
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: context.palette.lavenderTint,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.lavender.withValues(
                                    alpha: 0.6,
                                  ),
                                  width: 2.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                staff.avatarEmoji,
                                style: const TextStyle(fontSize: 42),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${staff.title} ${staff.fullName}',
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
                                    staff.staffDisplayId,
                                    style: AdminTextStyles.badge(
                                      color: AppColors.skyBlueDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusChip(
                                  label: staff.employmentStatus.label,
                                  type:
                                      staff.employmentStatus ==
                                          StaffEmploymentStatus.active
                                      ? StatusChipType.active
                                      : staff.employmentStatus ==
                                            StaffEmploymentStatus.onLeave
                                      ? StatusChipType.pending
                                      : StatusChipType.inactive,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Section 1: Employment Details
                      _buildProfileSectionCard(
                        title: 'Employment & Position',
                        icon: Icons.work_outline_rounded,
                        accentColor: AppColors.lavenderDark,
                        children: [
                          _buildDetailRow(
                            'Position / Role',
                            staff.jobRole.label,
                          ),
                          _buildDetailRow(
                            'Employment Status',
                            staff.employmentStatus.label,
                          ),
                          _buildDetailRow(
                            'Experience',
                            '${staff.yearsOfExperience} Years in Early Childhood',
                          ),
                          _buildDetailRow(
                            'Joining Date',
                            staff.formattedJoiningDate,
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Section 2: Contact Details
                      _buildProfileSectionCard(
                        title: 'Contact Information',
                        icon: Icons.contact_mail_outlined,
                        accentColor: AppColors.skyBlueDark,
                        children: [
                          _buildDetailRow('Work Email', staff.email),
                          _buildDetailRow('Phone Number', staff.phone),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Section 3: Classroom Allocations
                      _buildProfileSectionCard(
                        title: 'Classroom Assignments',
                        icon: Icons.meeting_room_outlined,
                        accentColor: AppColors.mintGreenDark,
                        children: [
                          _buildDetailRow(
                            'Primary Room',
                            staff.primaryClassroomName,
                            valueColor: staff.assignedClassroomIds.isNotEmpty
                                ? AppColors.mintGreenDark
                                : context.palette.textMuted,
                          ),
                          _buildDetailRow(
                            'All Assigned Rooms',
                            staff.assignedClassroomNames.isNotEmpty
                                ? staff.assignedClassroomNames.join(', ')
                                : 'Floating / Unassigned',
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Section 4: Qualifications & Bio
                      if (staff.qualifications.isNotEmpty ||
                          staff.bio.isNotEmpty ||
                          staff.notes.isNotEmpty)
                        _buildProfileSectionCard(
                          title: 'Qualifications & Notes',
                          icon: Icons.school_outlined,
                          accentColor: AppColors.yellowDark,
                          children: [
                            if (staff.qualifications.isNotEmpty)
                              _buildDetailRow(
                                'Qualifications',
                                staff.qualifications.join(', '),
                              ),
                            if (staff.bio.isNotEmpty)
                              _buildDetailRow(
                                'Bio & Specialization',
                                staff.bio,
                              ),
                            if (staff.notes.isNotEmpty)
                              _buildDetailRow(
                                'Administrative Notes',
                                staff.notes,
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
                              onPressed: () {
                                Navigator.pop(ctx);
                                _openStaffForm(context, staff: staff);
                              },
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text('Edit Details'.tr()),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.mintGreenDark,
                                foregroundColor: Colors.white,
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
                                _openAssignmentModal(context, staff: staff);
                              },
                              icon: const Icon(
                                Icons.meeting_room_outlined,
                                size: 18,
                              ),
                              label: const Text('Assignment'),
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

  // --- 6. ADD / EDIT STAFF FORM ---
  void _openStaffForm(BuildContext context, {AdminStaffModel? staff}) {
    if (!repo.canManageStaff) return;
    final isEditing = staff != null;
    final usesAccounts = repo.usesStaffAccounts;
    final nurseryId = repo.nursery.id;
    var authUid = staff?.authUid ?? '';
    var requestProvisioning = false;
    var saving = false;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(text: staff?.fullName ?? '');
    final titleController = TextEditingController(text: staff?.title ?? 'Ms.');
    final emailController = TextEditingController(text: staff?.email ?? '');
    final phoneController = TextEditingController(text: staff?.phone ?? '');
    final expController = TextEditingController(
      text: (staff?.yearsOfExperience ?? 5).toString(),
    );
    final qualificationsController = TextEditingController(
      text: staff?.qualifications.join(', ') ?? '',
    );
    final bioController = TextEditingController(text: staff?.bio ?? '');
    final notesController = TextEditingController(text: staff?.notes ?? '');

    StaffJobRole selectedRole = staff?.jobRole ?? StaffJobRole.leadTeacher;
    StaffEmploymentStatus selectedStatus =
        staff?.employmentStatus ?? StaffEmploymentStatus.active;
    DateTime selectedJoiningDate = staff?.joiningDate ?? DateTime.now();
    String selectedAvatarEmoji = staff?.avatarEmoji ?? '👩‍🏫';

    String selectedPrimaryClassId =
        staff?.primaryClassroomId ??
        (staff?.assignedClassroomIds.isNotEmpty == true
            ? staff!.assignedClassroomIds.first
            : '');
    List<String> selectedClassIds = List.from(
      staff?.assignedClassroomIds ?? [],
    );

    String? formError;
    final avatarOptions = [
      '👩‍🏫',
      '👨‍🏫',
      '👩‍💼',
      '👨‍💼',
      '👩‍⚕️',
      '🧑‍🏫',
      '🌟',
      '🎨',
    ];

    showAdminBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> submit() async {
              if (saving || !formKey.currentState!.validate()) return;
              if (repo.nursery.id != nurseryId || !repo.canManageStaff) {
                setModalState(
                  () => formError =
                      'The admin session changed. Reopen this form.',
                );
                return;
              }
              final rooms = [
                if (selectedClassIds.contains(selectedPrimaryClassId))
                  selectedPrimaryClassId,
                ...selectedClassIds.where((id) => id != selectedPrimaryClassId),
              ];
              final draft = AdminStaffModel(
                id:
                    staff?.id ??
                    (usesAccounts
                        ? ''
                        : 'staff_${DateTime.now().millisecondsSinceEpoch}'),
                staffDisplayId:
                    staff?.staffDisplayId ??
                    (usesAccounts
                        ? ''
                        : 'STF-${(repo.totalStaffCount + 1).toString().padLeft(3, '0')}'),
                fullName: nameController.text.trim(),
                title: titleController.text.trim(),
                jobRole: selectedRole,
                email: emailController.text.trim(),
                phone: phoneController.text.trim(),
                avatarEmoji: selectedAvatarEmoji,
                yearsOfExperience: int.tryParse(expController.text.trim()) ?? 0,
                joiningDate: selectedJoiningDate,
                employmentStatus: selectedStatus,
                assignedClassroomIds: rooms,
                assignedClassroomNames: rooms
                    .map((id) => repo.getClassroomById(id)?.name)
                    .whereType<String>()
                    .toList(),
                qualifications: qualificationsController.text
                    .split(',')
                    .map((item) => item.trim())
                    .where((item) => item.isNotEmpty)
                    .toList(),
                bio: bioController.text.trim(),
                notes: notesController.text.trim(),
              );
              setModalState(() {
                saving = true;
                formError = null;
              });
              final error = await repo.saveStaff(
                draft,
                creating: !isEditing,
                authUid: authUid.trim().isEmpty ? null : authUid.trim(),
                requestProvisioning: requestProvisioning,
              );
              if (!ctx.mounted ||
                  !context.mounted ||
                  ModalRoute.of(ctx)?.isCurrent != true) {
                return;
              }
              if (error != null) {
                setModalState(() {
                  saving = false;
                  formError = error;
                });
                return;
              }
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isEditing
                        ? 'Updated ${draft.fullName} profile.'
                        : 'Added ${draft.fullName} to staff directory.',
                  ),
                  backgroundColor: AppColors.success,
                ),
              );
            }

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
                                ? 'Edit Staff Profile'
                                : 'Add Staff Member',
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
                              Icons.person_outline,
                              AppColors.skyBlueDark,
                            ),
                            const SizedBox(height: 10),

                            // Avatar picker
                            Text(
                              'Staff Profile Avatar',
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
                                            ? context.palette.lavenderTint
                                            : context.palette.background,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.lavenderDark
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

                            Row(
                              children: [
                                SizedBox(
                                  width: 90,
                                  child: FormTextField(
                                    label: 'Title',
                                    hint: 'Ms./Mr.',
                                    controller: titleController,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FormTextField(
                                    label: 'Full Name',
                                    hint: 'e.g. Nethmi Perera',
                                    controller: nameController,
                                    isRequired: true,
                                    prefixIcon: Icons.badge_outlined,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Staff full name is required.';
                                      }
                                      if (val.trim().length < 3) {
                                        return 'Name must be at least 3 characters.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Work Email Address',
                              hint: 'educator@smartnest.lk',
                              controller: emailController,
                              isRequired: true,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.email_outlined,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Email is required.';
                                }
                                if (!val.contains('@') || !val.contains('.')) {
                                  return 'Valid email is required.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Contact Phone Number',
                              hint: '+94 77 123 4567',
                              controller: phoneController,
                              isRequired: true,
                              keyboardType: TextInputType.phone,
                              prefixIcon: Icons.phone_outlined,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Phone number is required.';
                                }
                                if (val.trim().length < 8) {
                                  return 'Enter a valid phone number.';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 20),

                            if (usesAccounts) ...[
                              TextFormField(
                                initialValue: authUid,
                                readOnly: staff?.authUid != null,
                                decoration: const InputDecoration(
                                  labelText: 'Existing staff account UID',
                                  helperText: 'Optional. Classroom assignments require a linked teacher account.',
                                  helperMaxLines: 2,
                                ),
                                onChanged: (value) => setModalState(() {
                                  authUid = value;
                                  if (value.trim().isNotEmpty) {
                                    requestProvisioning = false;
                                  }
                                }),
                              ),
                              if (staff?.provisioningPending == true)
                                const Text(
                                  'An account provisioning request is pending.',
                                ),
                              if (authUid.trim().isEmpty)
                                CheckboxListTile(
                                  title: const Text(
                                    'Request account provisioning',
                                  ),
                                  subtitle: const Text(
                                    'Queue this work email for review by the Auth team.',
                                  ),
                                  value: requestProvisioning,
                                  onChanged: (value) => setModalState(
                                    () => requestProvisioning = value ?? false,
                                  ),
                                  contentPadding: EdgeInsets.zero,
                                ),
                              const SizedBox(height: 16),
                            ],

                            // ==================== SECTION 2: EMPLOYMENT INFORMATION ====================
                            _buildFormSectionHeader(
                              '2. Employment Information',
                              Icons.work_outline_rounded,
                              AppColors.lavenderDark,
                            ),
                            const SizedBox(height: 10),

                            // Role Selection
                            Text(
                              'Position / Role *',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<StaffJobRole>(
                              isExpanded: true,
                              initialValue: selectedRole,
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
                              items: StaffJobRole.values.map((r) {
                                return DropdownMenuItem(
                                  value: r,
                                  child: Text(
                                    r.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() => selectedRole = val);
                                }
                              },
                            ),
                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: FormTextField(
                                    label: 'Years of Experience',
                                    hint: 'e.g. 5',
                                    controller: expController,
                                    keyboardType: TextInputType.number,
                                    prefixIcon: Icons.timeline_outlined,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Employment Status',
                                        style: AdminTextStyles.formLabel(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<
                                        StaffEmploymentStatus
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
                                        items: StaffEmploymentStatus.values.map(
                                          (s) {
                                            return DropdownMenuItem(
                                              value: s,
                                              child: Text(
                                                s.label,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            );
                                          },
                                        ).toList(),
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
                            const SizedBox(height: 14),

                            // Joining Date Picker
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Joining Date',
                                  style: AdminTextStyles.formLabel(
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: selectedJoiningDate,
                                      firstDate: DateTime(2015),
                                      lastDate: DateTime.now().add(
                                        const Duration(days: 365),
                                      ),
                                    );
                                    if (picked != null) {
                                      setModalState(
                                        () => selectedJoiningDate = picked,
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
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${selectedJoiningDate.year}-${selectedJoiningDate.month.toString().padLeft(2, '0')}-${selectedJoiningDate.day.toString().padLeft(2, '0')}',
                                          style: AdminTextStyles.formText(),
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

                            const SizedBox(height: 20),

                            // ==================== SECTION 3: CLASSROOM ASSIGNMENT ====================
                            _buildFormSectionHeader(
                              '3. Classroom Assignment',
                              Icons.meeting_room_outlined,
                              AppColors.mintGreenDark,
                            ),
                            const SizedBox(height: 10),

                            // Primary Classroom Dropdown
                            Text(
                              'Primary Classroom',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: selectedPrimaryClassId.isEmpty
                                  ? ''
                                  : selectedPrimaryClassId,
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
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text(
                                    'None (Floating / Specialist)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ...repo.classrooms.map((c) {
                                  return DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      '${c.emoji} ${c.name} (${c.roomNumber})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                setModalState(() {
                                  selectedPrimaryClassId = val ?? '';
                                  if (selectedPrimaryClassId.isNotEmpty &&
                                      !selectedClassIds.contains(
                                        selectedPrimaryClassId,
                                      )) {
                                    selectedClassIds.add(
                                      selectedPrimaryClassId,
                                    );
                                  }
                                });
                              },
                            ),
                            const SizedBox(height: 14),

                            Text(
                              'All Assigned Classrooms (Multi-Select)',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: repo.classrooms.map((cls) {
                                final isSelected = selectedClassIds.contains(
                                  cls.id,
                                );
                                final isPrimary =
                                    selectedPrimaryClassId == cls.id;
                                return FilterChip(
                                  label: Text(
                                    isPrimary
                                        ? '${cls.emoji} ${cls.name} (Primary)'
                                        : '${cls.emoji} ${cls.name}',
                                  ),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    setModalState(() {
                                      if (selected) {
                                        selectedClassIds.add(cls.id);
                                        if (selectedPrimaryClassId.isEmpty) {
                                          selectedPrimaryClassId = cls.id;
                                        }
                                      } else {
                                        selectedClassIds.remove(cls.id);
                                        if (selectedPrimaryClassId == cls.id) {
                                          selectedPrimaryClassId =
                                              selectedClassIds.isNotEmpty
                                              ? selectedClassIds.first
                                              : '';
                                        }
                                      }
                                    });
                                  },
                                  selectedColor: isPrimary
                                      ? AppColors.mintGreenDark
                                      : AppColors.skyBlueDark,
                                  labelStyle: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : context.palette.textPrimary,
                                    fontWeight: isPrimary
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                );
                              }).toList(),
                            ),

                            const SizedBox(height: 20),

                            // ==================== SECTION 4: QUALIFICATIONS & NOTES ====================
                            _buildFormSectionHeader(
                              '4. Qualifications & Notes',
                              Icons.description_outlined,
                              AppColors.yellowDark,
                            ),
                            const SizedBox(height: 10),

                            FormTextField(
                              label: 'Qualifications & Certifications',
                              hint: 'Diploma in Early Childhood, First Aid Certified, Pediatric CPR',
                              controller: qualificationsController,
                              prefixIcon: Icons.school_outlined,
                            ),
                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Educator Bio & Philosophy',
                              hint: 'Play-based learning advocate, sensory development expert...',
                              controller: bioController,
                              maxLines: 2,
                            ),
                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Administrative Notes',
                              hint: 'Internal scheduling preferences, shift hours, background check ref...',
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
                                            ? 'Save Staff Profile'
                                            : 'Complete Staff Registration'),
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

  // --- 7. MANAGE ASSIGNMENT QUICK MODAL ---
  void _openAssignmentModal(
    BuildContext context, {
    required AdminStaffModel staff,
  }) {
    if (!repo.canManageStaff) return;
    if (repo.usesStaffAccounts &&
        (staff.employmentStatus != StaffEmploymentStatus.active ||
            !staff.jobRole.isTeacherRole ||
            staff.authUid == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Classroom assignments require an active staff member with a linked teacher account.',
          ),
        ),
      );
      return;
    }
    var saving = false;
    List<String> assigned = List.from(staff.assignedClassroomIds);
    String primary = staff.primaryClassroomId;

    showAdminBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Classroom Allocation',
                                style: AdminTextStyles.welcomeHeading(
                                  fontSize: 19,
                                ),
                              ),
                              Text(
                                '${staff.title} ${staff.fullName} (${staff.jobRole.label})',
                                style: AdminTextStyles.caption(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                  ),
                   Divider(height: 1, color: context.palette.border),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          'Select the classrooms where this educator is assigned:',
                          style: AdminTextStyles.bodyMedium(fontSize: 13.5),
                        ),
                        const SizedBox(height: 12),
                        ...repo.classrooms.map((cls) {
                          final isAssigned = assigned.contains(cls.id);
                          final isLead = cls.leadTeacherId == staff.id;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isAssigned
                                  ? (context.palette.isDark
                                      ? context.palette.mintTint.withValues(alpha: 0.4)
                                      : context.palette.mintTint)
                                  : (context.palette.isDark
                                      ? context.palette.background
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isAssigned
                                    ? AppColors.mintGreenDark
                                    : context.palette.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  cls.emoji,
                                  style: const TextStyle(fontSize: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cls.name,
                                        style: AdminTextStyles.cardTitle(
                                          fontSize: 15,
                                          color: context.palette.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${cls.ageGroup} • ${cls.roomNumber} ${isLead ? '• Currently Lead Teacher' : ''}',
                                        style: AdminTextStyles.caption(
                                          fontSize: 11.5,
                                          color: context.palette.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Checkbox(
                                  value: isAssigned,
                                  activeColor: AppColors.mintGreenDark,
                                  checkColor: Colors.white,
                                  side: BorderSide(
                                    color: isAssigned
                                        ? AppColors.mintGreenDark
                                        : context.palette.border,
                                    width: 1.5,
                                  ),
                                  onChanged: (val) {
                                    setModalState(() {
                                      if (val == true) {
                                        assigned.add(cls.id);
                                        if (primary.isEmpty) primary = cls.id;
                                      } else {
                                        assigned.remove(cls.id);
                                        if (primary == cls.id) {
                                          primary = assigned.isNotEmpty
                                              ? assigned.first
                                              : '';
                                        }
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mintGreenDark,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed: saving
                            ? null
                            : () async {
                                setModalState(() => saving = true);
                                final error = await repo.changeStaffClassrooms(
                                  staff.id,
                                  assigned,
                                  primaryClassroomId: primary,
                                );
                                if (!modalCtx.mounted ||
                                    !context.mounted ||
                                    ModalRoute.of(modalCtx)?.isCurrent !=
                                        true) {
                                  return;
                                }
                                if (error != null) {
                                  setModalState(() => saving = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(error)),
                                  );
                                  return;
                                }
                                Navigator.pop(modalCtx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Updated classroom allocation for ${staff.fullName}.',
                                    ),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              },
                        child: Text(
                          'Save Classroom Assignments',
                          style: AdminTextStyles.button(
                            color: Colors.white,
                            fontSize: 15,
                          ),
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
          child: Text(
            title,
            style: AdminTextStyles.cardTitle(fontSize: 15),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // --- 8. DELETE / DEACTIVATE CONFIRMATION ---
  void _confirmDeleteStaff(BuildContext context, AdminStaffModel staff) async {
    final messenger = ScaffoldMessenger.of(context);
    final retainRecord = repo.usesStaffAccounts;
    final activeRooms = repo.classrooms
        .where((c) => c.leadTeacherId == staff.id)
        .toList();

    final result = await ConfirmationDialog.show(
      context,
      title: retainRecord ? 'Deactivate Staff Member?' : 'Remove Staff Member?',
      message: retainRecord
          ? 'Deactivate "${staff.fullName}" and clear their classroom assignments?'
          : 'Are you sure you want to remove "${staff.title} ${staff.fullName}" from the staff directory?',
      consequenceWarning: retainRecord
          ? 'The employment record and account link will be retained.'
          : activeRooms.isNotEmpty
          ? 'Warning: Assigned as Lead Teacher in "${activeRooms.first.name}". Staff member will be marked as Inactive instead of permanently deleting to maintain classroom continuity.'
          : 'This will remove the educator profile from all assigned rooms.',
      confirmLabel: retainRecord || activeRooms.isNotEmpty
          ? 'Deactivate Staff'
          : 'Delete Staff',
      confirmColor: activeRooms.isNotEmpty
          ? AppColors.yellowDark
          : AppColors.error,
    );

    if (result == true && mounted) {
      final err = await repo.deactivateStaff(staff.id);
      if (!mounted) return;
      if (err != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              retainRecord || activeRooms.isNotEmpty
                  ? 'Deactivated ${staff.fullName} safely.'
                  : 'Removed ${staff.fullName}.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}
