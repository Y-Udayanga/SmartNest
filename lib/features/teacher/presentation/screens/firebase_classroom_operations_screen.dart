import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_dark_tokens.dart';
import '../../../../core/widgets/design_system/design_system.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/classroom_activity_model.dart';
import '../../../../data/models/meal_model.dart';
import '../../data/firebase_classroom_operations.dart';
import '../../data/firebase_daily_activity_repository.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class FirebaseClassroomOperationsScreen extends StatefulWidget {
  const FirebaseClassroomOperationsScreen({
    super.key,
    required this.repository,
    required this.classId,
    required this.classroomName,
    required this.students,
    required this.onBack,
    this.showAppBarBackButton = true,
    this.openDailyActivity,
  });

  final ClassroomOperations repository;
  final String classId;
  final String classroomName;
  final List<ChildModel> students;
  final VoidCallback onBack;
  final bool showAppBarBackButton;
  final Future<void> Function(BuildContext context, String id)?
  openDailyActivity;

  @override
  State<FirebaseClassroomOperationsScreen> createState() =>
      _ClassroomOperationsState();
}

String _error(Object error) => switch (error) {
  FirebaseException(:final message) =>
    message ?? 'Could not update this record.',
  FormatException(:final message) => message,
  _ => 'Could not update this record. Try again.',
};

DateTime _nurseryToday() {
  final now = dailyActivityWallTime(DateTime.now());
  return DateTime(now.year, now.month, now.day);
}

class _ClassroomOperationsState
    extends State<FirebaseClassroomOperationsScreen> {
  late final _plans = widget.repository.watchPlans();
  late String? _studentId = widget.students.firstOrNull?.id;
  DateTime _date = _nurseryToday();
  Future<List<ClassroomMeal>>? _meals;
  bool _busy = false;
  int _tabIndex = 0;

  void _reloadMeals() {
    final student = _studentId;
    _meals = student == null
        ? null
        : widget.repository.loadMeals(student, _date);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_error(error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editPlan([ClassroomPlan? plan]) => _run(() async {
    final lessons = await widget.repository.loadLessons();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => _PlanEditor(
        classroomId: widget.classId,
        classroomName: widget.classroomName,
        repository: widget.repository,
        current: plan,
        lessons: lessons,
      ),
    );
  });

  Future<void> _openDaily(ClassroomPlan plan) => _run(() async {
    if (plan.dailyActivityId == null) {
      await widget.repository.recordActivity(plan);
    }
    if (mounted) {
      await widget.openDailyActivity?.call(
        context,
        plan.dailyActivityId ?? plan.plan.id,
      );
    }
  });

  Future<void> _cancel(ClassroomPlan plan) => _run(() async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text('Cancel activity plan?'),
        content: Text(plan.plan.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Back'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel Plan'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await widget.repository.cancelPlan(plan);
  });

  Future<void> _editMeal(MealType type, ClassroomMeal? meal) => _run(() async {
    final saved = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (_) => _MealEditor(
        studentId: _studentId!,
        date: _date,
        type: type,
        current: meal,
        repository: widget.repository,
      ),
    );
    if (saved == true && mounted) setState(_reloadMeals);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.palette.background,
    body: SafeArea(
      child: Column(
        children: [
          AppScaffoldHeader(
            title: widget.classroomName,
            subtitle: 'Classroom Operations',
            showBackButton: widget.showAppBarBackButton,
            onBack: widget.onBack,
          ),
          const SizedBox(height: AppSpacing.s8),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
            ),
            child: SegmentedChoice<int>(
              height: 44,
              options: const [
                SegmentedOption(
                  value: 0,
                  label: 'Classroom Plans',
                  icon: Icons.event_note_rounded,
                ),
                SegmentedOption(
                  value: 1,
                  label: 'Meals',
                  icon: Icons.restaurant_rounded,
                ),
              ],
              selectedValue: _tabIndex,
              onSelected: (idx) => setState(() => _tabIndex = idx),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: [
                _buildPlans(),
                _buildMeals(),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildPlans() => StreamBuilder<List<ClassroomPlan>>(
    stream: _plans,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: ErrorState(
            message: 'Unable to load classroom plans.',
            onRetry: () => setState(() {}),
          ),
        );
      }
      final plans = snapshot.data;
      if (plans == null) {
        return Center(child: CircularProgressIndicator(color: AppColorsDark.primary));
      }
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          AppPrimaryButton(
            onPressed: _busy ? null : () => _editPlan(),
            icon: const Icon(Icons.add_rounded, size: 20),
            text: 'Plan Activity',
          ),
          const SizedBox(height: AppSpacing.s16),
          if (plans.isEmpty)
            const EmptyState(
              icon: Icons.assignment_outlined,
              title: 'No classroom activities planned',
              hint: 'Tap "Plan Activity" above to create an activity for this classroom.',
            ),
          for (final entry in plans) _planCard(entry),
        ],
      );
    },
  );

  Widget _planCard(ClassroomPlan entry) {
    final plan = entry.plan;
    final planned = plan.status == PlannedActivityStatus.upcoming;
    final status = entry.dailyActivityId != null
        ? 'Daily record created'
        : planned
        ? 'Planned'
        : 'Cancelled';
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.title,
                  style: AppTypography.section(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              StatusChip(
                label: status,
                color: planned ? AppColorsDark.primary : AppColorsDark.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            '${classroomMealDate(plan.scheduledDate)} • ${plan.startTime}–${plan.endTime}',
            style: AppTypography.caption(color: AppColorsDark.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            plan.description,
            style: AppTypography.body(fontSize: 13),
          ),
          if (plan.preparationChecklist.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s8),
            Divider(height: 1, color: AppColorsDark.border),
            for (final item in plan.preparationChecklist)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColorsDark.primary,
                checkColor: AppColorsDark.textPrimary,
                title: Text(
                  item.label,
                  style: AppTypography.body(
                    fontSize: 13,
                    color: item.isCompleted ? AppColorsDark.textSecondary : AppColorsDark.textPrimary,
                  ),
                ),
                value: item.isCompleted,
                onChanged: !planned || _busy
                    ? null
                    : (value) => _run(
                        () => widget.repository.checkItem(entry, item, value!),
                      ),
              ),
          ],
          const SizedBox(height: AppSpacing.s8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (planned) ...[
                AppTextButton(
                  text: 'Edit',
                  onPressed: _busy ? null : () => _editPlan(entry),
                ),
                const SizedBox(width: AppSpacing.s8),
                AppTextButton(
                  text: 'Cancel Plan',
                  textColor: AppColorsDark.danger,
                  onPressed: _busy ? null : () => _cancel(entry),
                ),
              ],
              if (widget.openDailyActivity != null &&
                  (planned || entry.dailyActivityId != null)) ...[
                const SizedBox(width: AppSpacing.s8),
                AppSecondaryButton(
                  width: 160,
                  text: planned ? 'Create Daily Draft' : 'Open Daily Record',
                  onPressed: _busy ? null : () => _openDaily(entry),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMeals() {
    if (_studentId == null) {
      return const Center(
        child: EmptyState(
          icon: Icons.people_outline,
          title: 'No students enrolled',
          hint: 'Select or enroll students to view their meal logs.',
        ),
      );
    }
    if (_meals == null) _reloadMeals();
    final today = _nurseryToday();
    final isAtToday = _date.year == today.year &&
        _date.month == today.month &&
        _date.day == today.day;
    final isToday = isAtToday;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        // 1. Student Selector: StudentAvatarTile-style dropdown (avatar + name)
        AppDropdownField<String>(
          value: _studentId,
          label: 'Student',
          margin: EdgeInsets.zero,
          items: [
            for (final student in widget.students)
              DropdownMenuItem(
                value: student.id,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: AppColorsDark.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        student.name.isNotEmpty
                            ? student.name[0].toUpperCase()
                            : 'S',
                        style: AppTypography.caption(
                          fontWeight: FontWeight.w700,
                          color: AppColorsDark.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Flexible(
                      child: Text(
                        student.name,
                        style: AppTypography.body(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: _busy
              ? null
              : (value) => setState(() {
                  _studentId = value;
                  _reloadMeals();
                }),
        ),
        const SizedBox(height: AppSpacing.s12),

        // 2. Date Selector: Pill with left/right arrows, attendance screen style
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: AppColorsDark.surface,
            borderRadius: AppRadius.pillRadius,
            border: Border.all(color: AppColorsDark.border),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColorsDark.textPrimary,
                ),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _date = _date.subtract(const Duration(days: 1));
                        _reloadMeals();
                      }),
              ),
              Expanded(
                child: InkWell(
                  onTap: _busy
                      ? null
                      : () async {
                          final selected = await showDatePicker(
                            context: context,
                            useRootNavigator: false,
                            initialDate: _date,
                            firstDate: DateTime(1970),
                            lastDate: _nurseryToday(),
                          );
                          if (selected != null && mounted) {
                            setState(() {
                              _date = selected;
                              _reloadMeals();
                            });
                          }
                        },
                  borderRadius: AppRadius.pillRadius,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: AppColorsDark.primary,
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Text(
                        DateFormat('MMM d, y').format(_date),
                        style: AppTypography.body(fontWeight: FontWeight.w700),
                      ),
                      if (isToday) ...[
                        const SizedBox(width: AppSpacing.s8),
                        StatusChip.success(label: 'TODAY'),
                      ],
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                color: isAtToday
                    ? AppColorsDark.textDisabled
                    : AppColorsDark.textPrimary,
                onPressed: isAtToday || _busy
                    ? null
                    : () => setState(() {
                        _date = _date.add(const Duration(days: 1));
                        _reloadMeals();
                      }),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s16),

        // 3. Meals List & Progress Line
        FutureBuilder<List<ClassroomMeal>>(
          future: _meals,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(color: AppColorsDark.primary),
                ),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: ErrorState(
                  icon: Icons.cloud_off_rounded,
                  message: 'Unable to load meals. Check your connection.',
                  onRetry: () => setState(_reloadMeals),
                ),
              );
            }
            final meals = {
              for (final entry in snapshot.data ?? <ClassroomMeal>[])
                entry.meal.mealType: entry,
            };
            final recordedCount = meals.values.where((m) => m != null).length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // End-of-day progress line
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$recordedCount of 4 meals recorded',
                      style: AppTypography.caption(
                        fontWeight: FontWeight.w600,
                        color: AppColorsDark.textSecondary,
                      ),
                    ),
                    Text(
                      '${(recordedCount / 4 * 100).toInt()}%',
                      style: AppTypography.caption(
                        fontWeight: FontWeight.w700,
                        color: recordedCount == 4
                            ? AppColorsDark.success
                            : AppColorsDark.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: recordedCount / 4,
                    minHeight: 6,
                    backgroundColor: AppColorsDark.surfaceElevated,
                    valueColor: AlwaysStoppedAnimation(
                      recordedCount == 4
                          ? AppColorsDark.success
                          : AppColorsDark.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),

                // 4. Meal Cards (Breakfast, Morning Snack, Lunch, Afternoon Snack)
                for (final type in MealType.values) ...[
                  Builder(
                    builder: (context) {
                      final mealEntry = meals[type];
                      final (iconData, iconColor, iconBg) = _mealIconConfig(type);

                      return AppCard(
                        margin: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: InkWell(
                          onTap: _busy ? null : () => _editMeal(type, mealEntry),
                          borderRadius: AppRadius.cardRadius,
                          child: SizedBox(
                            height: 76,
                            child: Row(
                              children: [
                                // Rounded square icon
                                Container(
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: iconBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: iconColor.withValues(alpha: 0.25),
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Icon(
                                    iconData,
                                    color: iconColor,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.s12),

                                // Meal name + serving time
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _mealLabel(type),
                                        style: AppTypography.section(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        mealEntry != null
                                            ? (mealEntry.meal.time.isNotEmpty
                                                ? '${mealEntry.meal.time} • ${mealEntry.meal.consumptionLabel}'
                                                : mealEntry.meal.consumptionLabel)
                                            : 'No meal recorded',
                                        style: AppTypography.caption(
                                          color: mealEntry == null
                                              ? AppColorsDark.textDisabled
                                              : AppColorsDark.textSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.s8),

                                // StatusChip: "Not recorded" (grey), "Draft" (amber), "Published" (green)
                                if (mealEntry == null)
                                  const StatusChip(
                                    label: 'Not recorded',
                                    color: AppColorsDark.textDisabled,
                                  )
                                else if (!mealEntry.published)
                                  StatusChip.warning(label: 'Draft')
                                else
                                  StatusChip.success(label: 'Published'),

                                const SizedBox(width: AppSpacing.s8),

                                // Right icon (+ or edit)
                                Icon(
                                  mealEntry == null
                                      ? Icons.add_rounded
                                      : Icons.edit_outlined,
                                  size: 20,
                                  color: mealEntry == null
                                      ? AppColorsDark.primary
                                      : AppColorsDark.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

(IconData, Color, Color) _mealIconConfig(MealType type) => switch (type) {
  MealType.breakfast => (
    Icons.wb_sunny_rounded,
    AppColorsDark.warning,
    AppColorsDark.warning.withValues(alpha: 0.15),
  ),
  MealType.morningSnack => (
    Icons.apple_rounded,
    AppColorsDark.success,
    AppColorsDark.success.withValues(alpha: 0.15),
  ),
  MealType.lunch => (
    Icons.restaurant_rounded,
    AppColorsDark.primary,
    AppColorsDark.primary.withValues(alpha: 0.15),
  ),
  MealType.afternoonSnack => (
    Icons.cookie_rounded,
    const Color(0xFFDCC7FF),
    const Color(0xFFDCC7FF).withValues(alpha: 0.20),
  ),
};

String _mealLabel(MealType type) => switch (type) {
  MealType.breakfast => 'Breakfast',
  MealType.morningSnack => 'Morning Snack',
  MealType.lunch => 'Lunch',
  MealType.afternoonSnack => 'Afternoon Snack',
};

List<String> _lines(String text) => text
    .split('\n')
    .map((line) => line.trim())
    .where((line) => line.isNotEmpty)
    .toList();

Widget _buildSectionHeader(String title) {
  return Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s16, bottom: AppSpacing.s12),
    child: Row(
      children: [
        Text(
          title,
          style: AppTypography.section(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColorsDark.textPrimary,
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        const Expanded(
          child: Divider(
            color: AppColorsDark.border,
            thickness: 1.0,
            height: 1.0,
          ),
        ),
      ],
    ),
  );
}

class _PlanEditor extends StatefulWidget {
  const _PlanEditor({
    required this.classroomId,
    required this.classroomName,
    required this.repository,
    required this.current,
    required this.lessons,
  });
  final String classroomId;
  final String classroomName;
  final ClassroomOperations repository;
  final ClassroomPlan? current;
  final Map<String, String> lessons;

  @override
  State<_PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<_PlanEditor> {
  late final _plan = widget.current?.plan;
  late final _id = _plan?.id ?? widget.repository.newId();
  late final _title = TextEditingController(text: _plan?.title);
  late final _description = TextEditingController(text: _plan?.description);
  late final _materials = TextEditingController(text: _plan?.materialsRequired);
  late final _goals = TextEditingController(
    text: _plan?.learningObjectives.join('\n'),
  );
  late final _checklist = TextEditingController(
    text: _plan?.preparationChecklist.map((item) => item.label).join('\n'),
  );
  final _scrollController = ScrollController();
  final _itemIds = <String, String>{};
  late String? _lessonId = widget.lessons.containsKey(_plan?.lessonPlanId)
      ? _plan?.lessonPlanId
      : null;
  late String _category = _plan?.category ?? 'Learning';
  late DateTime _date = _plan?.scheduledDate ?? _nurseryToday();
  late TimeOfDay _start = _parseClock(_plan?.startTime ?? '09:00 AM');
  late TimeOfDay _end = _parseClock(_plan?.endTime ?? '09:45 AM');
  bool _saving = false;
  String? _failure;
  String? _titleError;
  String? _descriptionError;
  String? _timeError;
  String? _checklistError;

  TimeOfDay _parseClock(String time) =>
      TimeOfDay.fromDateTime(DateFormat('hh:mm a', 'en_US').parse(time));
  String _formatClock(TimeOfDay time) => DateFormat(
    'hh:mm a',
    'en_US',
  ).format(DateTime(2000, 1, 1, time.hour, time.minute));

  bool get _isValid {
    final duration =
        (_end.hour - _start.hour) * 60 + _end.minute - _start.minute;
    return _title.text.trim().isNotEmpty &&
        _description.text.trim().isNotEmpty &&
        duration > 0;
  }

  @override
  void initState() {
    super.initState();
    _title.addListener(_onFieldChanged);
    _description.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _title.removeListener(_onFieldChanged);
    _description.removeListener(_onFieldChanged);
    for (final controller in [
      _title,
      _description,
      _materials,
      _goals,
      _checklist,
    ]) {
      controller.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final labels = _lines(_checklist.text);
    final duration =
        (_end.hour - _start.hour) * 60 + _end.minute - _start.minute;

    if (_title.text.trim().isEmpty) {
      setState(() {
        _titleError = 'Please enter an activity title.';
      });
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      return;
    }
    if (_description.text.trim().isEmpty) {
      setState(() {
        _descriptionError = 'Please enter an activity description.';
      });
      _scrollController.animateTo(
        80,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      return;
    }
    if (duration <= 0) {
      setState(() {
        _timeError = 'End time must be after start time.';
      });
      _scrollController.animateTo(
        260,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      return;
    }
    if (labels.toSet().length != labels.length) {
      setState(() {
        _checklistError = 'Checklist items must be distinct.';
      });
      _scrollController.animateTo(
        500,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      return;
    }

    setState(() {
      _saving = true;
      _failure = null;
      _titleError = null;
      _descriptionError = null;
      _timeError = null;
      _checklistError = null;
    });

    final oldItems = {
      for (final item
          in _plan?.preparationChecklist ?? <ActivityChecklistItem>[])
        item.label: item,
    };
    try {
      await widget.repository.savePlan(
        PlannedClassroomActivity(
          id: _id,
          classroomId: widget.classroomId,
          classroomName: widget.classroomName,
          lessonPlanId: _lessonId,
          title: _title.text.trim(),
          description: _description.text.trim(),
          category: _category,
          scheduledDate: _date,
          startTime: _formatClock(_start),
          endTime: _formatClock(_end),
          durationMinutes: duration,
          learningObjectives: _lines(_goals.text),
          materialsRequired: _materials.text.trim(),
          preparationChecklist: [
            for (final label in labels)
              oldItems[label] ??
                  ActivityChecklistItem(
                    id: _itemIds.putIfAbsent(label, widget.repository.newId),
                    label: label,
                  ),
          ],
          createdAt: _plan?.createdAt ?? DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        widget.current?.revision ?? 0,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failure = _error(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: AppDialog(
        title: _plan == null ? 'Plan Activity' : 'Edit Activity Plan',
        onBack: _saving ? null : () => Navigator.pop(context),
        customActions: [
          AppTextButton(
            text: 'Back',
            onPressed: _saving ? null : () => Navigator.pop(context),
          ),
          const SizedBox(width: AppSpacing.s12),
          AppPrimaryButton(
            text: 'Save Plan',
            isLoading: _saving,
            onPressed: (_isValid && !_saving) ? _save : null,
          ),
        ],
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Error banner if failure
            if (_failure != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.s12),
                margin: const EdgeInsets.only(bottom: AppSpacing.s16),
                decoration: BoxDecoration(
                  color: AppColorsDark.danger.withValues(alpha: 0.15),
                  borderRadius: AppRadius.inputRadius,
                  border: Border.all(
                    color: AppColorsDark.danger.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColorsDark.danger,
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(
                        _failure!,
                        style: AppTypography.caption(
                          color: AppColorsDark.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // SECTION: Basics
            _buildSectionHeader('Basics'),

            // Activity Title
            AppTextField(
              controller: _title,
              label: 'Activity Title *',
              hintText: 'e.g. Exploring Shapes & Colors',
              maxLength: 120,
              errorText: _titleError,
              onChanged: (val) {
                if (_titleError != null && val.trim().isNotEmpty) {
                  setState(() => _titleError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.s16),

            // Description
            AppTextField(
              controller: _description,
              label: 'Description *',
              hintText:
                  'Recognize common shapes and colors through interactive play.',
              minLines: 3,
              maxLines: 5,
              maxLength: 2000,
              errorText: _descriptionError,
              onChanged: (val) {
                if (_descriptionError != null && val.trim().isNotEmpty) {
                  setState(() => _descriptionError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.s16),

            // Category Dropdown
            AppDropdownField<String>(
              value: _category,
              label: 'Category',
              margin: EdgeInsets.zero,
              items: [
                for (final label in [
                  'Learning',
                  'Creative Arts',
                  'Outdoor Play',
                  'Music',
                  'Storytelling',
                  'Physical Activity',
                  'Social Skills',
                  'Rest',
                ])
                  DropdownMenuItem(value: label, child: Text(label)),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _category = value!),
            ),
            const SizedBox(height: AppSpacing.s16),

            // Linked Lesson Dropdown
            AppDropdownField<String>(
              value: _lessonId ?? '',
              label: 'Linked Lesson',
              margin: EdgeInsets.zero,
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('No linked lesson'),
                ),
                for (final entry in widget.lessons.entries)
                  DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(
                        () => _lessonId = value == '' ? null : value,
                      ),
            ),

            // SECTION: Schedule
            _buildSectionHeader('Schedule'),

            // Date Tile (full width tappable tile)
            InkWell(
              onTap: _saving
                  ? null
                  : () async {
                      final date = await showDatePicker(
                        context: context,
                        useRootNavigator: false,
                        initialDate: _date,
                        firstDate: DateTime(1970),
                        lastDate: DateTime(9999, 12, 31),
                      );
                      if (date != null && mounted) {
                        setState(() => _date = date);
                      }
                    },
              borderRadius: AppRadius.inputRadius,
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16),
                decoration: BoxDecoration(
                  color: AppColorsDark.surface,
                  borderRadius: AppRadius.inputRadius,
                  border: Border.all(
                      color: AppColorsDark.border, width: 1.0),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 20,
                      color: AppColorsDark.primary,
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Scheduled Date'.tr(),
                          style: AppTypography.caption(
                            color: AppColorsDark.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          classroomMealDate(_date),
                          style: AppTypography.body(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColorsDark.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),

            // Start & End Tiles in a row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _saving
                        ? null
                        : () async {
                            final time = await showTimePicker(
                              context: context,
                              useRootNavigator: false,
                              initialTime: _start,
                            );
                            if (time == null || !mounted) return;
                            setState(() {
                              _start = time;
                              _timeError = null;
                            });
                          },
                    borderRadius: AppRadius.inputRadius,
                    child: Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12),
                      decoration: BoxDecoration(
                        color: AppColorsDark.surface,
                        borderRadius: AppRadius.inputRadius,
                        border: Border.all(
                          color: _timeError != null
                              ? AppColorsDark.danger
                              : AppColorsDark.border,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 18,
                            color: AppColorsDark.info,
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Start Time'.tr(),
                                  style: AppTypography.caption(
                                    color: AppColorsDark.textSecondary,
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  _formatClock(_start),
                                  style: AppTypography.body(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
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
                  ),
                ),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: InkWell(
                    onTap: _saving
                        ? null
                        : () async {
                            final time = await showTimePicker(
                              context: context,
                              useRootNavigator: false,
                              initialTime: _end,
                            );
                            if (time == null || !mounted) return;
                            setState(() {
                              _end = time;
                              _timeError = null;
                            });
                          },
                    borderRadius: AppRadius.inputRadius,
                    child: Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12),
                      decoration: BoxDecoration(
                        color: AppColorsDark.surface,
                        borderRadius: AppRadius.inputRadius,
                        border: Border.all(
                          color: _timeError != null
                              ? AppColorsDark.danger
                              : AppColorsDark.border,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 18,
                            color: AppColorsDark.warning,
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'End Time'.tr(),
                                  style: AppTypography.caption(
                                    color: AppColorsDark.textSecondary,
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  _formatClock(_end),
                                  style: AppTypography.body(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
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
                  ),
                ),
              ],
            ),
            if (_timeError != null) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 4),
                child: Text(
                  _timeError!,
                  style: AppTypography.caption(color: AppColorsDark.danger),
                ),
              ),
            ],

            // SECTION: Materials & Method
            _buildSectionHeader('Materials & Method'),

            // Learning Goals
            AppTextField(
              controller: _goals,
              label: 'Learning Goals (one per line)',
              hintText: 'e.g. Identify primary colors\nCount to 10',
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
            ),
            const SizedBox(height: AppSpacing.s16),

            // Materials
            AppTextField(
              controller: _materials,
              label: 'Materials',
              hintText: 'e.g. Felt cutouts, sorting baskets',
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
            ),
            const SizedBox(height: AppSpacing.s16),

            // Preparation Checklist
            AppTextField(
              controller: _checklist,
              label: 'Preparation Checklist (one per line)',
              hintText: 'e.g. Set up circle rug\nPrepare materials table',
              minLines: 3,
              maxLines: 5,
              maxLength: 4000,
              errorText: _checklistError,
              onChanged: (val) {
                if (_checklistError != null) {
                  setState(() => _checklistError = null);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MealEditor extends StatefulWidget {
  const _MealEditor({
    required this.studentId,
    required this.date,
    required this.type,
    required this.current,
    required this.repository,
  });
  final String studentId;
  final DateTime date;
  final MealType type;
  final ClassroomMeal? current;
  final ClassroomOperations repository;

  @override
  State<_MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends State<_MealEditor> {
  late final _meal = widget.current?.meal;
  late final _time = TextEditingController(text: _meal?.time ?? '08:30');
  late final _foods = TextEditingController(text: _meal?.foodItems.join('\n'));
  late final _private = TextEditingController(text: widget.current?.dietNotes);
  late final _parent = TextEditingController(text: _meal?.teacherNote);
  late var _consumption =
      _meal?.consumptionStatus ?? MealConsumptionStatus.notRecorded;
  bool _saving = false;
  String? _failure;
  String? _timeError;

  @override
  void dispose() {
    for (final controller in [_time, _foods, _private, _parent]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime() async {
    final parts = _time.text.trim().split(':');
    final initialHour = parts.length == 2 ? int.tryParse(parts[0]) ?? 8 : 8;
    final initialMinute = parts.length == 2 ? int.tryParse(parts[1]) ?? 30 : 30;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
    );

    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        _time.text = formatted;
        _timeError = null;
      });
    }
  }

  Future<void> _save(bool publish) async {
    final time = _time.text.trim();
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(time)) {
      setState(() {
        _timeError = 'Enter or select a valid serving time (HH:mm).';
        _failure = 'Please select a valid serving time.';
      });
      return;
    }
    if (publish && _consumption == MealConsumptionStatus.notRecorded) {
      setState(() {
        _failure = 'Please record consumption before publishing.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _failure = null;
      _timeError = null;
    });

    try {
      await widget.repository.saveMeal(
        MealRecord(
          id: _meal?.id ?? '',
          childId: widget.studentId,
          date: widget.date,
          mealType: widget.type,
          time: time,
          foodItems: _lines(_foods.text),
          consumptionStatus: _consumption,
          teacherNote: _parent.text.trim(),
        ),
        _private.text.trim(),
        publish,
        widget.current?.revision ?? 0,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failure = _error(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: AppDialog(
        title: _mealLabel(widget.type),
        onBack: _saving ? null : () => Navigator.pop(context),
        customActions: [
          AppTextButton(
            text: 'Back',
            onPressed: _saving ? null : () => Navigator.pop(context),
          ),
          const SizedBox(width: AppSpacing.s8),
          AppSecondaryButton(
            text: widget.current?.published == true
                ? 'Make Private'
                : 'Save Draft',
            isLoading: _saving,
            onPressed: _saving ? null : () => _save(false),
          ),
          const SizedBox(width: AppSpacing.s8),
          AppPrimaryButton(
            text: 'Publish',
            isLoading: _saving,
            onPressed: _saving ? null : () => _save(true),
          ),
        ],
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Error banner if failure
            if (_failure != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.s12),
                margin: const EdgeInsets.only(bottom: AppSpacing.s16),
                decoration: BoxDecoration(
                  color: AppColorsDark.danger.withValues(alpha: 0.15),
                  borderRadius: AppRadius.inputRadius,
                  border: Border.all(
                    color: AppColorsDark.danger.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColorsDark.danger,
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(
                        _failure!,
                        style: AppTypography.caption(
                          color: AppColorsDark.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Serving Time (Tappable time picker field with clock icon)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 6),
              child: Text(
                'Serving Time *',
                style: AppTypography.caption(
                  color: _timeError != null
                      ? AppColorsDark.danger
                      : AppColorsDark.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            InkWell(
              onTap: _saving ? null : _pickTime,
              borderRadius: AppRadius.inputRadius,
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColorsDark.surface,
                  borderRadius: AppRadius.inputRadius,
                  border: Border.all(
                    color: _timeError != null
                        ? AppColorsDark.danger
                        : AppColorsDark.border,
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 20,
                      color: AppColorsDark.info,
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Text(
                      _time.text.isNotEmpty ? _time.text : 'Select time',
                      style: AppTypography.body(fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColorsDark.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            if (_timeError != null) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 4),
                child: Text(
                  _timeError!,
                  style: AppTypography.caption(color: AppColorsDark.danger),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.s16),

            // Food served
            AppTextField(
              controller: _foods,
              label: 'Food served (one item per line)',
              hintText: 'e.g. Oatmeal with blueberries\nWarm milk',
              minLines: 3,
              maxLines: 5,
              maxLength: 2000,
            ),
            const SizedBox(height: AppSpacing.s16),

            // Observed Consumption Dropdown
            AppDropdownField<MealConsumptionStatus>(
              value: _consumption,
              label: 'Observed Consumption',
              margin: EdgeInsets.zero,
              items: [
                for (final status in MealConsumptionStatus.values)
                  DropdownMenuItem(
                    value: status,
                    child: Text(switch (status) {
                      MealConsumptionStatus.all => 'Ate All',
                      MealConsumptionStatus.most => 'Ate Most',
                      MealConsumptionStatus.some => 'Ate Some',
                      MealConsumptionStatus.none => 'Ate None',
                      MealConsumptionStatus.notRecorded => 'Not Recorded',
                    }),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _consumption = value!),
            ),
            const SizedBox(height: AppSpacing.s16),

            // Private Diet Notes (Lock icon, hint: 'Only teachers can see this')
            AppTextField(
              controller: _private,
              label: 'Private Diet Notes',
              hintText: 'Only teachers can see this',
              prefixIcon: const Icon(
                Icons.lock_outline_rounded,
                color: AppColorsDark.warning,
                size: 20,
              ),
              minLines: 3,
              maxLines: 5,
              maxLength: 2000,
            ),
            const SizedBox(height: AppSpacing.s16),

            // Note for Parents (Eye icon, hint: 'Visible to parents')
            AppTextField(
              controller: _parent,
              label: 'Note for Parents',
              hintText: 'Visible to parents',
              prefixIcon: const Icon(
                Icons.visibility_outlined,
                color: AppColorsDark.info,
                size: 20,
              ),
              minLines: 3,
              maxLines: 5,
              maxLength: 1000,
            ),
          ],
        ),
      ),
    );
  }
}
