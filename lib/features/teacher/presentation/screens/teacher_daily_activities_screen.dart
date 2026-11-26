import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/classroom_activity_model.dart';
import 'teacher_add_daily_activity_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Type alias for explicit ClassroomActivityManagementScreen references.
typedef ClassroomActivityManagementScreen = TeacherDailyActivitiesScreen;

/// Complete Classroom Activity Management Screen.
/// Allows nursery teachers to organize, schedule, manage, and track classroom learning activities.
/// Supports status tracking (Upcoming, Ongoing, Completed, Cancelled), interactive preparation
/// checklists, lesson plan linking, and one-tap transition to "Record Daily Activity".
class TeacherDailyActivitiesScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final bool showAppBar;

  const TeacherDailyActivitiesScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.showAppBar = true,
  });

  @override
  State<TeacherDailyActivitiesScreen> createState() =>
      _TeacherDailyActivitiesScreenState();
}

class _TeacherDailyActivitiesScreenState
    extends State<TeacherDailyActivitiesScreen> with SingleTickerProviderStateMixin {
  final MockTeacherRepository repo = MockTeacherRepository.instance;

  // Search & Filter State
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedTab = 'All'; // All, Upcoming, Ongoing, Completed, Cancelled
  String _selectedCategoryFilter = 'All';
  bool _isSearchExpanded = false;

  // Categories for Filtering & Creation
  static List<Map<String, dynamic>> get _categories => [
    {
      'name': 'Creative Arts',
      'emoji': '🎨',
      'icon': Icons.palette_rounded,
      'color': AppColors.peachDark,
      'bg': SmartNestPalette.active.peachTint,
    },
    {
      'name': 'Learning',
      'emoji': '🧠',
      'icon': Icons.lightbulb_rounded,
      'color': AppColors.lavenderDark,
      'bg': SmartNestPalette.active.lavenderTint,
    },
    {
      'name': 'Language',
      'emoji': '🔤',
      'icon': Icons.menu_book_rounded,
      'color': AppColors.skyBlueDark,
      'bg': SmartNestPalette.active.skyTint,
    },
    {
      'name': 'Outdoor Play',
      'emoji': '🌳',
      'icon': Icons.nature_people_rounded,
      'color': AppColors.mintGreenDark,
      'bg': SmartNestPalette.active.mintTint,
    },
    {
      'name': 'Music',
      'emoji': '🎵',
      'icon': Icons.music_note_rounded,
      'color': AppColors.skyBlueDark,
      'bg': SmartNestPalette.active.skyTint,
    },
    {
      'name': 'Storytelling',
      'emoji': '📚',
      'icon': Icons.auto_stories_rounded,
      'color': AppColors.yellowDark,
      'bg': SmartNestPalette.active.yellowTint,
    },
    {
      'name': 'Physical Development',
      'emoji': '🏃',
      'icon': Icons.sports_gymnastics_rounded,
      'color': AppColors.peachDark,
      'bg': SmartNestPalette.active.peachTint,
    },
    {
      'name': 'Sensory Play',
      'emoji': '✨',
      'icon': Icons.flare_rounded,
      'color': AppColors.mintGreenDark,
      'bg': SmartNestPalette.active.mintTint,
    },
  ];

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

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  List<PlannedClassroomActivity> _getFilteredActivities() {
    var list = repo.plannedActivities.where((a) {
      return a.classroomId == repo.selectedClassId;
    }).toList();

    // Tab Filter
    if (_selectedTab == 'Upcoming') {
      list = list.where((a) => a.status == PlannedActivityStatus.upcoming).toList();
    } else if (_selectedTab == 'Ongoing') {
      list = list.where((a) => a.status == PlannedActivityStatus.ongoing).toList();
    } else if (_selectedTab == 'Completed') {
      list = list.where((a) => a.status == PlannedActivityStatus.completed).toList();
    } else if (_selectedTab == 'Cancelled') {
      list = list.where((a) => a.status == PlannedActivityStatus.cancelled).toList();
    }

    // Category Filter
    if (_selectedCategoryFilter != 'All') {
      list = list
          .where((a) =>
              a.category.toLowerCase() == _selectedCategoryFilter.toLowerCase())
          .toList();
    }

    // Search Query
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list.where((a) {
        return a.title.toLowerCase().contains(q) ||
            a.description.toLowerCase().contains(q) ||
            a.category.toLowerCase().contains(q) ||
            a.materialsRequired.toLowerCase().contains(q) ||
            a.assignedTeacher.toLowerCase().contains(q) ||
            (a.linkedLessonTitle?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    return list;
  }

  // Navigation to Add Daily Activity Screen with prefilled data
  void _navigateToRecordDailyActivity(PlannedClassroomActivity activity) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherAddDailyActivityScreen(
          prefilledFromPlannedActivity: activity,
          showAppBarBackButton: true,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredActivities = _getFilteredActivities();

    return Scaffold(
      backgroundColor: SmartNestPalette.active.background,
      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: SmartNestPalette.active.card,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: widget.showAppBarBackButton,
              centerTitle: true,
              title: Column(
                children: [
                  Text(
                    'Classroom Activities'.tr(),
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: SmartNestPalette.active.textPrimary,
                    ),
                  ),
                  Text(
                    'Classroom Activities & Schedule',
                    style: TeacherTextStyles.caption(
                      fontSize: 11,
                      color: SmartNestPalette.active.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    _isSearchExpanded ? Icons.close_rounded : Icons.search_rounded,
                    color: AppColors.skyBlueDark,
                  ),
                  tooltip: 'Search Activities',
                  onPressed: () {
                    setState(() {
                      _isSearchExpanded = !_isSearchExpanded;
                      if (!_isSearchExpanded) {
                        _searchController.clear();
                        _searchQuery = '';
                      }
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded,
                      color: AppColors.peachDark, size: 26),
                  tooltip: 'New Activity',
                  onPressed: () => _openCreateEditActivitySheet(),
                ),
                const SizedBox(width: 4),
              ],
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.peachDark,
          onRefresh: () async {
            setState(() {});
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Screen Header Card with Classroom, Subtitle, Date & Illustrations
                      _buildHeaderCard(),

                      const SizedBox(height: 16),

                      // 2. Activity Overview Summary Cards
                      _buildOverviewCards(),

                      const SizedBox(height: 16),

                      // Optional Search Bar
                      if (_isSearchExpanded) ...[
                        _buildSearchBar(),
                        const SizedBox(height: 14),
                      ],

                      // 3. Status Tabs (All, Upcoming, Ongoing, Completed, Cancelled)
                      _buildStatusTabs(),

                      const SizedBox(height: 12),

                      // Category Filters Scroll
                      _buildCategoryFilters(),

                      const SizedBox(height: 14),

                      // Section Header with count
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$_selectedTab Activities (${filteredActivities.length})',
                            style: TeacherTextStyles.cardTitle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: SmartNestPalette.active.textPrimary,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _openCreateEditActivitySheet(),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: Text('Add Activity'.tr()),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.peachDark,
                              textStyle: TeacherTextStyles.button(fontSize: 12.5),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),

              // 4. Activity List Cards or Illustrated Empty State
              if (filteredActivities.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final activity = filteredActivities[index];
                        return _buildActivityCard(activity);
                      },
                      childCount: filteredActivities.length,
                    ),
                  ),
                ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 80),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'teacher_create_activity_fab',
        onPressed: () => _openCreateEditActivitySheet(),
        backgroundColor: AppColors.peachDark,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.add_task_rounded),
        label: Text(
          'Create Activity',
          style: TeacherTextStyles.button(fontSize: 13.5, color: Colors.white),
        ),
      ),
    );
  }

  // ==========================================
  // 1. SCREEN HEADER CARD
  // ==========================================
  Widget _buildHeaderCard() {
    final now = DateTime.now();
    final formattedDate = DateFormat('EEEE, MMMM d, yyyy').format(now);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF4EC), Color(0xFFFFFDF9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accentPeach.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: AppColors.peachDark.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Friendly Classroom Activity Illustration
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.card,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.peachDark.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text('🎨', style: TextStyle(fontSize: 28)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Classroom Activities'.tr(),
                      style: TeacherTextStyles.screenTitle(
                        fontSize: 19,
                        color: SmartNestPalette.active.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Making learning fun every day!',
                      style: TeacherTextStyles.caption(
                        fontSize: 13,
                        color: AppColors.peachDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              // Activity icons decorative row
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SmartNestPalette.active.peachTint),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('✂️', style: TextStyle(fontSize: 14)),
                    SizedBox(width: 4),
                    Text('📚', style: TextStyle(fontSize: 14)),
                    SizedBox(width: 4),
                    Text('🎵', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFFFE8D6)),
          const SizedBox(height: 12),

          // Classroom Selector & Date Row
          Row(
            children: [
              // Classroom Selector Chip
              GestureDetector(
                onTap: _showClassroomSelectorModal,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.peachDark.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(repo.currentClassroom.emoji,
                          style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(
                        repo.currentClassroom.name,
                        style: TeacherTextStyles.cardTitle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: SmartNestPalette.active.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                       Icon(Icons.arrow_drop_down_rounded,
                          size: 18, color: SmartNestPalette.active.textSecondary),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              // Current Date display
              Row(
                children: [
                   Icon(Icons.calendar_today_rounded,
                      size: 13.5, color: SmartNestPalette.active.textSecondary),
                  const SizedBox(width: 5),
                  Text(
                    formattedDate,
                    style: TeacherTextStyles.caption(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SmartNestPalette.active.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showClassroomSelectorModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Classroom'.tr(),
                  style: TeacherTextStyles.cardTitle(fontSize: 17),
                ),
                const SizedBox(height: 12),
                ...repo.classrooms.map((c) {
                  final isSelected = c.id == repo.selectedClassId;
                  return ListTile(
                    leading: Text(c.emoji, style: const TextStyle(fontSize: 24)),
                    title: Text(c.name,
                        style: TeacherTextStyles.cardTitle(fontSize: 15)),
                    subtitle: Text('${c.ageGroup} • ${c.roomNumber}',
                        style: TeacherTextStyles.caption(fontSize: 12)),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle_rounded,
                            color: AppColors.peachDark)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    selected: isSelected,
                    selectedTileColor: SmartNestPalette.active.peachTint.withValues(alpha: 0.5),
                    onTap: () {
                      repo.selectClassroom(c.id);
                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // 2. ACTIVITY OVERVIEW SUMMARY CARDS
  // ==========================================
  Widget _buildOverviewCards() {
    final total = repo.totalPlannedActivitiesCount;
    final upcoming = repo.upcomingActivitiesCount;
    final ongoing = repo.ongoingActivitiesCount;
    final completed = repo.completedActivitiesCount;

    return Row(
      children: [
        Expanded(
          child: _buildSummaryMetricCard(
            label: 'Total',
            value: total.toString(),
            icon: Icons.dashboard_rounded,
            color: SmartNestPalette.active.textPrimary,
            bgColor: Colors.white,
            borderColor: SmartNestPalette.active.border,
            onTap: () => setState(() => _selectedTab = 'All'),
            isSelected: _selectedTab == 'All',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryMetricCard(
            label: 'Upcoming',
            value: upcoming.toString(),
            icon: Icons.event_available_rounded,
            color: AppColors.skyBlueDark,
            bgColor: SmartNestPalette.active.skyTint.withValues(alpha: 0.5),
            borderColor: AppColors.skyBlueDark.withValues(alpha: 0.3),
            onTap: () => setState(() => _selectedTab = 'Upcoming'),
            isSelected: _selectedTab == 'Upcoming',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryMetricCard(
            label: 'Ongoing',
            value: ongoing.toString(),
            icon: Icons.play_circle_fill_rounded,
            color: AppColors.peachDark,
            bgColor: SmartNestPalette.active.peachTint.withValues(alpha: 0.5),
            borderColor: AppColors.peachDark.withValues(alpha: 0.3),
            onTap: () => setState(() => _selectedTab = 'Ongoing'),
            isSelected: _selectedTab == 'Ongoing',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryMetricCard(
            label: 'Completed',
            value: completed.toString(),
            icon: Icons.check_circle_rounded,
            color: AppColors.mintGreenDark,
            bgColor: SmartNestPalette.active.mintTint.withValues(alpha: 0.5),
            borderColor: AppColors.mintGreenDark.withValues(alpha: 0.3),
            onTap: () => setState(() => _selectedTab = 'Completed'),
            isSelected: _selectedTab == 'Completed',
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryMetricCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required Color borderColor,
    required VoidCallback onTap,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : borderColor,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: TeacherTextStyles.screenTitle(
                fontSize: 18,
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TeacherTextStyles.caption(
                fontSize: 11,
                color: SmartNestPalette.active.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SEARCH BAR
  // ==========================================
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: SmartNestPalette.active.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SmartNestPalette.active.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        style: TeacherTextStyles.body(fontSize: 13.5),
        decoration: InputDecoration(
          hintText: 'Search title, category, materials, teacher...',
          hintStyle: TeacherTextStyles.caption(fontSize: 13, color: SmartNestPalette.active.textMuted),
          prefixIcon:  Icon(Icons.search_rounded, color: SmartNestPalette.active.textMuted, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onChanged: (val) => setState(() => _searchQuery = val),
      ),
    );
  }

  // ==========================================
  // 3. ACTIVITY TABS
  // ==========================================
  Widget _buildStatusTabs() {
    final tabs = [
      {'key': 'All', 'label': 'All'},
      {'key': 'Upcoming', 'label': 'Upcoming'},
      {'key': 'Ongoing', 'label': 'Ongoing'},
      {'key': 'Completed', 'label': 'Completed'},
      {'key': 'Cancelled', 'label': 'Cancelled'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: tabs.map((t) {
          final isSelected = _selectedTab == t['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(t['label']!),
              selected: isSelected,
              selectedColor: AppColors.peachDark,
              backgroundColor: SmartNestPalette.active.card,
              labelStyle: TeacherTextStyles.button(
                fontSize: 12.5,
                color: isSelected ? Colors.white : SmartNestPalette.active.textSecondary,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? AppColors.peachDark : SmartNestPalette.active.border,
                ),
              ),
              onSelected: (_) {
                setState(() => _selectedTab = t['key']!);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================
  // CATEGORY FILTERS
  // ==========================================
  Widget _buildCategoryFilters() {
    final filterOptions = ['All', ..._categories.map((c) => c['name'] as String)];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filterOptions.map((cat) {
          final isSelected = _selectedCategoryFilter == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: Text(cat),
              selected: isSelected,
              selectedColor: SmartNestPalette.active.peachTint,
              backgroundColor: SmartNestPalette.active.card.withValues(alpha: 0.9),
              checkmarkColor: AppColors.peachDark,
              labelStyle: TeacherTextStyles.caption(
                fontSize: 11.5,
                color: isSelected ? AppColors.peachDark : SmartNestPalette.active.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isSelected ? AppColors.peachDark : SmartNestPalette.active.border,
                ),
              ),
              onSelected: (_) {
                setState(() => _selectedCategoryFilter = cat);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================
  // 4. CLASSROOM ACTIVITY CARDS
  // ==========================================
  Widget _buildActivityCard(PlannedClassroomActivity activity) {
    final status = activity.status;
    final catInfo = _categories.firstWhere(
      (c) => c['name'].toString().toLowerCase() == activity.category.toLowerCase(),
      orElse: () => {
        'name': activity.category,
        'emoji': '✨',
        'color': AppColors.skyBlueDark,
        'bg': SmartNestPalette.active.skyTint,
      },
    );

    final prepCount = activity.completedChecklistCount;
    final totalPrep = activity.totalChecklistCount;
    final prepRatio = activity.checklistProgress;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: SmartNestPalette.active.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: status == PlannedActivityStatus.ongoing
              ? AppColors.peachDark.withValues(alpha: 0.5)
              : SmartNestPalette.active.border,
          width: status == PlannedActivityStatus.ongoing ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openActivityDetailsSheet(activity),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Illustration, Category & Status Chip
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Activity Illustration
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: (catInfo['bg'] as Color).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        activity.illustrationEmoji,
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activity.title,
                            style: TeacherTextStyles.cardTitle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: SmartNestPalette.active.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          // Category badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: catInfo['bg'] as Color,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              activity.category,
                              style: TeacherTextStyles.caption(
                                fontSize: 10.5,
                                color: catInfo['color'] as Color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: status.backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(status.icon, size: 13, color: status.color),
                          const SizedBox(width: 4),
                          Text(
                            status.label,
                            style: TeacherTextStyles.caption(
                              fontSize: 11,
                              color: status.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Description preview
                Text(
                  activity.description,
                  style: TeacherTextStyles.body(
                    fontSize: 12.5,
                    color: SmartNestPalette.active.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 10),

                // Scheduled Time & Classroom Details
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.access_time_rounded,
                          size: 14, color: AppColors.skyBlueDark),
                      const SizedBox(width: 5),
                      Text(
                        '${activity.startTime} - ${activity.endTime} (${activity.durationMinutes}m)',
                        style: TeacherTextStyles.caption(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: SmartNestPalette.active.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.groups_outlined,
                          size: 14, color: AppColors.peachDark),
                      const SizedBox(width: 4),
                      Text(
                        activity.classroomName,
                        style: TeacherTextStyles.caption(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: SmartNestPalette.active.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Teacher & Student Group
                Row(
                  children: [
                     Icon(Icons.person_outline_rounded,
                        size: 13, color: SmartNestPalette.active.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      activity.assignedTeacher,
                      style: TeacherTextStyles.caption(
                        fontSize: 11,
                        color: SmartNestPalette.active.textSecondary,
                      ),
                    ),
                     Text(' • ', style: TextStyle(color: SmartNestPalette.active.textMuted)),
                    Expanded(
                      child: Text(
                        activity.studentGroup,
                        style: TeacherTextStyles.caption(
                          fontSize: 11,
                          color: SmartNestPalette.active.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                // Preparation Checklist Progress Bar
                if (totalPrep > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        activity.isChecklistFullyPrepared
                            ? Icons.check_circle_rounded
                            : Icons.checklist_rounded,
                        size: 14,
                        color: activity.isChecklistFullyPrepared
                            ? AppColors.mintGreenDark
                            : AppColors.peachDark,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Materials Prep: $prepCount/$totalPrep ready',
                        style: TeacherTextStyles.caption(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: activity.isChecklistFullyPrepared
                              ? AppColors.mintGreenDark
                              : SmartNestPalette.active.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(prepRatio * 100).toInt()}%',
                        style: TeacherTextStyles.caption(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: activity.isChecklistFullyPrepared
                              ? AppColors.mintGreenDark
                              : AppColors.peachDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: prepRatio,
                      minHeight: 5,
                      backgroundColor: context.palette.progressTrack,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        activity.isChecklistFullyPrepared
                            ? AppColors.mintGreenDark
                            : AppColors.peachDark,
                      ),
                    ),
                  ),
                ],

                // Linked Lesson Plan Indicator
                if (activity.linkedLessonTitle != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: SmartNestPalette.active.lavenderTint.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.lavenderDark.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.menu_book_rounded,
                            size: 13, color: AppColors.lavenderDark),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Linked Lesson: ${activity.linkedLessonTitle}',
                            style: TeacherTextStyles.caption(
                              fontSize: 11,
                              color: AppColors.lavenderDark,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 10),
                const Divider(height: 1, color: Color(0xFFF1EBE4)),
                const SizedBox(height: 6),

                // Bottom Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Context-sensitive status action
                    if (status == PlannedActivityStatus.upcoming)
                      ElevatedButton.icon(
                        onPressed: () {
                          repo.updateActivityStatus(
                              activity.id, PlannedActivityStatus.ongoing);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Started "${activity.title}". Activity is now ongoing!'),
                              backgroundColor: AppColors.peachDark,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 16),
                        label: const Text('Start Activity'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.peachDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: TeacherTextStyles.button(fontSize: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      )
                    else if (status == PlannedActivityStatus.ongoing)
                      ElevatedButton.icon(
                        onPressed: () {
                          repo.updateActivityStatus(
                              activity.id, PlannedActivityStatus.completed);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Completed "${activity.title}"!'),
                              backgroundColor: AppColors.mintGreenDark,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_circle_rounded, size: 16),
                        label: Text('Mark Completed'.tr()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mintGreenDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: TeacherTextStyles.button(fontSize: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      )
                    else if (status == PlannedActivityStatus.completed)
                      ElevatedButton.icon(
                        onPressed: () => _navigateToRecordDailyActivity(activity),
                        icon: const Icon(Icons.rate_review_rounded, size: 16),
                        label: Text('Record Daily Activity'.tr()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.skyBlueDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: TeacherTextStyles.button(fontSize: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () {
                          repo.updateActivityStatus(
                              activity.id, PlannedActivityStatus.upcoming);
                        },
                        icon: const Icon(Icons.replay_rounded, size: 15),
                        label: const Text('Restore / Upcoming'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SmartNestPalette.active.textSecondary,
                          side:  BorderSide(color: SmartNestPalette.active.border),
                          textStyle: TeacherTextStyles.button(fontSize: 11.5),
                        ),
                      ),

                    // More Options Popup Menu
                    PopupMenuButton<String>(
                      icon:  Icon(Icons.more_vert_rounded,
                          color: SmartNestPalette.active.textSecondary, size: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      onSelected: (val) {
                        if (val == 'details') {
                          _openActivityDetailsSheet(activity);
                        } else if (val == 'edit') {
                          _openCreateEditActivitySheet(activity);
                        } else if (val == 'duplicate') {
                          repo.duplicatePlannedActivity(activity.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Activity duplicated successfully.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } else if (val == 'cancel') {
                          _confirmCancelActivity(activity);
                        } else if (val == 'record') {
                          _navigateToRecordDailyActivity(activity);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'details',
                          child: Row(
                            children: [
                              Icon(Icons.visibility_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('View Full Details'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Edit Activity'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'duplicate',
                          child: Row(
                            children: [
                              Icon(Icons.copy_rounded, size: 18),
                              SizedBox(width: 8),
                              Text('Duplicate'),
                            ],
                          ),
                        ),
                        if (status != PlannedActivityStatus.completed &&
                            status != PlannedActivityStatus.cancelled)
                          const PopupMenuItem(
                            value: 'cancel',
                            child: Row(
                              children: [
                                Icon(Icons.cancel_outlined,
                                    size: 18, color: AppColors.error),
                                SizedBox(width: 8),
                                Text('Cancel Activity',
                                    style: TextStyle(color: AppColors.error)),
                              ],
                            ),
                          ),
                        if (status == PlannedActivityStatus.completed)
                          const PopupMenuItem(
                            value: 'record',
                            child: Row(
                              children: [
                                Icon(Icons.add_task_rounded,
                                    size: 18, color: AppColors.skyBlueDark),
                                SizedBox(width: 8),
                                Text('Record Daily Activity',
                                    style: TextStyle(color: AppColors.skyBlueDark)),
                              ],
                            ),
                          ),
                      ],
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

  // ==========================================
  // EMPTY STATE
  // ==========================================
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF4EC),
                shape: BoxShape.circle,
              ),
              child: const Text('🎈', style: TextStyle(fontSize: 48)),
            ),
            const SizedBox(height: 16),
            Text(
              'No activities found',
              style: TeacherTextStyles.screenTitle(
                fontSize: 17,
                color: SmartNestPalette.active.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No activity matches "$_searchQuery". Try clearing your search.'
                  : 'There are no $_selectedTab activities for ${repo.currentClassroom.name}. Plan a new learning activity!',
              style: TeacherTextStyles.body(
                fontSize: 13,
                color: SmartNestPalette.active.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () => _openCreateEditActivitySheet(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Schedule Activity'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.peachDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 6. ACTIVITY DETAILS BOTTOM SHEET
  // ==========================================
  void _openActivityDetailsSheet(PlannedClassroomActivity activity) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            // Retrieve latest activity state from repository
            final currentActivity = repo.plannedActivities.firstWhere(
              (a) => a.id == activity.id,
              orElse: () => activity,
            );

            final status = currentActivity.status;
            final catInfo = _categories.firstWhere(
              (c) => c['name'].toString().toLowerCase() == currentActivity.category.toLowerCase(),
              orElse: () => {
                'name': currentActivity.category,
                'emoji': '✨',
                'color': AppColors.skyBlueDark,
                'bg': SmartNestPalette.active.skyTint,
              },
            );

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              decoration:  BoxDecoration(
                color: SmartNestPalette.active.card,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
                children: [
                  // Drag Handle
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),

                  // Header with Title & Close
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    child: Row(
                      children: [
                        Text(currentActivity.illustrationEmoji,
                            style: const TextStyle(fontSize: 28)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentActivity.title,
                                style: TeacherTextStyles.cardTitle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    currentActivity.category,
                                    style: TeacherTextStyles.caption(
                                      fontSize: 12,
                                      color: catInfo['color'] as Color,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: status.backgroundColor,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      status.label,
                                      style: TeacherTextStyles.caption(
                                        fontSize: 10.5,
                                        color: status.color,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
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
                  const Divider(height: 1),

                  // Details Body
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Schedule Banner Card
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: SmartNestPalette.active.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: SmartNestPalette.active.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.access_time_rounded,
                                    color: AppColors.peachDark, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        DateFormat('EEEE, MMM d, yyyy').format(currentActivity.scheduledDate),
                                        style: TeacherTextStyles.cardTitle(fontSize: 13),
                                      ),
                                      Text(
                                        '${currentActivity.startTime} - ${currentActivity.endTime} • ${currentActivity.durationMinutes} minutes',
                                        style: TeacherTextStyles.caption(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Participant & Classroom Info
                          Row(
                            children: [
                              Expanded(
                                child: _buildInfoPill(
                                  icon: Icons.meeting_room_outlined,
                                  label: 'Classroom',
                                  value: currentActivity.classroomName,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildInfoPill(
                                  icon: Icons.person_outline_rounded,
                                  label: 'Teacher',
                                  value: currentActivity.assignedTeacher,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),
                          _buildInfoPill(
                            icon: Icons.groups_outlined,
                            label: 'Participants',
                            value: currentActivity.studentGroup,
                          ),

                          // 10. Integration with Lesson Plans
                          if (currentActivity.lessonPlanId != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: SmartNestPalette.active.lavenderTint.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.lavenderDark.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.menu_book_rounded,
                                      color: AppColors.lavenderDark, size: 22),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Linked Lesson Plan',
                                          style: TeacherTextStyles.caption(
                                            fontSize: 11,
                                            color: AppColors.lavenderDark,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          currentActivity.linkedLessonTitle ??
                                              'Classroom Lesson Plan',
                                          style: TeacherTextStyles.cardTitle(
                                            fontSize: 13.5,
                                            color: SmartNestPalette.active.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      _openLinkedLessonModal(
                                          currentActivity.lessonPlanId!);
                                    },
                                    child: const Text('View Lesson'),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 16),

                          // Description
                          Text('Activity Description'.tr(),
                              style: TeacherTextStyles.formLabel()),
                          const SizedBox(height: 6),
                          Text(
                            currentActivity.description,
                            style: TeacherTextStyles.body(
                                fontSize: 13.5, color: SmartNestPalette.active.textPrimary),
                          ),

                          const SizedBox(height: 16),

                          // Learning Goals / Objectives
                          if (currentActivity.learningObjectives.isNotEmpty) ...[
                            Text('Learning Goals & Objectives',
                                style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: currentActivity.learningObjectives.map((obj) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: SmartNestPalette.active.mintTint,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.mintGreenDark.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.check_circle_outline_rounded,
                                          size: 13, color: AppColors.mintGreenDark),
                                      const SizedBox(width: 5),
                                      Text(
                                        obj,
                                        style: TeacherTextStyles.caption(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.mintGreenDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Required Materials
                          if (currentActivity.materialsRequired.isNotEmpty) ...[
                            Text('Required Classroom Materials',
                                style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9F7F5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: SmartNestPalette.active.border),
                              ),
                              child: Text(
                                currentActivity.materialsRequired,
                                style: TeacherTextStyles.body(fontSize: 13),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // 8. Preparation Checklist
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Preparation Checklist'.tr(),
                                  style: TeacherTextStyles.formLabel()),
                              Text(
                                '${currentActivity.completedChecklistCount}/${currentActivity.totalChecklistCount} ready',
                                style: TeacherTextStyles.caption(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: currentActivity.isChecklistFullyPrepared
                                      ? AppColors.mintGreenDark
                                      : AppColors.peachDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          if (currentActivity.preparationChecklist.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No preparation checklist items configured.',
                                style: TeacherTextStyles.caption(
                                    color: SmartNestPalette.active.textMuted),
                              ),
                            )
                          else
                            Material(
                              color: SmartNestPalette.active.card,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side:  BorderSide(color: SmartNestPalette.active.border),
                              ),
                              child: Column(
                                children: currentActivity.preparationChecklist.map((chk) {
                                  return CheckboxListTile(
                                    value: chk.isCompleted,
                                    title: Text(
                                      chk.label,
                                      style: TeacherTextStyles.body(
                                        fontSize: 13,
                                        color: chk.isCompleted
                                          ? SmartNestPalette.active.textMuted
                                          : SmartNestPalette.active.textPrimary,
                                      ).copyWith(
                                        decoration: chk.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    activeColor: AppColors.mintGreenDark,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    onChanged: (val) {
                                      repo.toggleActivityChecklistItem(
                                          currentActivity.id, chk.id);
                                      setModalState(() {});
                                      setState(() {});
                                    },
                                  );
                                }).toList(),
                              ),
                            ),

                          // Teacher Notes
                          if (currentActivity.teacherNotes?.isNotEmpty == true) ...[
                            const SizedBox(height: 16),
                            Text('Teacher Notes'.tr(),
                                style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: SmartNestPalette.active.yellowTint.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.yellowDark.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                currentActivity.teacherNotes!,
                                style: TeacherTextStyles.body(fontSize: 13),
                              ),
                            ),
                          ],

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // Sticky Action Bar at Bottom of Details Sheet
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: SmartNestPalette.active.card,
                      border: Border(top: BorderSide(color: Colors.grey.shade200)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      child: Row(
                        children: [
                          // Status transition primary action
                          if (status == PlannedActivityStatus.upcoming)
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  repo.updateActivityStatus(
                                      currentActivity.id,
                                      PlannedActivityStatus.ongoing);
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Started "${currentActivity.title}"!'),
                                      backgroundColor: AppColors.peachDark,
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.play_circle_fill_rounded),
                                label: const Text('Start (Mark Ongoing)'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.peachDark,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  textStyle: TeacherTextStyles.button(fontSize: 13),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            )
                          else if (status == PlannedActivityStatus.ongoing)
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  repo.updateActivityStatus(
                                      currentActivity.id,
                                      PlannedActivityStatus.completed);
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Marked "${currentActivity.title}" completed!'),
                                      backgroundColor: AppColors.mintGreenDark,
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.check_circle_rounded),
                                label: Text('Mark Completed'.tr()),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.mintGreenDark,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  textStyle: TeacherTextStyles.button(fontSize: 13),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            )
                          else if (status == PlannedActivityStatus.completed)
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _navigateToRecordDailyActivity(currentActivity);
                                },
                                icon: const Icon(Icons.rate_review_rounded),
                                label: Text('Record Daily Activity'.tr()),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.skyBlueDark,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  textStyle: TeacherTextStyles.button(fontSize: 13),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            )
                          else
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  repo.updateActivityStatus(
                                      currentActivity.id,
                                      PlannedActivityStatus.upcoming);
                                  Navigator.pop(ctx);
                                },
                                icon: const Icon(Icons.replay_rounded),
                                label: const Text('Restore / Reschedule'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),

                          const SizedBox(width: 8),

                          // Edit Button
                          IconButton.filledTonal(
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: 'Edit Activity'.tr(),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openCreateEditActivitySheet(currentActivity);
                            },
                          ),

                          // Cancel Option
                          if (status != PlannedActivityStatus.completed &&
                              status != PlannedActivityStatus.cancelled) ...[
                            const SizedBox(width: 6),
                            IconButton.filledTonal(
                              icon: const Icon(Icons.cancel_outlined,
                                  color: AppColors.error),
                              tooltip: 'Cancel Activity'.tr(),
                              onPressed: () {
                                Navigator.pop(ctx);
                                _confirmCancelActivity(currentActivity);
                              },
                            ),
                          ],
                        ],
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

  Widget _buildInfoPill({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F7F5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SmartNestPalette.active.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: SmartNestPalette.active.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TeacherTextStyles.caption(
                        fontSize: 10, color: SmartNestPalette.active.textMuted)),
                Text(
                  value,
                  style: TeacherTextStyles.cardTitle(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 10. LINKED LESSON PLAN MODAL
  // ==========================================
  void _openLinkedLessonModal(String lessonPlanId) {
    final lesson = repo.lessonPlans.firstWhere(
      (l) => l.id == lessonPlanId,
      orElse: () => repo.lessonPlans.first,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(lesson.iconEmoji, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lesson.title,
                          style: TeacherTextStyles.cardTitle(fontSize: 16),
                        ),
                        Text(
                          'Lesson Plan • ${lesson.category}',
                          style: TeacherTextStyles.caption(
                              fontSize: 12, color: AppColors.peachDark),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Learning Objectives'.tr(),
                          style: TeacherTextStyles.formLabel()),
                      const SizedBox(height: 6),
                      ...lesson.objectives.map((o) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• ',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.peachDark)),
                                Expanded(
                                    child: Text(o,
                                        style: TeacherTextStyles.body(
                                            fontSize: 13))),
                              ],
                            ),
                          )),
                      const SizedBox(height: 14),
                      Text('Required Materials',
                          style: TeacherTextStyles.formLabel()),
                      const SizedBox(height: 6),
                      ...lesson.materials.map((m) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.check_rounded,
                                    size: 15, color: AppColors.mintGreenDark),
                                const SizedBox(width: 6),
                                Expanded(
                                    child: Text(m,
                                        style: TeacherTextStyles.body(
                                            fontSize: 13))),
                              ],
                            ),
                          )),
                      const SizedBox(height: 14),
                      Text('Teaching Method',
                          style: TeacherTextStyles.formLabel()),
                      const SizedBox(height: 4),
                      Text(lesson.teachingMethod,
                          style: TeacherTextStyles.body(fontSize: 13)),
                      const SizedBox(height: 14),
                      Text('Step-by-Step Activities',
                          style: TeacherTextStyles.formLabel()),
                      const SizedBox(height: 6),
                      ...lesson.stepActivities.map((s) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: SmartNestPalette.active.background,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(s,
                                  style: TeacherTextStyles.body(fontSize: 12.5)),
                            ),
                          )),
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

  // ==========================================
  // 5. CREATE / EDIT CLASSROOM ACTIVITY FORM SHEET
  // ==========================================
  void _openCreateEditActivitySheet([PlannedClassroomActivity? activityToEdit]) {
    final isEditing = activityToEdit != null;

    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: activityToEdit?.title ?? '');
    final descController =
        TextEditingController(text: activityToEdit?.description ?? '');
    final materialsController =
        TextEditingController(text: activityToEdit?.materialsRequired ?? '');
    final teacherController = TextEditingController(
        text: activityToEdit?.assignedTeacher ?? repo.teacher.name);
    final groupController = TextEditingController(
        text: activityToEdit?.studentGroup ?? 'All Class (24 students)');
    final notesController =
        TextEditingController(text: activityToEdit?.teacherNotes ?? '');

    String selectedClassId = activityToEdit?.classroomId ?? repo.selectedClassId;
    String selectedCategory = activityToEdit?.category ?? 'Creative Arts';
    DateTime selectedDate = activityToEdit?.scheduledDate ?? DateTime.now();
    TimeOfDay startTime = activityToEdit != null
        ? (_parseTimeOfDay(activityToEdit.startTime) ?? const TimeOfDay(hour: 9, minute: 30))
        : const TimeOfDay(hour: 9, minute: 30);
    TimeOfDay endTime = activityToEdit != null
        ? (_parseTimeOfDay(activityToEdit.endTime) ?? const TimeOfDay(hour: 10, minute: 15))
        : const TimeOfDay(hour: 10, minute: 15);
    String? selectedLessonPlanId = activityToEdit?.lessonPlanId;

    // Preparation checklist state
    List<ActivityChecklistItem> checklistItems = activityToEdit != null
        ? List.from(activityToEdit.preparationChecklist)
        : [
            const ActivityChecklistItem(
                id: 'chk_def_1', label: 'Colored paper', isCompleted: false),
            const ActivityChecklistItem(
                id: 'chk_def_2', label: 'Safety scissors', isCompleted: false),
            const ActivityChecklistItem(
                id: 'chk_def_3', label: 'Crayons', isCompleted: false),
            const ActivityChecklistItem(
                id: 'chk_def_4', label: 'Drawing sheets', isCompleted: false),
            const ActivityChecklistItem(
                id: 'chk_def_5', label: 'Storage containers', isCompleted: false),
          ];

    final newChecklistItemController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setSheetState) {
            final now = DateTime.now();
            final startDt = DateTime(now.year, now.month, now.day, startTime.hour, startTime.minute);
            final endDt = DateTime(now.year, now.month, now.day, endTime.hour, endTime.minute);
            final durationMins = endDt.difference(startDt).inMinutes;

            // Conflict warning check
            final hasConflict = repo.plannedActivities.any((a) {
              if (isEditing && a.id == activityToEdit.id) return false;
              if (a.classroomId != selectedClassId) return false;
              if (a.status == PlannedActivityStatus.cancelled) return false;
              final sameDate = a.scheduledDate.year == selectedDate.year &&
                  a.scheduledDate.month == selectedDate.month &&
                  a.scheduledDate.day == selectedDate.day;
              return sameDate && a.startTime == DateFormat('hh:mm a').format(startDt);
            });

            return Container(
              height: MediaQuery.of(context).size.height * 0.90,
              decoration:  BoxDecoration(
                color: SmartNestPalette.active.card,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    child: Row(
                      children: [
                        Text(
                          isEditing ? 'Edit Classroom Activity' : 'Create Classroom Activity',
                          style: TeacherTextStyles.cardTitle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(18),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Schedule Conflict Warning
                            if (hasConflict)
                              Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: SmartNestPalette.active.peachTint,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.peachDark),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.warning_amber_rounded,
                                        color: AppColors.peachDark),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Warning: Another planned activity in this classroom is scheduled for the same time.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.peachDark,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // Activity Title
                            Text('Activity Title *'.tr(), style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: titleController,
                              style: TeacherTextStyles.body(fontSize: 14),
                              decoration: InputDecoration(
                                hintText: 'e.g. Rainbow Painting, Nature Walk',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Please enter an activity title';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 16),

                            // Classroom Selector
                            Text('Assigned Classroom *'.tr(), style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: selectedClassId,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              ),
                              items: repo.classrooms.map((c) {
                                return DropdownMenuItem(
                                  value: c.id,
                                  child: Text('${c.emoji} ${c.name} (${c.roomNumber})'),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setSheetState(() => selectedClassId = val);
                              },
                            ),

                            const SizedBox(height: 16),

                            // Category Selector
                            Text('Activity Category *'.tr(), style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _categories.map((c) {
                                final isSel = selectedCategory == c['name'];
                                return ChoiceChip(
                                  avatar: Text(c['emoji'] as String),
                                  label: Text(c['name'] as String),
                                  selected: isSel,
                                  selectedColor: c['bg'] as Color,
                                  backgroundColor: SmartNestPalette.active.card,
                                  labelStyle: TeacherTextStyles.caption(
                                    fontSize: 11.5,
                                    fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                    color: isSel ? c['color'] as Color : SmartNestPalette.active.textSecondary,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(
                                      color: isSel ? c['color'] as Color : SmartNestPalette.active.border,
                                    ),
                                  ),
                                  onSelected: (_) {
                                    setSheetState(() => selectedCategory = c['name'] as String);
                                  },
                                );
                              }).toList(),
                            ),

                            const SizedBox(height: 16),

                            // Scheduled Date
                            Text('Scheduled Date *'.tr(), style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime.now().subtract(const Duration(days: 30)),
                                  lastDate: DateTime.now().add(const Duration(days: 90)),
                                );
                                if (picked != null) {
                                  setSheetState(() => selectedDate = picked);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade400),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      DateFormat('EEEE, MMMM d, yyyy').format(selectedDate),
                                      style: TeacherTextStyles.body(fontSize: 13.5),
                                    ),
                                    const Icon(Icons.calendar_month_rounded,
                                        color: AppColors.peachDark, size: 20),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Start & End Time Pickers
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Start Time *'.tr(), style: TeacherTextStyles.formLabel()),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () async {
                                          final picked = await showTimePicker(
                                            context: context,
                                            initialTime: startTime,
                                          );
                                          if (picked != null) {
                                            setSheetState(() => startTime = picked);
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                          decoration: BoxDecoration(
                                            border: Border.all(color: Colors.grey.shade400),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(DateFormat('hh:mm a').format(startDt),
                                                  style: TeacherTextStyles.body(fontSize: 13)),
                                              const Icon(Icons.access_time_rounded, size: 18),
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
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('End Time *'.tr(), style: TeacherTextStyles.formLabel()),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () async {
                                          final picked = await showTimePicker(
                                            context: context,
                                            initialTime: endTime,
                                          );
                                          if (picked != null) {
                                            setSheetState(() => endTime = picked);
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                          decoration: BoxDecoration(
                                            border: Border.all(color: Colors.grey.shade400),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(DateFormat('hh:mm a').format(endDt),
                                                  style: TeacherTextStyles.body(fontSize: 13)),
                                              const Icon(Icons.access_time_rounded, size: 18),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),
                            Text(
                              'Calculated duration: ${durationMins > 0 ? durationMins : 45} minutes',
                              style: TeacherTextStyles.caption(
                                fontSize: 11.5,
                                color: durationMins <= 0 ? AppColors.error : SmartNestPalette.active.textSecondary,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Description
                            Text('Description'.tr(), style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: descController,
                              maxLines: 2,
                              style: TeacherTextStyles.body(fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText: 'Overview of the classroom learning activity...',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.all(12),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Materials Required
                            Text('Materials Required', style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: materialsController,
                              style: TeacherTextStyles.body(fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText: 'Colored paper, Safety scissors, Crayons...',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.all(12),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Optional Lesson Plan Association
                            Text('Optional Lesson Plan Association', style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String?>(
                              initialValue: selectedLessonPlanId,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              ),
                              items: [
                                const DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('None / Standalone Activity'),
                                ),
                                ...repo.lessonPlans.map((lp) {
                                  return DropdownMenuItem<String?>(
                                    value: lp.id,
                                    child: Text('${lp.iconEmoji} ${lp.title}'),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                setSheetState(() => selectedLessonPlanId = val);
                              },
                            ),

                            const SizedBox(height: 16),

                            // Assigned Teacher & Student Group
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Assigned Teacher'.tr(), style: TeacherTextStyles.formLabel()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: teacherController,
                                        style: TeacherTextStyles.body(fontSize: 13),
                                        decoration: InputDecoration(
                                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                          contentPadding: const EdgeInsets.all(10),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Student Group', style: TeacherTextStyles.formLabel()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: groupController,
                                        style: TeacherTextStyles.body(fontSize: 13),
                                        decoration: InputDecoration(
                                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                          contentPadding: const EdgeInsets.all(10),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // Preparation Checklist Editor
                            Text('Preparation Checklist'.tr(), style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBF9F7),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: SmartNestPalette.active.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ...checklistItems.map((item) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        children: [
                                          Icon(
                                            item.isCompleted
                                                ? Icons.check_circle_rounded
                                                : Icons.radio_button_unchecked_rounded,
                                            size: 16,
                                            color: item.isCompleted
                                                ? AppColors.mintGreenDark
                                                : SmartNestPalette.active.textMuted,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(item.label,
                                                style: TeacherTextStyles.body(fontSize: 13)),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.remove_circle_outline_rounded,
                                                size: 18, color: AppColors.error),
                                            onPressed: () {
                                              setSheetState(() {
                                                checklistItems.removeWhere((i) => i.id == item.id);
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  }),

                                  // Add new checklist item input
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: newChecklistItemController,
                                          style: TeacherTextStyles.body(fontSize: 12.5),
                                          decoration: InputDecoration(
                                            hintText: 'Add checklist item (e.g. Storage containers)',
                                            hintStyle: TeacherTextStyles.caption(fontSize: 12),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 8),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: () {
                                          final text = newChecklistItemController.text.trim();
                                          if (text.isNotEmpty) {
                                            setSheetState(() {
                                              checklistItems.add(
                                                ActivityChecklistItem(
                                                  id: 'chk_${DateTime.now().millisecondsSinceEpoch}',
                                                  label: text,
                                                  isCompleted: false,
                                                ),
                                              );
                                              newChecklistItemController.clear();
                                            });
                                          }
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.peachDark,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                        ),
                                        child: Text('Add'.tr()),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Teacher Notes
                            Text('Teacher Notes'.tr(), style: TeacherTextStyles.formLabel()),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: notesController,
                              maxLines: 2,
                              style: TeacherTextStyles.body(fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Preparation hints, supervision reminders...',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.all(12),
                              ),
                            ),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom Save Action
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: SmartNestPalette.active.card,
                      border: Border(top: BorderSide(color: Colors.grey.shade200)),
                    ),
                    child: SafeArea(
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            if (!formKey.currentState!.validate()) return;

                            final chosenClass = repo.classrooms.firstWhere(
                              (c) => c.id == selectedClassId,
                              orElse: () => repo.classrooms.first,
                            );

                            final linkedLesson = selectedLessonPlanId != null
                                ? repo.lessonPlans.firstWhere(
                                    (l) => l.id == selectedLessonPlanId,
                                    orElse: () => repo.lessonPlans.first,
                                  )
                                : null;

                            final finalDuration = durationMins > 0 ? durationMins : 45;

                            final newOrUpdated = PlannedClassroomActivity(
                              id: isEditing
                                  ? activityToEdit.id
                                  : 'act_${DateTime.now().millisecondsSinceEpoch}',
                              classroomId: selectedClassId,
                              classroomName: chosenClass.name,
                              lessonPlanId: selectedLessonPlanId,
                              linkedLessonTitle: linkedLesson?.title,
                              title: titleController.text.trim(),
                              description: descController.text.trim().isNotEmpty
                                  ? descController.text.trim()
                                  : 'Preschool classroom learning activity.',
                              category: selectedCategory,
                              illustrationEmoji: _getEmojiForCategory(selectedCategory),
                              scheduledDate: selectedDate,
                              startTime: DateFormat('hh:mm a').format(startDt),
                              endTime: DateFormat('hh:mm a').format(endDt),
                              durationMinutes: finalDuration,
                              status: isEditing
                                  ? activityToEdit.status
                                  : PlannedActivityStatus.upcoming,
                              assignedTeacher: teacherController.text.trim(),
                              studentGroup: groupController.text.trim(),
                              learningObjectives: linkedLesson?.objectives ??
                                  const ['Communication', 'Creativity'],
                              materialsRequired: materialsController.text.trim(),
                              preparationChecklist: checklistItems,
                              teacherNotes: notesController.text.trim().isNotEmpty
                                  ? notesController.text.trim()
                                  : null,
                              createdAt: isEditing ? activityToEdit.createdAt : DateTime.now(),
                              updatedAt: DateTime.now(),
                            );

                            repo.savePlannedActivity(newOrUpdated);
                            Navigator.pop(ctx);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isEditing
                                    ? 'Activity updated successfully!'
                                    : 'New activity created!'),
                                backgroundColor: AppColors.peachDark,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.peachDark,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            textStyle: TeacherTextStyles.button(fontSize: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(isEditing ? 'Save Changes' : 'Schedule Activity'),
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

  // ==========================================
  // 7. CANCELLATION CONFIRMATION DIALOG
  // ==========================================
  void _confirmCancelActivity(PlannedClassroomActivity activity) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: AppColors.error, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cancel Activity?',
                  style: TeacherTextStyles.cardTitle(
                      fontSize: 16.5, color: AppColors.error),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to cancel "${activity.title}"? This planned session will be marked as Cancelled.',
                style: TeacherTextStyles.body(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                decoration: InputDecoration(
                  labelText: 'Cancellation Reason (Optional)',
                  hintText: 'e.g. Schedule adjustment, weather change',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Back'.tr()),
            ),
            ElevatedButton(
              onPressed: () {
                repo.cancelPlannedActivity(activity.id,
                    reason: reasonController.text);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Cancelled "${activity.title}".'),
                    backgroundColor: AppColors.error,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm Cancel'),
            ),
          ],
        );
      },
    );
  }

  static String _getEmojiForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'creative arts':
        return '🎨';
      case 'learning':
        return '🧠';
      case 'language':
        return '🔤';
      case 'outdoor play':
        return '🌳';
      case 'music':
        return '🎵';
      case 'storytelling':
        return '📚';
      case 'physical development':
        return '🏃';
      case 'sensory play':
        return '✨';
      default:
        return '🌟';
    }
  }

  static TimeOfDay? _parseTimeOfDay(String timeStr) {
    try {
      final trimmed = timeStr.trim().toUpperCase();
      final isPM = trimmed.contains('PM');
      final clean = trimmed.replaceAll('AM', '').replaceAll('PM', '').trim();
      final parts = clean.split(':');
      var hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      if (isPM && hour < 12) hour += 12;
      if (!isPM && hour == 12) hour = 0;
      return TimeOfDay(hour: hour, minute: minute);
    } catch (_) {
      return null;
    }
  }
}
