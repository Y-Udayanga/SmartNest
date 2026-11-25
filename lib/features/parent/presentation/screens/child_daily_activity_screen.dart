import 'package:flutter/material.dart';

import '../../../../core/widgets/parent_page_scroll_view.dart';

import 'package:intl/intl.dart';

import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../data/history/firestore_parent_history_gateway.dart';
import '../../data/history/parent_history_codec.dart';
import '../../data/history/parent_history_controller.dart';
import '../../data/history/parent_history_snapshot.dart';
import '../../data/repositories/firebase_parent_repository.dart';
import '../../data/sources/firebase_parent_auth_session.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../../../../data/models/activity_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models/user_role.dart';

import '../../../../core/localization/app_strings.dart';
class ChildDailyActivityScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final ParentHistoryController? history;

  const ChildDailyActivityScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.history,
  });

  @override
  State<ChildDailyActivityScreen> createState() =>
      _ChildDailyActivityScreenState();
}

class _ChildDailyActivityScreenState extends State<ChildDailyActivityScreen>
    with SingleTickerProviderStateMixin, ParentChildViewSync {
  DateTime _selectedDate = parentNurseryNow();
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Learning',
    'Creative',
    'Physical',
    'Social',
    'Rest',
  ];

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  ParentHistoryController? _ownedHistory;

  ParentHistoryController? get _history => widget.history ?? _ownedHistory;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _ownedHistory?.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindHistory();
  }

  @override
  void onParentChildChanged() {
    _bindHistory();
    super.onParentChildChanged();
  }

  void _bindHistory() {
    if (!mounted) return;
    final subject =
        ParentChildScope.readOf(context)?.dashboardSubject ??
        ParentChildSessionBinding.attached?.dashboardSubject;
    final range = parentHistoryDay(_selectedDate);
    final injected = widget.history;
    if (injected != null) {
      injected.watchActivities(subject, range);
      return;
    }
    if (!ParentModuleEnvironment.instance.attachFirestore) return;
    final repository =
        ParentChildScope.readOf(context) ?? ParentChildSessionBinding.attached;
    if (repository is! FirebaseParentRepository) return;
    _ownedHistory ??= ParentHistoryController(
      gateway: FirestoreParentHistoryGateway(),
      authSession: FirebaseParentAuthSession(),
    );
    _ownedHistory!.watchActivities(repository.dashboardSubject, range);
  }

  void _onCategorySelected(String category) {
    if (_selectedCategory == category) return;
    setState(() {
      _selectedCategory = category;
    });
    _animController.reset();
    _animController.forward();
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
    _animController.reset();
    _animController.forward();
    _bindHistory();
  }

  String? _publishedNote(List<ActivityModel> activities) {
    for (final activity in activities) {
      final note = activity.teacherNotes.trim();
      if (note.isNotEmpty) return note;
    }
    return null;
  }

  Future<void> _openDatePicker(BuildContext context) async {
    final nurseryNow = parentNurseryNow();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(
        nurseryNow.year,
        nurseryNow.month,
        nurseryNow.day,
      ).subtract(const Duration(days: 30)),
      lastDate: DateTime(
        nurseryNow.year,
        nurseryNow.month,
        nurseryNow.day,
      ).add(const Duration(days: 14)),
    );
    if (picked != null && picked != _selectedDate) {
      _onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = _history;
    if (history == null) return _buildReady(context, null);
    return AnimatedBuilder(
      animation: history,
      builder: (context, _) => _buildLive(context, history.snapshot),
    );
  }

  Widget _buildLive(BuildContext context, ParentHistorySnapshot snapshot) {
    if (snapshot.isLoading) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppLoadingIndicator(
          key: Key('parent_activity_loading'),
          message: 'Loading activities',
        ),
      );
    }
    if (snapshot.isPermissionDenied) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppErrorState(
          key: const Key('parent_activity_denied'),
          title: 'Activities unavailable',
          message: snapshot.message,
        ),
      );
    }
    if (snapshot.isFailure) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppErrorState(
          key: const Key('parent_activity_failure'),
          title: 'Activities unavailable',
          message: snapshot.message,
          onRetry: _bindHistory,
        ),
      );
    }
    return _buildReady(context, snapshot);
  }

  Widget _buildReady(BuildContext context, ParentHistorySnapshot? live) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (live == null && demo == null) {
      return const ParentLiveDisconnected(
        gateKey: 'parent_activities_disconnected',
        title: 'Activities are not connected',
      );
    }
    final child = ParentChildSelection.childOf(context);
    final now = parentNurseryNow();
    final isToday =
        _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
    final isFuture = _selectedDate.isAfter(
      DateTime(now.year, now.month, now.day, 23, 59, 59),
    );

    final activitiesForDate = live == null
        ? demo!.getActivitiesForDate(_selectedDate, child.id)
        : live.activities;
    final filteredActivities = filterParentActivities(
      activitiesForDate,
      _selectedCategory,
    );
    final highlight = live == null
        ? demo!.getDailyHighlight(_selectedDate, child.id)
        : null;
    final publishedNote = live == null ? null : _publishedNote(live.activities);

    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: l10n?.activitiesTitle ?? 'Daily Activities',
              showLogout: false,
            )
          : null,
      bottomNavigationBar: widget.showAppBarBackButton
          ? const DashboardFooter()
          : null,
      body: SafeArea(
        child: ParentPageScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Illustrated Screen Header
              _buildIllustratedHeader(context, child, isToday),

              const SizedBox(height: 18),

              // 2. Date Navigation Controls
              _buildDateNavigationSection(context),

              const SizedBox(height: 20),

              // 7. Daily Highlights Card (when records exist)
              if (live == null && !isFuture) ...[
                _buildDailyHighlightCard(highlight!),
                const SizedBox(height: 20),
              ],
              if (live != null && !isFuture) ...[
                CustomCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 20,
                        color: SmartNestPalette.active.accentFor(
                          AppColors.skyBlueDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          publishedNote ??
                              'No teacher highlight has been published for this day.',
                          key: const Key('parent_activity_highlight'),
                          style: AppTextStyles.body(fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              if (live == null &&
                  !isFuture &&
                  activitiesForDate.isNotEmpty) ...[
                _buildMoodParticipationCard(
                  activitiesForDate,
                  demoSummary: true,
                ),
                const SizedBox(height: 20),
              ],
              if (live != null &&
                  activitiesForDate.any(
                    (activity) => activity.mood.trim().isNotEmpty,
                  )) ...[
                _buildMoodParticipationCard(
                  activitiesForDate,
                  demoSummary: false,
                ),
                const SizedBox(height: 20),
              ],

              // 5. Activity Category Filter Chips
              _buildCategoryFilterChips(),

              const SizedBox(height: 16),

              // 3. Daily Activity Timeline / Empty State
              FadeTransition(
                opacity: _fadeAnimation,
                child: _buildTimelineContent(filteredActivities, isFuture),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // 1. Illustrated Header
  Widget _buildIllustratedHeader(BuildContext context, child, bool isToday) {
    final dateString = DateFormat('EEEE, MMM d').format(_selectedDate);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFE8F4FD),
            Color(0xFFEFFBEF),
            Color(0xFFFFF9F2),
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.primarySkyBlue.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A273449),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Playful background illustration accents (books, stars, clouds)
            Positioned.fill(
              child: CustomPaint(painter: _HeaderPlayfulDoodlePainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "My Child's Day",
                              style: AppTextStyles.screenTitle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Every little moment matters! ✨',
                              style: AppTextStyles.dashboardLabel(
                                color: context.palette.sky,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ChildAvatar(
                        emoji: child.avatarEmoji,
                        radius: 22,
                        isPresent: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.card.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: SmartNestPalette.active.accentFor(
                            AppColors.skyBlueDark,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$dateString ${isToday ? "(Today)" : ""}',
                          style: AppTextStyles.dataLabel(
                            color: context.palette.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '• ${child.name}',
                          style: AppTextStyles.caption(
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2. Date Navigation Section
  Widget _buildDateNavigationSection(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, size: 16),
              onPressed: () => _onDateSelected(
                _selectedDate.subtract(const Duration(days: 1)),
              ),
              tooltip: 'Previous Day'.tr(),
              style: IconButton.styleFrom(
                backgroundColor: context.palette.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: context.palette.border),
                ),
              ),
            ),
            InkWell(
              onTap: () => _openDatePicker(context),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.palette.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x06273449),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_calendar_rounded,
                      size: 16,
                      color: SmartNestPalette.active.accentFor(
                        AppColors.skyBlueDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('MMM yyyy').format(_selectedDate),
                      style: AppTextStyles.dashboardLabel(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: context.palette.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              onPressed: () =>
                  _onDateSelected(_selectedDate.add(const Duration(days: 1))),
              tooltip: 'Next Day'.tr(),
              style: IconButton.styleFrom(
                backgroundColor: context.palette.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: context.palette.border),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Horizontal week date selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(7, (index) {
              final dayDate = parentNurseryNow().add(Duration(days: index - 3));
              final isSelected =
                  dayDate.year == _selectedDate.year &&
                  dayDate.month == _selectedDate.month &&
                  dayDate.day == _selectedDate.day;
              final nurseryToday = parentNurseryNow();
              final isToday =
                  dayDate.year == nurseryToday.year &&
                  dayDate.month == nurseryToday.month &&
                  dayDate.day == nurseryToday.day;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () => _onDateSelected(dayDate),
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 52,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.skyBlueDark
                          : isToday
                          ? context.palette.skyTint
                          : context.palette.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.skyBlueDark
                            : isToday
                            ? AppColors.primarySkyBlue
                            : context.palette.border,
                        width: isSelected || isToday ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          DateFormat('E').format(dayDate).toUpperCase(),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.dashboardLabel(
                            color: isSelected
                                ? Colors.white
                                : context.palette.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${dayDate.day}',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.dataLabel(
                            color: isSelected
                                ? Colors.white
                                : context.palette.textPrimary,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isToday
                                ? (isSelected
                                    ? Colors.white
                                    : AppColors.skyBlueDark)
                                : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  // 7. Daily Highlights Card
  Widget _buildDailyHighlightCard(DailyHighlightModel highlight) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        colors: context.palette.surfaceColors(const [
          Color(0xFFFFF7ED),
          Color(0xFFFFFBF2),
          Colors.white,
        ]),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: AppColors.accentPeach.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.palette.peachTint,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  highlight.illustrationEmoji,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Best Moment of the Day 🌟',
                      style: AppTextStyles.cardTitle(fontSize: 15),
                    ),
                    Text(
                      highlight.bestMoment,
                      style: AppTextStyles.caption(
                        color: context.palette.peach,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SmartNestPalette.active
                      .surfaceFor(AppColors.softYellow)
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Highlight',
                  style: AppTextStyles.dashboardLabel(
                    color: context.palette.yellow,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.format_quote_rounded,
                  size: 18,
                  color: SmartNestPalette.active.accentFor(
                    AppColors.skyBlueDark,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    highlight.teacherObservation,
                    style: AppTextStyles.body(fontSize: 13.5)
                        .copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.verified_outlined,
                size: 14,
                color: SmartNestPalette.active.accentFor(
                  AppColors.mintGreenDark,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'New Skill: ',
                style: AppTextStyles.caption(color: context.palette.textPrimary)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              Expanded(
                child: Text(
                  highlight.newSkillPracticed,
                  style: AppTextStyles.caption(
                    color: context.palette.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 6. Mood & Participation Card
  Widget _buildMoodParticipationCard(
    List<ActivityModel> activities, {
    required bool demoSummary,
  }) {
    // Count moods
    int happyCount = activities.where((a) => a.mood == 'Happy').length;
    int calmCount = activities.where((a) => a.mood == 'Calm').length;
    int excitedCount = activities.where((a) => a.mood == 'Excited').length;
    int tiredCount = activities.where((a) => a.mood == 'Tired').length;

    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                "Today's Mood & Participation",
                style: AppTextStyles.cardTitle(fontSize: 15),
              ),
              StatusPill(
                label: 'Teacher Observed',
                backgroundColor: context.palette.background,
                textColor: context.palette.textSecondary,
                fontSize: 10.5,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _moodIndicator(
                  '😊 Happy',
                  happyCount,
                  AppColors.yellowDark,
                  AppColors.softYellow,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _moodIndicator(
                  '😌 Calm',
                  calmCount,
                  AppColors.skyBlueDark,
                  context.palette.skyTint,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _moodIndicator(
                  '🤩 Excited',
                  excitedCount,
                  AppColors.peachDark,
                  context.palette.peachTint,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _moodIndicator(
                  '😴 Tired',
                  tiredCount,
                  AppColors.lavenderDark,
                  context.palette.lavenderTint,
                ),
              ),
            ],
          ),
          if (demoSummary) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  'Overall Participation Rate',
                  style: AppTextStyles.caption(),
                ),
                Text(
                  '94% Active Engagement',
                  style: AppTextStyles.dashboardLabel(
                    fontSize: 12,
                    color: context.palette.mint,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: 0.94,
                minHeight: 7,
                backgroundColor: context.palette.background,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.mintGreenDark,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _moodIndicator(
    String label,
    int count,
    Color textColor,
    Color bgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: AppTextStyles.dashboardLabel(
              color: SmartNestPalette.active.accentFor(textColor),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$count times',
            style: AppTextStyles.dataLabel(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: SmartNestPalette.active.accentFor(textColor),
            ),
          ),
        ],
      ),
    );
  }

  // 5. Category Filter Chips
  Widget _buildCategoryFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((category) {
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SizedBox(
              height: 36,
              child: FilterChip(
                selected: isSelected,
                label: Text(category),
                showCheckmark: false,
                labelStyle: AppTextStyles.dashboardLabel(
                  color: isSelected ? Colors.white : context.palette.textPrimary,
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                backgroundColor: context.palette.card,
                selectedColor: AppColors.skyBlueDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.skyBlueDark
                        : context.palette.border,
                  ),
                ),
                onSelected: (_) => _onCategorySelected(category),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // 3. Activity Timeline / Empty State
  Widget _buildTimelineContent(List<ActivityModel> activities, bool isFuture) {
    if (isFuture) {
      return const AppEmptyState(
        title: 'Upcoming Day',
        message: 'Activities for this day are currently scheduled and will be logged live once the nursery session begins.',
        icon: Icons.event_available_rounded,
      );
    }

    if (activities.isEmpty) {
      return AppEmptyState(
        title: 'No Activities in "$_selectedCategory"',
        message: 'No activities were logged under this category for the selected day.',
        icon: Icons.filter_alt_off_rounded,
        actionLabel: 'Show All Categories',
        onAction: () => _onCategorySelected('All'),
      );
    }

    return Column(
      children: activities.asMap().entries.map((entry) {
        final index = entry.key;
        final activity = entry.value;
        final isLast = index == activities.length - 1;

        return _buildTimelineItem(activity, isLast);
      }).toList(),
    );
  }

  // Vertical timeline item with pastel accents
  Widget _buildTimelineItem(ActivityModel activity, bool isLast) {
    final catColor = _getCategoryColor(activity.category);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator column
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: catColor.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      activity.illustrationEmoji,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: context.palette.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Activity Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: CustomCard(
                padding: const EdgeInsets.all(16),
                borderColor: catColor.withValues(alpha: 0.35),
                onTap: () => _showActivityDetailSheet(activity),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusPill(
                          label: activity.category,
                          backgroundColor: catColor.withValues(alpha: 0.14),
                          textColor: catColor,
                          fontSize: 11,
                        ),
                        const Spacer(),
                        Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: context.palette.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          activity.time,
                          style: AppTextStyles.dataLabel(
                            color: context.palette.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      activity.title,
                      style: AppTextStyles.cardTitle(fontSize: 16),
                    ),
                    if (activity.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        activity.description,
                        style: AppTextStyles.body(
                          color: context.palette.textSecondary,
                          fontSize: 13,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (_activityPlace(activity).isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        _activityPlace(activity),
                        style: AppTextStyles.caption(),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (activity.participationStatus.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.palette.mintTint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Icon(
                                  Icons.stars_rounded,
                                  size: 12,
                                  color: SmartNestPalette.active.accentFor(
                                    AppColors.mintGreenDark,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  activity.participationStatus,
                                  style:
                                      AppTextStyles.caption(
                                        color: context.palette.mint,
                                      ).copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        Text(
                          'View Details'.tr(),
                          style: AppTextStyles.dashboardLabel(
                            color: context.palette.sky,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 10,
                          color: SmartNestPalette.active.accentFor(
                            AppColors.skyBlueDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Activity Details Bottom Sheet
  void _showActivityDetailSheet(ActivityModel activity) {
    final catColor = _getCategoryColor(activity.category);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      activity.illustrationEmoji,
                      style: const TextStyle(fontSize: 26),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        style: AppTextStyles.cardTitle(fontSize: 19),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${activity.startTime} – ${activity.endTime} (${activity.durationMinutes} mins) • ${activity.category}',
                        style: AppTextStyles.dataLabel(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_activityPlace(activity).isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_activityPlace(activity), style: AppTextStyles.caption()),
            ],
            const SizedBox(height: 18),
            if (activity.description.trim().isNotEmpty) ...[
              Text(
                'Activity Description'.tr(),
                style: AppTextStyles.dashboardLabel(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                activity.description,
                style: AppTextStyles.body(fontSize: 13.5),
              ),
              const SizedBox(height: 14),
            ],
            if (activity.learningObjective.trim().isNotEmpty) ...[
              Text(
                'Learning Objective',
                style: AppTextStyles.dashboardLabel(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                activity.learningObjective,
                style: AppTextStyles.body(
                  color: context.palette.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (activity.skillsPracticed.isNotEmpty) ...[
              Text(
                'Skills Practiced',
                style: AppTextStyles.dashboardLabel(fontSize: 14),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: activity.skillsPracticed.map((skill) {
                  return StatusPill(
                    label: skill,
                    backgroundColor: context.palette.skyTint,
                    textColor: SmartNestPalette.active.accentFor(
                      AppColors.skyBlueDark,
                    ),
                    icon: Icons.check_circle_outline_rounded,
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
            ],
            if (activity.teacherNotes.trim().isNotEmpty) ...[
              Text(
                'Teacher Observation',
                style: AppTextStyles.dashboardLabel(fontSize: 14),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.palette.mintTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.secondaryMintGreen),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.format_quote_rounded,
                      color: SmartNestPalette.active.accentFor(
                        AppColors.mintGreenDark,
                      ),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        activity.teacherNotes,
                        style: AppTextStyles.body(fontSize: 13)
                            .copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Close Details'.tr(), style: AppTextStyles.button()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _activityPlace(ActivityModel activity) {
    final classroom = parentActivityClassroom(activity);
    final teacher = parentActivityTeacher(activity);
    if (classroom.isEmpty && teacher.isEmpty) return '';
    if (classroom.isEmpty) return teacher;
    if (teacher.isEmpty) return classroom;
    return '$classroom • $teacher';
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Learning':
        return AppColors.skyBlueDark;
      case 'Creative':
        return AppColors.peachDark;
      case 'Physical':
        return AppColors.mintGreenDark;
      case 'Social':
        return AppColors.lavenderDark;
      case 'Rest':
        return AppColors.yellowDark;
      default:
        return AppColors.skyBlueDark;
    }
  }
}

/// Custom painter for playful preschool doodles (clouds, stars, books, toys) in header
class _HeaderPlayfulDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sunPaint = Paint()
      ..color = const Color(0xFFFFE082).withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;

    final cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    // Small cloud
    canvas.drawCircle(Offset(size.width - 40, 22), 14, cloudPaint);
    canvas.drawCircle(Offset(size.width - 26, 20), 16, cloudPaint);
    canvas.drawCircle(Offset(size.width - 14, 24), 12, cloudPaint);

    // Subtle sun in top left corner
    canvas.drawCircle(const Offset(20, -5), 24, sunPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
