import 'package:flutter/material.dart';

import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import '../widgets/admin_app_bar.dart';
import '../widgets/admin_scope.dart';
import '../widgets/classroom_card.dart';
import '../widgets/confirmation_dialog.dart';
import '../widgets/dashboard_summary_card.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/form_text_field.dart';
import '../widgets/form_validation_message.dart';
import '../widgets/search_filter_bar.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class ClassroomManagementScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const ClassroomManagementScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<ClassroomManagementScreen> createState() =>
      _ClassroomManagementScreenState();
}

class _ClassroomManagementScreenState extends State<ClassroomManagementScreen> {
  late final repo = AdminScope.repositoryOf(context);
  final TextEditingController _searchController = TextEditingController();
  final _resultsAnchor = GlobalKey();
  String _selectedFilterId = 'all';
  String _selectedAgeGroup = 'All Ages';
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
      _selectedAgeGroup = 'All Ages';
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
    final classrooms = repo.getFilteredClassrooms(
      query: _searchController.text,
      ageGroup: _selectedAgeGroup,
      categoryFilter: _selectedFilterId,
      sortBy: _sortBy,
    );

    final filterOptions = [
      FilterOption(
        id: 'all',
        label: 'All Rooms',
        count: repo.totalClassroomsCount,
      ),
      FilterOption(
        id: 'active',
        label: 'Active',
        count: repo.activeClassroomsCount,
      ),
      FilterOption(
        id: 'inactive',
        label: 'Archived',
        count: repo.classrooms
            .where((c) => c.status != ClassroomStatus.active)
            .length,
      ),
      FilterOption(
        id: 'nearCapacity',
        label: 'Near Capacity',
        count: repo.classrooms.where((c) {
          final count = repo.getStudentCountInClassroom(c.id);
          final ratio = c.capacity > 0 ? count / c.capacity : 0.0;
          return ratio >= 0.85;
        }).length,
      ),
      FilterOption(
        id: 'availablePlaces',
        label: 'Available Places',
        count: repo.classrooms
            .where((c) => repo.getAvailableSpotsInClassroom(c.id) > 0)
            .length,
      ),
    ];

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? const AdminAppBar(
              title: 'Classroom Management',
              showBackButton: true,
            )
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

              // 2. CLASSROOM OVERVIEW DASHBOARD SUMMARY CARDS
              _buildOverviewSummaryCards(),

              const SizedBox(height: 16),

              // 3. SEARCH & FILTER BAR
              SearchFilterBar(
                searchHint: 'Search classroom name, room #, teacher...',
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

              // 4. AGE GROUP FILTER CHIPS
              _buildAgeGroupFilterChips(),

              const SizedBox(height: 12),

              // 5. RESULTS COUNT & ACTIVE FILTERS HEADER
              SizedBox(key: _resultsAnchor, height: 1),
              _buildResultsCountHeader(classrooms.length),

              const SizedBox(height: 10),

              // 6. CLASSROOM LIST OR EMPTY STATE
              if (classrooms.isEmpty)
                EmptyStateWidget(
                  title: 'No Classrooms Found',
                  description: _searchController.text.isNotEmpty
                      ? 'No classrooms matched "${_searchController.text}". Try clearing your search or filters.'
                      : 'No classrooms found in this selected category or age group.',
                  actionLabel: 'Create Classroom',
                  onAction: () => _openClassroomForm(context),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: classrooms.length,
                  itemBuilder: (ctx, i) {
                    final cls = classrooms[i];
                    final enrolled = repo.getStudentCountInClassroom(cls.id);
                    return ClassroomCard(
                      classroom: cls,
                      enrolledCount: enrolled,
                      onTap: () => _showClassroomRoster(context, cls),
                      onViewRoster: () => _showClassroomRoster(context, cls),
                      onEdit: () => _openClassroomForm(context, classroom: cls),
                      onManageTeacher: () =>
                          _openTeacherAssignmentModal(context, cls),
                      onToggleStatus: () async {
                        if (repo.usesClassroomArchive &&
                            cls.status == ClassroomStatus.active) {
                          _confirmDeleteClassroom(context, cls);
                          return;
                        }
                        final status = cls.status == ClassroomStatus.active
                            ? ClassroomStatus.archived
                            : ClassroomStatus.active;
                        final error = await repo.changeClassroomStatus(
                          cls.id,
                          status,
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              error ??
                                  (status == ClassroomStatus.archived
                                      ? 'Archived ${cls.name}.'
                                      : 'Activated ${cls.name}.'),
                            ),
                            backgroundColor: error == null
                                ? AppColors.success
                                : AppColors.error,
                          ),
                        );
                      },
                      archiveOnly: repo.usesClassroomArchive,
                      onDelete:
                          repo.usesClassroomArchive &&
                              cls.status == ClassroomStatus.archived
                          ? null
                          : () => _confirmDeleteClassroom(context, cls),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_classroom_fab'),
        heroTag: 'create_classroom_fab',
        backgroundColor: context.palette.isDark ? AppColors.skyBlueDark : AppColors.primarySkyBlue,
        foregroundColor: context.palette.isDark ? Colors.white : AppColors.primaryText,
        elevation: 3,
        onPressed: () => _openClassroomForm(context),
        icon: const Icon(Icons.add_home_work_rounded),
        label: Text(
          'Add Classroom',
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
            context.palette.mintTint.withValues(alpha: 0.8),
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
                          'Classroom Management'.tr(),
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
                            '${repo.totalClassroomsCount} Rooms',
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
                      "A happy place for every little learner! Organize learning environments, balance student-teacher ratios, and track room capacities.",
                      style: AdminTextStyles.bodyMedium(
                        fontSize: 13,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Friendly classroom-themed illustration badge
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primarySkyBlue, width: 2),
                  boxShadow:  [
                    BoxShadow(
                      color: context.palette.shadow,
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text('🏫', style: TextStyle(fontSize: 28)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                key: const Key('header_add_classroom_button'),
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
                onPressed: () => _openClassroomForm(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  'Add Classroom',
                  style: AdminTextStyles.button(
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: context.palette.card.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.pie_chart_outline_rounded,
                      size: 14,
                      color: AppColors.mintGreenDark,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Occupancy: ${repo.overallOccupancyPercentage.toStringAsFixed(0)}% (${repo.totalEnrolledInClassrooms}/${repo.totalCapacity})',
                        style: AdminTextStyles.caption(
                          fontWeight: FontWeight.w600,
                          color: context.palette.textPrimary,
                          fontSize: 11.5,
                        ),
                        overflow: TextOverflow.ellipsis,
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
          title: 'Total Classrooms',
          value: '${repo.totalClassroomsCount}',
          subtitle: '${repo.totalCapacity} Total Capacity',
          icon: Icons.meeting_room_outlined,
          iconColor: AppColors.skyBlueDark,
          accentBackground: context.palette.skyTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('active'),
          title: 'Active Classrooms',
          value: '${repo.activeClassroomsCount}',
          subtitle: '${repo.totalEnrolledInClassrooms} Students Enrolled',
          badgeText: 'Operating',
          badgeColor: AppColors.mintGreenDark,
          icon: Icons.check_circle_outline_rounded,
          iconColor: AppColors.mintGreenDark,
          accentBackground: context.palette.mintTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('availablePlaces'),
          title: 'Total Available Places',
          value: '${repo.totalAvailablePlaces}',
          subtitle: '${repo.totalCapacity} Total Seats',
          badgeText: repo.totalCapacity == 0
              ? 'No seats configured'
              : '${(100 - repo.overallOccupancyPercentage).clamp(0, 100).toStringAsFixed(0)}% Open',
          badgeColor: AppColors.peachDark,
          icon: Icons.event_seat_outlined,
          iconColor: AppColors.peachDark,
          accentBackground: context.palette.peachTint,
        ),
        DashboardSummaryCard(
          onTap: () => _openSummary('unassigned'),
          title: 'Unassigned Classrooms',
          value: '${repo.unassignedClassroomsCount}',
          subtitle: 'No Lead Educator Set',
          badgeText: repo.totalClassroomsCount == 0
              ? 'No classrooms'
              : repo.unassignedClassroomsCount > 0
              ? 'Needs Staff'
              : 'All Staffed',
          badgeColor: repo.unassignedClassroomsCount > 0
              ? AppColors.yellowDark
              : AppColors.mintGreenDark,
          icon: Icons.person_off_outlined,
          iconColor: AppColors.yellowDark,
          accentBackground: context.palette.yellowTint,
        ),
      ],
    );
  }

  // --- 3. SORT MENU ---
  Widget _buildSortMenu() {
    return PopupMenuButton<String>(
      icon:  Icon(
        Icons.sort_rounded,
        color: context.palette.textPrimary,
        size: 20,
      ),
      tooltip: 'Sort Classrooms',
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (val) => setState(() => _sortBy = val),
      itemBuilder: (ctx) => [
        _buildSortMenuItem('Name (A-Z)'),
        _buildSortMenuItem('Name (Z-A)'),
        _buildSortMenuItem('Capacity (High-Low)'),
        _buildSortMenuItem('Available Spots'),
      ],
    );
  }

  PopupMenuItem<String> _buildSortMenuItem(String value) {
    final isSelected = _sortBy == value;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            value,
            style: TextStyle(
              color: isSelected ? AppColors.skyBlueDark : context.palette.textPrimary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
          if (isSelected)
            const Icon(Icons.check, size: 16, color: AppColors.skyBlueDark),
        ],
      ),
    );
  }

  // --- 4. AGE GROUP FILTER CHIPS ---
  Widget _buildAgeGroupFilterChips() {
    final ageGroups = [
      'All Ages',
      '18 - 24 Months',
      '2 - 3 Years',
      '3 - 4 Years',
      '4 - 5 Years',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ageGroups.map((age) {
          final isSelected = _selectedAgeGroup == age;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: FilterChip(
              label: Text(
                age == 'All Ages' ? 'All Age Groups' : age,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.skyBlueDark
                      : context.palette.textSecondary,
                ),
              ),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: context.palette.skyTint,
              backgroundColor: context.palette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.skyBlueDark
                      : context.palette.border,
                  width: isSelected ? 1.5 : 1.0,
                ),
              ),
              onSelected: (_) {
                setState(() => _selectedAgeGroup = age);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  // --- 5. RESULTS COUNT & ACTIVE FILTER PILLS ---
  Widget _buildResultsCountHeader(int count) {
    final hasActiveFilters =
        _selectedFilterId != 'all' ||
        _selectedAgeGroup != 'All Ages' ||
        _searchController.text.isNotEmpty;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Showing $count classroom${count == 1 ? '' : 's'}',
            style: AdminTextStyles.caption(
              fontWeight: FontWeight.w600,
              color: context.palette.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (hasActiveFilters)
          InkWell(
            onTap: () {
              setState(() {
                _searchController.clear();
                _selectedFilterId = 'all';
                _selectedAgeGroup = 'All Ages';
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.filter_alt_off_outlined,
                    size: 14,
                    color: AppColors.skyBlueDark,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Reset Filters'.tr(),
                    style: AdminTextStyles.badge(
                      color: AppColors.skyBlueDark,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // --- 6. TEACHER ASSIGNMENT QUICK MODAL ---
  void _openTeacherAssignmentModal(
    BuildContext context,
    AdminClassroomModel classroom,
  ) {
    if (!repo.canManageStaff) return;
    var saving = false;
    String? selectedStaffId = classroom.leadTeacherId.isNotEmpty
        ? classroom.leadTeacherId
        : null;

    showAdminBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final activeTeachers = repo.staff
                .where(
                  (s) =>
                      s.employmentStatus == StaffEmploymentStatus.active &&
                      (!repo.usesStaffAccounts ||
                          s.jobRole.isTeacherRole && s.authUid != null),
                )
                .toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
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
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: context.palette.lavenderTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            classroom.emoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Assign Lead Teacher',
                                style: AdminTextStyles.welcomeHeading(
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                '${classroom.name} • ${classroom.roomNumber}',
                                style: AdminTextStyles.caption(fontSize: 12),
                              ),
                            ],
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
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.palette.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.palette.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 16,
                            color: AppColors.lavenderDark,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Current Lead: ${classroom.leadTeacherName.isNotEmpty ? classroom.leadTeacherName : "Unassigned"}',
                              style: AdminTextStyles.caption(
                                fontWeight: FontWeight.w600,
                                color: context.palette.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        // Unassign option
                        InkWell(
                          onTap: () =>
                              setModalState(() => selectedStaffId = null),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 8,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  selectedStaffId == null
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  color: selectedStaffId == null
                                      ? AppColors.skyBlueDark
                                      : context.palette.textSecondary,
                                ),
                                const SizedBox(width: 12),
                                 Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Unassigned (No Lead Teacher)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        'Room will be flagged as unassigned until staffed',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.palette.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                         Divider(height: 12, color: context.palette.border),
                        ...activeTeachers.map((stf) {
                          final isCurrentlyAssignedHere =
                              classroom.leadTeacherId == stf.id;
                          final hasOtherRooms =
                              stf.assignedClassroomNames.isNotEmpty;
                          final isSelected = selectedStaffId == stf.id;

                          return InkWell(
                            onTap: () =>
                                setModalState(() => selectedStaffId = stf.id),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? context.palette.skyTint.withValues(
                                        alpha: 0.5,
                                      )
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.skyBlueDark
                                      : Colors.transparent,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    color: isSelected
                                        ? AppColors.skyBlueDark
                                        : context.palette.textSecondary,
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: isCurrentlyAssignedHere
                                          ? context.palette.mintTint
                                          : context.palette.lavenderTint,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      stf.avatarEmoji,
                                      style: const TextStyle(fontSize: 20),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${stf.title} ${stf.fullName}',
                                          style: AdminTextStyles.cardTitle(
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '${stf.jobRole.label} • ${stf.staffDisplayId}${hasOtherRooms ? " • In: ${stf.assignedClassroomNames.join(', ')}" : " • No rooms assigned"}',
                                          style: AdminTextStyles.caption(
                                            fontSize: 11.5,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration:  BoxDecoration(
                      color: context.palette.card,
                      border: Border(
                        top: BorderSide(color: context.palette.border),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.palette.isDark
                              ? AppColors.skyBlueDark
                              : AppColors.primarySkyBlue,
                          foregroundColor: context.palette.isDark
                              ? Colors.white
                              : AppColors.primaryText,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: saving
                            ? null
                            : () async {
                                setModalState(() => saving = true);
                                final err = await repo.changeClassroomLead(
                                  classroom.id,
                                  selectedStaffId,
                                );
                                if (!ctx.mounted ||
                                    !context.mounted ||
                                    ModalRoute.of(ctx)?.isCurrent != true) {
                                  return;
                                }
                                if (err != null) {
                                  setModalState(() => saving = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(err),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                  return;
                                }
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Updated teacher assignment for ${classroom.name}.',
                                    ),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              },
                        child: Text(
                          'Save Assignment',
                          style: AdminTextStyles.button(
                            color: context.palette.isDark
                                ? Colors.white
                                : AppColors.primaryText,
                            fontSize: 14,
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

  // --- 7. CLASSROOM ROSTER & STUDENT MANAGEMENT MODAL ---
  void _showClassroomRoster(
    BuildContext context,
    AdminClassroomModel classroom,
  ) {
    showAdminBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setRosterState) {
            final currentClassroom =
                repo.getClassroomById(classroom.id) ?? classroom;
            final enrolledStudents = repo.students
                .where(
                  (s) =>
                      s.classroomId == currentClassroom.id &&
                      s.status != StudentEnrollmentStatus.inactive,
                )
                .toList();
            final availableSpots = repo.getAvailableSpotsInClassroom(
              currentClassroom.id,
            );
            final occupancyPercent = currentClassroom.capacity > 0
                ? ((enrolledStudents.length / currentClassroom.capacity) * 100)
                      .toInt()
                : 0;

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
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: context.palette.mintTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            currentClassroom.emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentClassroom.name,
                                style: AdminTextStyles.welcomeHeading(
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                '${currentClassroom.roomNumber} • Lead: ${currentClassroom.leadTeacherName}',
                                style: AdminTextStyles.caption(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  // Capacity summary banner
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: availableSpots > 0
                          ? context.palette.mintTint
                          : (context.palette.isDark
                              ? AppColors.error.withValues(alpha: 0.15)
                              : const Color(0xFFFFECEC)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: availableSpots > 0
                            ? AppColors.mintGreenDark.withValues(alpha: 0.3)
                            : AppColors.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                availableSpots > 0
                                    ? Icons.people_alt_outlined
                                    : Icons.warning_amber_rounded,
                                size: 18,
                                color: availableSpots > 0
                                    ? AppColors.mintGreenDark
                                    : AppColors.error,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '${enrolledStudents.length} / ${currentClassroom.capacity} Enrolled ($occupancyPercent%)',
                                  style: AdminTextStyles.bodyMedium(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          availableSpots > 0
                              ? '$availableSpots place(s) left'
                              : 'Room is Full',
                          style: AdminTextStyles.dataLabel(
                            color: availableSpots > 0
                                ? AppColors.mintGreenDark
                                : AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Quick Actions Bar: Add Student to Room
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.skyBlueDark,
                              side: const BorderSide(
                                color: AppColors.skyBlueDark,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            icon: const Icon(
                              Icons.person_add_outlined,
                              size: 18,
                            ),
                            label: const Text('Enroll Existing Student Here'),
                            onPressed: availableSpots <= 0
                                ? () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Cannot enroll: Classroom is at full capacity.',
                                        ),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                  }
                                : () => _showAddStudentToRoomDialog(
                                    context,
                                    currentClassroom,
                                    () {
                                      setRosterState(() {});
                                    },
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                   Divider(height: 1, color: context.palette.border),
                  Expanded(
                    child: enrolledStudents.isEmpty
                        ? EmptyStateWidget(
                            title: 'No Students Assigned',
                            description:
                                'No students are currently enrolled in "${currentClassroom.name}". Use the button above to assign students.',
                            actionLabel: 'Assign Student',
                            onAction: () => _showAddStudentToRoomDialog(
                              context,
                              currentClassroom,
                              () {
                                setRosterState(() {});
                              },
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: enrolledStudents.length,
                            separatorBuilder: (_, _) =>  Divider(
                              height: 12,
                              color: context.palette.border,
                            ),
                            itemBuilder: (c, idx) {
                              final s = enrolledStudents[idx];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration:  BoxDecoration(
                                    color: context.palette.peachTint,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    s.avatarEmoji,
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                ),
                                title: Text(
                                  s.fullName,
                                  style: AdminTextStyles.cardTitle(
                                    fontSize: 15,
                                  ),
                                ),
                                subtitle: Text(
                                  '${s.studentDisplayId} • ${s.age} yrs • Parent: ${s.parentName}',
                                  style: AdminTextStyles.caption(fontSize: 12),
                                ),
                                trailing: PopupMenuButton<String>(
                                  icon:  Icon(
                                    Icons.more_vert,
                                    size: 20,
                                    color: context.palette.textSecondary,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  onSelected: (action) {
                                    if (action == 'transfer') {
                                      _showTransferStudentDialog(
                                        context,
                                        s,
                                        currentClassroom,
                                        () {
                                          setRosterState(() {});
                                        },
                                      );
                                    } else if (action == 'unassign') {
                                      _confirmUnassignStudent(context, s, () {
                                        setRosterState(() {});
                                      });
                                    }
                                  },
                                  itemBuilder: (popCtx) => [
                                    const PopupMenuItem(
                                      value: 'transfer',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.swap_horiz_rounded,
                                            size: 18,
                                            color: AppColors.skyBlueDark,
                                          ),
                                          SizedBox(width: 8),
                                          Text('Transfer to Another Room'),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuItem(
                                      value: 'unassign',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.person_remove_outlined,
                                            size: 18,
                                            color: AppColors.error,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Remove from Classroom',
                                            style: TextStyle(
                                              color: AppColors.error,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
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

  // Dialog to transfer student to another room
  void _showTransferStudentDialog(
    BuildContext context,
    AdminStudentModel student,
    AdminClassroomModel currentRoom,
    VoidCallback onTransferred,
  ) {
    final otherClassrooms = repo.classrooms
        .where(
          (c) => c.id != currentRoom.id && c.status == ClassroomStatus.active,
        )
        .toList();

    if (otherClassrooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No other active classrooms available to transfer student to.',
          ),
          backgroundColor: AppColors.yellowDark,
        ),
      );
      return;
    }

    String selectedTargetId = otherClassrooms.first.id;

    showAdminDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final targetRoom = repo.getClassroomById(selectedTargetId);
          final availableInTarget = repo.getAvailableSpotsInClassroom(
            selectedTargetId,
          );

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Row(
              children: [
                Icon(Icons.swap_horiz_rounded, color: AppColors.skyBlueDark),
                SizedBox(width: 8),
                Text('Transfer Student'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transfer "${student.fullName}" from "${currentRoom.name}" to another room:',
                  style: AdminTextStyles.body(color: context.palette.textSecondary),
                ),
                const SizedBox(height: 14),
                Text(
                  'Select Target Classroom *',
                  style: AdminTextStyles.formLabel(fontSize: 13),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedTargetId,
                  style: AdminTextStyles.formText(),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: otherClassrooms.map((c) {
                    final spots = repo.getAvailableSpotsInClassroom(c.id);
                    return DropdownMenuItem(
                      value: c.id,
                      child: Text(
                        '${c.emoji} ${c.name} (${spots > 0 ? "$spots spots open" : "FULL"})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedTargetId = val);
                    }
                  },
                ),
                const SizedBox(height: 8),
                if (targetRoom != null)
                  Text(
                    'Target Room Capacity: ${repo.getStudentCountInClassroom(targetRoom.id)} / ${targetRoom.capacity} enrolled ($availableInTarget spots left)',
                    style: AdminTextStyles.caption(
                      color: availableInTarget > 0
                          ? AppColors.mintGreenDark
                          : AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text('Cancel'.tr()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.palette.isDark
                      ? AppColors.skyBlueDark
                      : AppColors.primarySkyBlue,
                  foregroundColor: context.palette.isDark
                      ? Colors.white
                      : AppColors.primaryText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                onPressed: availableInTarget <= 0
                    ? null
                    : () async {
                        final err = await repo.changeStudentClassroom(
                          student.id,
                          selectedTargetId,
                        );
                        if (!context.mounted || !dialogCtx.mounted) return;
                        Navigator.pop(dialogCtx);
                        if (err != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(err),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        } else {
                          onTransferred();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Successfully transferred ${student.fullName}.',
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      },
                child: const Text('Transfer'),
              ),
            ],
          );
        },
      ),
    );
  }

  // Dialog to assign student into this classroom
  void _showAddStudentToRoomDialog(
    BuildContext context,
    AdminClassroomModel targetRoom,
    VoidCallback onAdded,
  ) {
    final candidateStudents = repo.students
        .where(
          (s) =>
              s.classroomId != targetRoom.id &&
              s.status != StudentEnrollmentStatus.inactive,
        )
        .toList();

    if (candidateStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No other active students available to assign.'),
          backgroundColor: AppColors.yellowDark,
        ),
      );
      return;
    }

    String selectedStudentId = candidateStudents.first.id;

    showAdminDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.skyBlueDark,
                ),
                SizedBox(width: 8),
                Text('Enroll Student'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select a child to assign into "${targetRoom.name}" (${repo.getAvailableSpotsInClassroom(targetRoom.id)} spots remaining):',
                  style: AdminTextStyles.body(color: context.palette.textSecondary),
                ),
                const SizedBox(height: 14),
                Text(
                  'Select Student *',
                  style: AdminTextStyles.formLabel(fontSize: 13),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedStudentId,
                  style: AdminTextStyles.formText(),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: candidateStudents.map((s) {
                    final currRoom = s.classroomName.isNotEmpty
                        ? s.classroomName
                        : 'Unassigned';
                    return DropdownMenuItem(
                      value: s.id,
                      child: Text(
                        '${s.avatarEmoji} ${s.fullName} (${s.studentDisplayId} • Current: $currRoom)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedStudentId = val);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text('Cancel'.tr()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.palette.isDark
                      ? AppColors.skyBlueDark
                      : AppColors.primarySkyBlue,
                  foregroundColor: context.palette.isDark
                      ? Colors.white
                      : AppColors.primaryText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                onPressed: () async {
                  final err = await repo.changeStudentClassroom(
                    selectedStudentId,
                    targetRoom.id,
                  );
                  if (!context.mounted || !dialogCtx.mounted) return;
                  Navigator.pop(dialogCtx);
                  if (err != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(err),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  } else {
                    onAdded();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Successfully assigned student to ${targetRoom.name}.',
                        ),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
                child: const Text('Assign to Room'),
              ),
            ],
          );
        },
      ),
    );
  }

  // Confirm unassigning student from room
  void _confirmUnassignStudent(
    BuildContext context,
    AdminStudentModel student,
    VoidCallback onUnassigned,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ConfirmationDialog.show(
      context,
      title: 'Remove from Classroom?',
      message:
          'Are you sure you want to remove "${student.fullName}" from this room? The child\'s enrollment status will remain active, but classroom will be unassigned.',
      confirmLabel: 'Remove from Room',
      confirmColor: AppColors.error,
    );

    if (result == true && mounted) {
      final err = await repo.changeStudentClassroom(student.id, '');
      if (!mounted) return;
      if (err != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      } else {
        onUnassigned();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Unassigned ${student.fullName} from room.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  // --- 8. ADD / EDIT CLASSROOM FORM MODAL ---
  void _openClassroomForm(
    BuildContext context, {
    AdminClassroomModel? classroom,
  }) {
    if (!repo.canManageClassrooms) return;
    final isEditing = classroom != null;
    final live = repo.usesClassroomArchive;
    final nurseryId = repo.nursery.id;
    var saving = false;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(text: classroom?.name ?? '');
    final roomNumberController = TextEditingController(
      text: classroom?.roomNumber ?? '',
    );
    final capacityController = TextEditingController(
      text: (classroom?.capacity ?? 20).toString(),
    );
    final assistantController = TextEditingController(
      text: classroom?.assistantTeacherName ?? '',
    );
    final scheduleController = TextEditingController(
      text: classroom?.schedule ?? 'Mon - Fri, 8:00 AM - 1:00 PM',
    );
    final descController = TextEditingController(
      text: classroom?.description ?? '',
    );

    String selectedEmoji = classroom?.emoji ?? '🌱';
    String selectedAgeGroup = classroom?.ageGroup ?? '3 - 4 Years';
    String selectedLeadTeacherId = classroom?.leadTeacherId ?? '';
    String selectedAssistantTeacherId = classroom?.assistantTeacherId ?? '';
    ClassroomStatus selectedStatus =
        classroom?.status ?? ClassroomStatus.active;
    String? formError;

    final emojiList = [
      '🌱',
      '🌿',
      '☀️',
      '🌈',
      '🎨',
      '🧸',
      '🌟',
      '🚀',
      '🌺',
      '🦋',
      '🎈',
      '📚',
    ];

    showAdminBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final teachers = repo.staff
                .where(
                  (staff) =>
                      !live ||
                      (staff.authUid != null &&
                          staff.jobRole.isTeacherRole &&
                          staff.employmentStatus ==
                              StaffEmploymentStatus.active),
                )
                .toList();

            Widget teacherField(
              String label,
              String selected,
              ValueChanged<String> select,
            ) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AdminTextStyles.formLabel(fontSize: 13.5)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: selected,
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
                        child: Text('Unassigned (Select later)'),
                      ),
                      if (selected.isNotEmpty &&
                          !teachers.any((staff) => staff.id == selected))
                        DropdownMenuItem(
                          value: selected,
                          child: const Text('Current assignment'),
                        ),
                      for (final staff in teachers)
                        DropdownMenuItem(
                          value: staff.id,
                          child: Text(
                            '${staff.title} ${staff.fullName} (${staff.jobRole.label})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: live && selectedStatus != ClassroomStatus.active
                        ? null
                        : (value) {
                            if (value != null) {
                              setModalState(() => select(value));
                            }
                          },
                  ),
                ],
              );
            }

            Future<void> submit() async {
              if (saving || !formKey.currentState!.validate()) return;
              if (repo.nursery.id != nurseryId || !repo.canManageClassrooms) {
                setModalState(
                  () => formError =
                      'The admin session changed. Reopen this form.',
                );
                return;
              }
              final lead = repo.getStaffById(selectedLeadTeacherId);
              final draft = AdminClassroomModel(
                id:
                    classroom?.id ??
                    (live
                        ? ''
                        : 'class_${DateTime.now().millisecondsSinceEpoch}'),
                name: nameController.text.trim(),
                roomNumber: roomNumberController.text.trim(),
                capacity: int.parse(capacityController.text.trim()),
                ageGroup: selectedAgeGroup,
                emoji: selectedEmoji,
                assignedTeacherIds: classroom?.assignedTeacherIds ?? const [],
                leadTeacherId: selectedLeadTeacherId,
                leadTeacherName: lead != null
                    ? '${lead.title} ${lead.fullName}'
                    : selectedLeadTeacherId.isEmpty
                    ? 'Unassigned'
                    : classroom?.leadTeacherName ?? '',
                assistantTeacherId: selectedAssistantTeacherId,
                assistantTeacherName: assistantController.text.trim(),
                schedule: scheduleController.text.trim(),
                description: descController.text.trim(),
                status: selectedStatus,
              );
              setModalState(() {
                saving = true;
                formError = null;
              });
              final error = await repo.saveClassroom(
                draft,
                creating: !isEditing,
                updateLead: classroom?.leadTeacherId != selectedLeadTeacherId,
                updateAssistant:
                    classroom?.assistantTeacherId != selectedAssistantTeacherId,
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
                        ? 'Updated ${draft.name}.'
                        : 'Created ${draft.name} successfully.',
                  ),
                  backgroundColor: AppColors.success,
                ),
              );
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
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
                        Text(
                          isEditing ? 'Edit Classroom' : 'Create Classroom',
                          style: AdminTextStyles.welcomeHeading(fontSize: 19),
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

                            // Emoji Picker
                            Text(
                              'Classroom Icon',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: emojiList.map((e) {
                                  final isSelected = e == selectedEmoji;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8.0),
                                    child: InkWell(
                                      onTap: () => setModalState(
                                        () => selectedEmoji = e,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? context.palette.mintTint
                                              : (context.palette.isDark
                                                  ? context.palette.background
                                                  : const Color(0xFFF7F8FA)),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? AppColors.mintGreenDark
                                                : context.palette.border,
                                            width: isSelected ? 2 : 1,
                                          ),
                                        ),
                                        child: Text(
                                          e,
                                          style: const TextStyle(fontSize: 24),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Classroom Name',
                              hint: 'e.g. Little Explorers',
                              controller: nameController,
                              isRequired: true,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Classroom name is required.';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: FormTextField(
                                    label: 'Room Number',
                                    hint: 'e.g. Room 102',
                                    controller: roomNumberController,
                                    isRequired: true,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Room number is required.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FormTextField(
                                    label: 'Total Capacity',
                                    hint: 'e.g. 25',
                                    controller: capacityController,
                                    isRequired: true,
                                    keyboardType: TextInputType.number,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Capacity required.';
                                      }
                                      final num = int.tryParse(val.trim());
                                      if (num == null || num <= 0) {
                                        return 'Must be > 0.';
                                      }
                                      if (isEditing && !live) {
                                        final enrolled = repo
                                            .getStudentCountInClassroom(
                                              classroom.id,
                                            );
                                        if (num < enrolled) {
                                          return 'Min $enrolled (currently enrolled).';
                                        }
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            Text(
                              'Age Group *'.tr(),
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: selectedAgeGroup.isEmpty
                                  ? null
                                  : selectedAgeGroup,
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
                                if (selectedAgeGroup.isNotEmpty &&
                                    !const [
                                      '18 - 24 Months',
                                      '2 - 3 Years',
                                      '3 - 4 Years',
                                      '4 - 5 Years',
                                    ].contains(selectedAgeGroup))
                                  DropdownMenuItem(
                                    value: selectedAgeGroup,
                                    child: Text(selectedAgeGroup),
                                  ),
                                const DropdownMenuItem(
                                  value: '18 - 24 Months',
                                  child: Text(
                                    '18 - 24 Months',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const DropdownMenuItem(
                                  value: '2 - 3 Years',
                                  child: Text(
                                    '2 - 3 Years (Toddlers)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const DropdownMenuItem(
                                  value: '3 - 4 Years',
                                  child: Text(
                                    '3 - 4 Years (Preschool 1)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const DropdownMenuItem(
                                  value: '4 - 5 Years',
                                  child: Text(
                                    '4 - 5 Years (Kindergarten / Ready)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() => selectedAgeGroup = val);
                                }
                              },
                            ),

                            const SizedBox(height: 14),

                            teacherField(
                              'Lead Teacher',
                              selectedLeadTeacherId,
                              (id) => selectedLeadTeacherId = id,
                            ),
                            const SizedBox(height: 14),
                            if (live)
                              teacherField(
                                'Assistant Teacher',
                                selectedAssistantTeacherId,
                                (id) => selectedAssistantTeacherId = id,
                              )
                            else
                              FormTextField(
                                label: 'Assistant Teacher Name',
                                hint: 'e.g. Ms. Kavindi Silva',
                                controller: assistantController,
                              ),
                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Daily Schedule',
                              hint: 'Mon - Fri, 8:00 AM - 1:00 PM',
                              controller: scheduleController,
                              prefixIcon: Icons.schedule_rounded,
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Pedagogical Description',
                              hint: 'Active learning, sensory play, phonics foundations...',
                              controller: descController,
                              maxLines: 2,
                            ),

                            const SizedBox(height: 14),

                            Text(
                              'Classroom Status *',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<ClassroomStatus>(
                              isExpanded: true,
                              initialValue: selectedStatus,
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
                              items: const [
                                DropdownMenuItem(
                                  value: ClassroomStatus.active,
                                  child: Text(
                                    'Active (Open for enrollment & attendance)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: ClassroomStatus.archived,
                                  child: Text(
                                    'Archived (Closed / Not in session)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: ClassroomStatus.maintenance,
                                  child: Text(
                                    'Maintenance (Under renovation / Temporary)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() => selectedStatus = val);
                                }
                              },
                            ),

                            const SizedBox(height: 24),

                            SizedBox(
                              width: double.infinity,
                              height: 50,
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
                                            : 'Create Classroom'),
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

  // --- 9. DELETE CONFIRMATION ---
  void _confirmDeleteClassroom(
    BuildContext context,
    AdminClassroomModel classroom,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final live = repo.usesClassroomArchive;
    final enrolled = repo.getStudentCountInClassroom(classroom.id);

    if (enrolled > 0) {
      await showAdminDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              const Icon(Icons.block, color: AppColors.error),
              const SizedBox(width: 8),
              Text(
                live ? 'Cannot Archive Classroom' : 'Cannot Delete Classroom',
              ),
            ],
          ),
          content: Text(
            live
                ? 'Transfer the $enrolled active student(s) before archiving "${classroom.name}".'
                : 'Cannot delete "${classroom.name}" because it currently has $enrolled student(s) enrolled. Please reassign or transfer the students before deleting this classroom.',
            style: AdminTextStyles.body(color: context.palette.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showClassroomRoster(context, classroom);
              },
              child: Text('View Enrolled Students'.tr()),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.palette.skyTint,
                foregroundColor: AppColors.skyBlueDark,
                elevation: 0,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Understood'),
            ),
          ],
        ),
      );
      return;
    }

    final result = await ConfirmationDialog.show(
      context,
      title: live ? 'Archive Classroom?' : 'Delete Classroom?',
      message: live
          ? 'Archive "${classroom.name}"? Its record and history will be retained.'
          : 'Are you sure you want to permanently delete "${classroom.name}" (${classroom.roomNumber})?',
      confirmLabel: live ? 'Archive Room' : 'Delete Room',
      confirmColor: AppColors.error,
    );

    if (result == true && mounted) {
      final err = await repo.archiveClassroom(classroom.id);
      if (!mounted) return;
      if (err != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              live
                  ? 'Archived ${classroom.name}.'
                  : 'Deleted ${classroom.name}.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}
