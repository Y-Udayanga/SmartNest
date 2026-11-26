import 'package:flutter/material.dart';

import '../../../../core/widgets/parent_page_scroll_view.dart';

import 'package:intl/intl.dart';

import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/meals/firestore_parent_meal_gateway.dart';
import '../../data/meals/parent_meal_codec.dart';
import '../../data/meals/parent_meal_controller.dart';
import '../../data/meals/parent_meal_snapshot.dart';
import '../../data/repositories/firebase_parent_repository.dart';
import '../../data/sources/firebase_parent_auth_session.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/meal_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models/user_role.dart';

import '../../../../core/localization/app_strings.dart';
class MealsNutritionOverviewScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final ParentMealController? meals;

  const MealsNutritionOverviewScreen({
    super.key,
    this.showAppBarBackButton = true,
    this.meals,
  });

  @override
  State<MealsNutritionOverviewScreen> createState() =>
      _MealsNutritionOverviewScreenState();
}

class _MealsNutritionOverviewScreenState
    extends State<MealsNutritionOverviewScreen>
    with SingleTickerProviderStateMixin, ParentChildViewSync {
  late DateTime _selectedDate;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  ParentMealController? _ownedMeals;

  ParentMealController? get _meals => widget.meals ?? _ownedMeals;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _ownedMeals?.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindMeals();
  }

  @override
  void onParentChildChanged() {
    _bindMeals();
    super.onParentChildChanged();
  }

  void _bindMeals() {
    if (!mounted) return;
    final subject =
        ParentChildScope.readOf(context)?.dashboardSubject ??
        ParentChildSessionBinding.attached?.dashboardSubject;
    final injected = widget.meals;
    if (injected != null) {
      injected.watchMeals(subject, _selectedDate);
      return;
    }
    if (!ParentModuleEnvironment.instance.attachFirestore) return;
    final repository =
        ParentChildScope.readOf(context) ?? ParentChildSessionBinding.attached;
    if (repository is! FirebaseParentRepository) return;
    _ownedMeals ??= ParentMealController(
      gateway: FirestoreParentMealGateway(),
      authSession: FirebaseParentAuthSession(),
    );
    _ownedMeals!.watchMeals(repository.dashboardSubject, _selectedDate);
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
    _animController.reset();
    _animController.forward();
    _bindMeals();
  }

  void _openChildSwitcher(BuildContext context) {
    ParentChildSelection.openSwitcher(
      context,
      onChanged: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meals = _meals;
    if (meals == null) return _buildReady(context, null);
    return AnimatedBuilder(
      animation: meals,
      builder: (context, _) => _buildLive(context, meals.snapshot),
    );
  }

  Widget _buildLive(BuildContext context, ParentMealSnapshot snapshot) {
    if (snapshot.isLoading) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppLoadingIndicator(
          key: Key('parent_meals_loading'),
          message: 'Loading meals',
        ),
      );
    }
    if (snapshot.isPermissionDenied) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppErrorState(
          key: const Key('parent_meals_denied'),
          title: 'Meals unavailable',
          message: snapshot.message,
        ),
      );
    }
    if (snapshot.isFailure) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppErrorState(
          key: const Key('parent_meals_failure'),
          title: 'Meals unavailable',
          message: snapshot.message,
          onRetry: _bindMeals,
        ),
      );
    }
    return _buildReady(context, snapshot);
  }

  Widget _buildReady(BuildContext context, ParentMealSnapshot? live) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (live == null && demo == null) {
      return const ParentLiveDisconnected(
        gateKey: 'parent_meals_disconnected',
        title: 'Meals are not connected',
      );
    }
    final child = ParentChildSelection.childOf(context);
    final liveMeals = live?.meals ?? const <ParentMealLog>[];
    final meals = live == null
        ? demo!.getMealsForDate(_selectedDate, child.id)
        : liveMeals.map((meal) => meal.record).toList();
    final nutritionSummary = live == null
        ? demo!.getDailyNutritionSummary(_selectedDate, child.id)
        : parentPublishedMealSummary(
            date: _selectedDate,
            childId: child.id,
            meals: liveMeals,
          );
    final repository =
        ParentChildScope.readOf(context) ?? ParentChildSessionBinding.attached;
    final dietaryProfile = live == null
        ? demo!.getDietaryProfile(child.id)
        : parentDietFromProfile(repository?.selectedStudentProfile);
    final publishedNote = live == null
        ? null
        : parentPublishedMealNote(
            meals: liveMeals,
            teacherName: child.teacherName,
            date: _selectedDate,
          );
    final teacherObservation = live == null
        ? demo!.getTeacherMealObservation(_selectedDate, child.id)
        : publishedNote ??
              TeacherMealObservation(
                teacherName: child.teacherName,
                teacherAvatarEmoji: child.avatarEmoji,
                teacherRole: 'Published meal note',
                date: _selectedDate,
                comment: 'No meal note has been published for this day.',
              );
    final homeTips = live == null
        ? demo!.getHomeNutritionTips()
        : const <HomeNutritionTip>[];

    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: l10n?.mealsAndDiet ?? 'Meals & Nutrition',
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
              // 1. Illustrated Header
              _buildIllustratedHeader(context, child),

              const SizedBox(height: 18),

              // 4. Weekly Date Navigation Bar
              _buildWeekdaySelector(),

              const SizedBox(height: 20),

              // 5. Nutrition & Variety Overview Section
              _buildNutritionOverviewSection(nutritionSummary),

              const SizedBox(height: 20),

              // 2. Daily Meals Log (4 meal cards)
              _buildDailyMealsSection(
                meals,
                child.name,
                showPhotoState: live != null,
              ),

              const SizedBox(height: 18),

              // 3. Meal Consumption Tracking Legend
              _buildConsumptionLegendCard(),

              const SizedBox(height: 20),

              // 6. Dietary Information Card (Allergies & Preferences)
              _buildDietaryInformationCard(dietaryProfile),

              const SizedBox(height: 20),

              // 7. Teacher Meal Notes Card
              _buildTeacherNotesCard(teacherObservation),

              const SizedBox(height: 20),

              // 8. SmartNest Home Tips (AI-inspired general preschool tips)
              _buildHomeTipsCard(homeTips),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. ILLUSTRATED SCREEN HEADER
  // ===========================================================================
  Widget _buildIllustratedHeader(BuildContext context, ChildModel child) {
    final formattedDate = DateFormat('EEEE, MMM d').format(_selectedDate);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFFFF3E6), // Soft peach
            Color(0xFFFFF9E6), // Soft yellow
            Color(0xFFFFF9F2), // Background cream
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.accentPeach.withValues(alpha: 0.5),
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
            // Playful food-themed doodles CustomPainter
            Positioned.fill(
              child: CustomPaint(painter: _FoodHeaderDoodlePainter()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (widget.showAppBarBackButton ||
                          Navigator.canPop(context)) ...[
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: context.palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Meals & Nutrition'.tr(),
                              style: AppTextStyles.screenTitle(fontSize: 22),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Little bites, big growth! 🍎',
                              style: AppTextStyles.caption(
                                color: context.palette.peach,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      // Child Avatar with switch trigger
                      Tooltip(
                        message: 'Switch Child Profile',
                        child: InkWell(
                          onTap: () => _openChildSwitcher(context),
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.accentPeach,
                                width: 2,
                              ),
                            ),
                            child: ChildAvatar(
                              emoji: child.avatarEmoji,
                              radius: 20,
                              isPresent: true,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Child name and selected date pill
                  InkWell(
                    onTap: () => _openChildSwitcher(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.card.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: context.palette.border.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            Icons.restaurant_rounded,
                            size: 15,
                            color: SmartNestPalette.active.accentFor(
                              AppColors.yellowDark,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            child.name,
                            style: AppTextStyles.badge(
                              color: context.palette.textPrimary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '• $formattedDate',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 14,
                            color: SmartNestPalette.active.accentFor(
                              AppColors.peachDark,
                            ),
                          ),
                        ],
                      ),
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

  // ===========================================================================
  // 4. WEEKLY MEAL CALENDAR (DATE SELECTOR)
  // ===========================================================================
  Widget _buildWeekdaySelector() {
    final now = DateTime.now();
    // Weekdays of current week: 4 days past, today, and tomorrow
    final days = List.generate(6, (index) {
      final offset = index - 4; // -4, -3, -2, -1, 0, 1
      return DateTime(now.year, now.month, now.day).add(Duration(days: offset));
    });

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: days.map((date) {
          final isSelected =
              date.year == _selectedDate.year &&
              date.month == _selectedDate.month &&
              date.day == _selectedDate.day;

          final isToday =
              date.year == now.year &&
              date.month == now.month &&
              date.day == now.day;

          final isFuture = date.isAfter(DateTime(now.year, now.month, now.day));

          final dayName = DateFormat('EEE').format(date);
          final dayNum = DateFormat('d').format(date);

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              key: ValueKey('day_selector_${date.day}'),
              onTap: () => _onDateSelected(date),
              borderRadius: BorderRadius.circular(18),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 62,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.peachDark
                      : (isToday
                            ? context.palette.peachTint
                            : context.palette.card),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.peachDark
                        : (isToday
                              ? AppColors.accentPeach
                              : context.palette.border),
                    width: isSelected ? 1.8 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? AppColors.peachDark.withValues(alpha: 0.25)
                          : Colors.black.withValues(alpha: 0.03),
                      blurRadius: isSelected ? 8 : 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      dayName,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : (isFuture
                                  ? context.palette.textMuted
                                  : context.palette.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dayNum,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? Colors.white
                            : (isToday
                                  ? AppColors.peachDark
                                  : Colors.transparent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ===========================================================================
  // 5. NUTRITION & VARIETY OVERVIEW SECTION
  // ===========================================================================
  Widget _buildNutritionOverviewSection(DailyNutritionSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Nutrition & Variety', style: AppTextStyles.sectionHeading()),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.palette.peachTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${summary.mealsCount} Meals Tracked',
                style: AppTextStyles.badge(color: context.palette.peach),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Water Intake Card
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.palette.surfaceFor(const Color(0xFFE1F5FE)),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: SmartNestPalette.active.accentFor(
                      const Color(0xFF81D4FA),
                    ),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: context.palette.card,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.water_drop_rounded,
                            size: 16,
                            color: SmartNestPalette.active.accentFor(
                              Color(0xFF0288D1),
                            ),
                          ),
                        ),
                        Text(
                          'Recorded Fluid',
                          style: AppTextStyles.caption().copyWith(fontSize: 10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      summary.totalWaterMl > 0
                          ? '${summary.totalWaterMl} ml'
                          : 'Pending',
                      style: AppTextStyles.screenTitle(
                        color: context.palette.accentFor(
                          const Color(0xFF01579B),
                        ),
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary.totalWaterMl > 0
                          ? 'Water & Warm Milk'
                          : 'Awaiting logs',
                      style: AppTextStyles.caption(
                        color: context.palette.textPrimary,
                      ).copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Produce Variety Card
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.palette.surfaceFor(const Color(0xFFE8F5E9)),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFA5D6A7),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: context.palette.card,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.eco_rounded,
                            size: 16,
                            color: SmartNestPalette.active.accentFor(
                              Color(0xFF2E7D32),
                            ),
                          ),
                        ),
                        Text(
                          'Daily Produce',
                          style: AppTextStyles.caption().copyWith(fontSize: 10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${summary.fruitsAndVegetables.length} Varieties',
                      style: AppTextStyles.screenTitle(
                        color: context.palette.accentFor(
                          const Color(0xFF1B5E20),
                        ),
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Fruits & Vegetables',
                      style: AppTextStyles.caption(
                        color: context.palette.textPrimary,
                      ).copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Food Groups Offered
        CustomCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.grid_view_rounded,
                    size: 16,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.yellowDark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Meal-Group Diversity Offered',
                    style: AppTextStyles.cardTitle().copyWith(fontSize: 13.5),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: summary.foodGroupsOffered.map((group) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.yellowTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.softYellow),
                    ),
                    child: Text(
                      '• $group',
                      style: AppTextStyles.caption(
                        color: context.palette.yellow,
                      ).copyWith(fontWeight: FontWeight.w700, fontSize: 11.5),
                    ),
                  );
                }).toList(),
              ),
              if (summary.fruitsAndVegetables.isNotEmpty) ...[
                const SizedBox(height: 10),
                Divider(height: 1, color: context.palette.border),
                const SizedBox(height: 10),
                Text(
                  'Fresh Produce Included:',
                  style: AppTextStyles.caption().copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: summary.fruitsAndVegetables.map((item) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.mintTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.secondaryMintGreen),
                      ),
                      child: Text(
                        '🌿 $item',
                        style: AppTextStyles.caption(
                          color: context.palette.mint,
                        ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 2. DAILY MEAL OVERVIEW (4 MEAL CARDS)
  // ===========================================================================
  Widget _buildDailyMealsSection(
    List<MealRecord> meals,
    String childName, {
    bool showPhotoState = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Daily Meal Log', style: AppTextStyles.sectionHeading()),
            Text(
              DateFormat('MMMM d').format(_selectedDate),
              style: AppTextStyles.caption().copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        FadeTransition(
          opacity: _fadeAnimation,
          child: meals.isEmpty
              ? _buildEmptyMealState()
              : Column(
                  children: meals.map((meal) {
                    return _buildMealCard(meal, showPhotoState: showPhotoState);
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildMealCard(MealRecord meal, {bool showPhotoState = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: CustomCard(
        padding: const EdgeInsets.all(16),
        borderColor: meal.consumptionBorderColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Meal Type Header & Time Pill
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: meal.consumptionBgColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: meal.consumptionBorderColor,
                      width: 1.2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      meal.illustrationEmoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.mealName,
                        style: AppTextStyles.cardTitle(fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: context.palette.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            meal.time,
                            style: AppTextStyles.caption().copyWith(
                              fontSize: 11.5,
                            ),
                          ),
                          if (meal.waterIntakeMl > 0) ...[
                            const SizedBox(width: 8),
                            Text(
                              '• ${meal.waterIntakeMl}ml water',
                              style:
                                  AppTextStyles.caption(
                                    color: context.palette.sky,
                                  ).copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                // Consumption status pill
                StatusPill(
                  label: meal.consumptionLabel,
                  backgroundColor: meal.consumptionBgColor,
                  textColor: meal.consumptionColor,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Food description
            if (meal.foodDescription.isNotEmpty) ...[
              Text(
                meal.foodDescription,
                style: AppTextStyles.caption(color: context.palette.textPrimary)
                    .copyWith(height: 1.35, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
            ],

            if (showPhotoState) ...[
              _buildPhotoState(meal),
              const SizedBox(height: 8),
            ],

            // Menu Items Chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: meal.foodItems.map((item) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceFor(const Color(0xFFFAFAFA)),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Text(
                    item,
                    style: AppTextStyles.caption(
                      color: context.palette.textPrimary,
                    ).copyWith(fontWeight: FontWeight.w600, fontSize: 11.5),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 12),
            Divider(height: 1, color: context.palette.border),
            const SizedBox(height: 10),

            // Teacher consumption record
            Row(
              children: [
                Icon(
                  meal.consumptionIcon,
                  size: 16,
                  color: meal.consumptionColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    meal.consumptionDescription,
                    style: AppTextStyles.caption(color: meal.consumptionColor)
                        .copyWith(fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ),
              ],
            ),

            // Optional teacher note
            if (meal.teacherNote != null && meal.teacherNote!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 14,
                      color: context.palette.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Teacher note: ${meal.teacherNote}',
                        style: AppTextStyles.caption(
                          color: context.palette.textPrimary,
                        ).copyWith(fontSize: 11.5, fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoState(MealRecord meal) {
    final image = meal.imageReference;
    if (image == null || image.isEmpty) {
      return Text(
        'No meal photo',
        key: const Key('parent_meal_no_image'),
        style: AppTextStyles.caption(),
      );
    }
    return Row(
      key: const Key('parent_meal_image'),
      children: [
        Icon(
          Icons.image_outlined,
          size: 16,
          color: context.palette.textSecondary,
        ),
        const SizedBox(width: 6),
        Text(
          'Meal photo',
          style: AppTextStyles.caption().copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildEmptyMealState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.peachTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.soup_kitchen_rounded,
              size: 32,
              color: SmartNestPalette.active.accentFor(AppColors.peachDark),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No Meals Logged for this Date',
            style: AppTextStyles.cardTitle().copyWith(fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Preschool is in recess or meal schedules are not recorded for weekends.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. MEAL CONSUMPTION TRACKING LEGEND
  // ===========================================================================
  Widget _buildConsumptionLegendCard() {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.legend_toggle_rounded,
                size: 16,
                color: context.palette.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Meal Consumption Indicators',
                style: AppTextStyles.cardTitle().copyWith(fontSize: 13.5),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ConsumptionLegendPill(
                label: 'All (100%)',
                color: SmartNestPalette.active.accentFor(Color(0xFF2E7D32)),
                bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFE8F5E9)),
                icon: Icons.check_circle_rounded,
              ),
              _ConsumptionLegendPill(
                label: 'Most (~75%)',
                color: SmartNestPalette.active.accentFor(Color(0xFF0288D1)),
                bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFE1F5FE)),
                icon: Icons.thumb_up_alt_rounded,
              ),
              _ConsumptionLegendPill(
                label: 'Some (~50%)',
                color: SmartNestPalette.active.accentFor(Color(0xFFE65100)),
                bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFFFF3E0)),
                icon: Icons.pie_chart_rounded,
              ),
              _ConsumptionLegendPill(
                label: 'None (0%)',
                color: SmartNestPalette.active.accentFor(Color(0xFFD32F2F)),
                bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFFFEBEE)),
                icon: Icons.remove_circle_outline_rounded,
              ),
              _ConsumptionLegendPill(
                label: 'Not Recorded',
                color: SmartNestPalette.active.accentFor(Color(0xFF757575)),
                bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFF5F5F5)),
                icon: Icons.schedule_rounded,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Note: Broad indicators reflect teacher meal enjoyment observations, not clinical intake.',
            style: AppTextStyles.caption(color: context.palette.textSecondary)
                .copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 6. DIETARY INFORMATION CARD (ALLERGIES & PREFERENCES)
  // ===========================================================================
  Widget _buildDietaryInformationCard(DietaryProfile profile) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      borderColor: SmartNestPalette.active.accentFor(const Color(0xFFFFCC80)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.surfaceFor(Color(0xFFFFF3E0)),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: SmartNestPalette.active.accentFor(Color(0xFFE65100)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dietary Information & Safety',
                      style: AppTextStyles.cardTitle(fontSize: 15),
                    ),
                    Text(
                      'Parent-recorded profile details for preschool guidance',
                      style: AppTextStyles.caption().copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Reported Allergies
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 20,
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: SmartNestPalette.active.accentFor(const Color(0xFFD32F2F)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reported Allergies:',
                      style: AppTextStyles.caption(
                        color: SmartNestPalette.active.accentFor(
                          const Color(0xFFB71C1C),
                        ),
                      ).copyWith(fontWeight: FontWeight.w700, fontSize: 11.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.allergies.join(', '),
                      style: AppTextStyles.caption(
                        color: SmartNestPalette.active.accentFor(
                          const Color(0xFFB71C1C),
                        ),
                      ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Dietary Restrictions
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 20,
                child: Icon(
                  Icons.check_box_outlined,
                  size: 18,
                  color: SmartNestPalette.active.accentFor(
                    AppColors.mintGreenDark,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dietary Restrictions:'.tr(),
                      style: AppTextStyles.caption().copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.dietaryRestrictions.join(' • '),
                      style: AppTextStyles.caption(
                        color: context.palette.textPrimary,
                      ).copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Food Preferences
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 20,
                child: Icon(
                  Icons.favorite_border_rounded,
                  size: 18,
                  color: SmartNestPalette.active.accentFor(AppColors.peachDark),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Food Preferences & Habits:',
                      style: AppTextStyles.caption().copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.foodPreferences.join(' • '),
                      style: AppTextStyles.caption(
                        color: context.palette.textPrimary,
                      ).copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Text(
            '⚠️ For acute medical changes or medication, please speak directly with the nursery admin.',
            style: AppTextStyles.caption(color: context.palette.textSecondary)
                .copyWith(fontSize: 10.5, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 7. TEACHER MEAL NOTES CARD
  // ===========================================================================
  Widget _buildTeacherNotesCard(TeacherMealObservation observation) {
    final formattedDate = DateFormat('EEE, MMM d').format(observation.date);

    return CustomCard(
      padding: const EdgeInsets.all(16),
      gradient: LinearGradient(
        colors: context.palette.surfaceColors(const [
          Color(0xFFEFFBEF), // Mint soft
          Color(0xFFFFF9F2), // Cream
        ]),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    observation.teacherAvatarEmoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      observation.teacherName,
                      style: AppTextStyles.cardTitle(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${observation.teacherRole} • $formattedDate',
                      style: AppTextStyles.caption().copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.card.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.border),
            ),
            child: Text(
              '"${observation.comment}"',
              style: AppTextStyles.caption(color: context.palette.textPrimary)
                  .copyWith(
                    fontSize: 12.5,
                    height: 1.4,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 8. SMARTNEST HOME TIPS (AI-INSPIRED GENERAL PRESCHOOL TIPS)
  // ===========================================================================
  Widget _buildHomeTipsCard(List<HomeNutritionTip> tips) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      gradient: LinearGradient(
        colors: context.palette.surfaceColors(const [
          Color(0xFFF3E5F5), // Lavender soft
          Color(0xFFFFF3E6), // Peach soft
        ]),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lightbulb_rounded,
                      size: 16,
                      color: SmartNestPalette.active.accentFor(
                        AppColors.lavenderDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'SmartNest Home Tips',
                    style: AppTextStyles.cardTitle(fontSize: 15),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Preschool Wellness',
                  style: AppTextStyles.badge(color: context.palette.lavender)
                      .copyWith(fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          ...tips.map((tip) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.palette.card.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tip.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tip.title,
                            style: AppTextStyles.cardTitle(fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tip.description,
                            style: AppTextStyles.caption(
                              color: context.palette.textPrimary,
                            ).copyWith(fontSize: 11.5, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 6),
          Text(
            'General demonstration ideas for young families. Not medical or individualized nutrition advice.',
            style: AppTextStyles.caption(color: context.palette.textSecondary)
                .copyWith(fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// HELPER WIDGETS & PAINTERS
// =============================================================================
class _ConsumptionLegendPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData icon;

  const _ConsumptionLegendPill({
    required this.label,
    required this.color,
    required this.bgColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: SmartNestPalette.active.surfaceFor(bgColor),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Doodles for meal header: bowl, apple, carrot, fork, star
class _FoodHeaderDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = const Color(0xFFFFB74D).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final fillPaint = Paint()
      ..color = const Color(0xFFFFE082).withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    // Mini cute bowl doodle at top right
    final bowlPath = Path();
    bowlPath.moveTo(size.width - 65, 24);
    bowlPath.quadraticBezierTo(size.width - 45, 42, size.width - 25, 24);
    bowlPath.close();
    canvas.drawPath(bowlPath, fillPaint);
    canvas.drawPath(bowlPath, strokePaint);

    // Decorative fork doodle
    canvas.drawLine(
      Offset(size.width - 45, 12),
      Offset(size.width - 45, 22),
      strokePaint,
    );

    // Mini circle citrus doodle at bottom right
    canvas.drawCircle(
      Offset(size.width - 40, size.height - 20),
      12,
      strokePaint..color = const Color(0xFF81C784).withValues(alpha: 0.2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
