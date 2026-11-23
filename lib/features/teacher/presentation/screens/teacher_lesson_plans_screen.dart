import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/classroom_model.dart';
import '../../../../data/models/lesson_plan_model.dart';
import '../../data/firebase_daily_activity_repository.dart';
import '../../data/firebase_teacher_lesson_plans.dart';
import '../../../../core/theme/smart_nest_palette.dart';

enum _LiveLessonAction { edit, duplicate, complete, cancel }

class TeacherLessonPlansScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final bool showAppBar;
  final LessonPlanDraftPrefill? draftPrefill;
  final TeacherLessonPlans? livePlans;
  final ClassroomModel? liveClassroom;
  final VoidCallback? onBack;

  const TeacherLessonPlansScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.showAppBar = true,
    this.draftPrefill,
    this.livePlans,
    this.liveClassroom,
    this.onBack,
  }) : assert((livePlans == null) == (liveClassroom == null));

  @override
  State<TeacherLessonPlansScreen> createState() =>
      _TeacherLessonPlansScreenState();
}

class _TeacherLessonPlansScreenState extends State<TeacherLessonPlansScreen>
    with SingleTickerProviderStateMixin {
  MockTeacherRepository get repo => MockTeacherRepository.instance;
  TeacherLessonPlans? get _live => widget.livePlans;
  StreamSubscription<List<TeacherLesson>>? _subscription;
  Map<String, TeacherLesson> _liveLessons = {};
  bool _loading = true;
  bool _loadFailed = false;
  bool _acting = false;
  late final bool _demo;
  DateTime get _today =>
      _demo ? DateTime.now() : dailyActivityWallTime(DateTime.now());

  List<ClassroomModel> get _classrooms => widget.liveClassroom == null
      ? repo.assignedClassrooms
      : [widget.liveClassroom!];

  List<LessonPlanModel> get _plans => _live == null
      ? repo.getLessonPlansForClassroom(_selectedClassroom.name)
      : [for (final lesson in _liveLessons.values) lesson.plan];

  late TabController _tabController;

  // Selected Classroom & Week
  late ClassroomModel _selectedClassroom;
  late DateTime _currentWeekMonday;
  late DateTime _selectedDay;

  // Filtering for All Lessons tab
  String _selectedCategoryFilter = 'All';
  String _selectedStatusFilter = 'All';
  final _searchController = TextEditingController();

  // Expanded cards set for expandable details
  final Set<String> _expandedPlanIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    const dataMode = String.fromEnvironment('SMARTNEST_DATA_MODE');
    _demo =
        _live == null &&
        !kReleaseMode &&
        dataMode != 'firebase' &&
        (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null);
    if (_demo) {
      repo.addListener(_onRepoUpdated);
    } else if (_live != null) {
      _watchPlans();
    }
    if (!_demo && _live == null) return;
    final assigned = _classrooms;
    _selectedClassroom = assigned.isNotEmpty
        ? assigned.first
        : repo.classrooms.first;

    final now = _today;
    _currentWeekMonday = now.subtract(
      Duration(days: now.weekday - DateTime.monday),
    );
    _selectedDay = DateTime(now.year, now.month, now.day);

    final draft = widget.draftPrefill;
    if (draft != null && _live == null) {
      final match = repo.classrooms.where(
        (room) => room.name == draft.classroomName,
      );
      if (match.isNotEmpty) {
        _selectedClassroom = match.first;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Review this lesson draft. Nothing is saved until you choose Save.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        _openLessonPlanFormSheet(
          aiSuggestedTitle: draft.title,
          aiSuggestedTheme: draft.theme,
          aiSuggestedObjective: draft.objective,
          aiSuggestedCategory: draft.category,
          aiSuggestedMaterials: draft.materials,
          aiSuggestedActivities: draft.activities,
          aiSuggestedNotes: draft.notes,
          aiSuggestedDuration: draft.durationMinutes,
          aiSuggestedStatus: LessonPlanStatus.draft,
        );
      });
    }
  }

  @override
  void dispose() {
    if (_demo) repo.removeListener(_onRepoUpdated);
    unawaited(_subscription?.cancel());
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onRepoUpdated() {
    if (mounted) setState(() {});
  }

  void _watchPlans() {
    unawaited(_subscription?.cancel());
    _loading = true;
    _loadFailed = false;
    _subscription = _live!.watch().listen(
      (lessons) {
        if (!mounted) return;
        setState(() {
          _liveLessons = {for (final lesson in lessons) lesson.plan.id: lesson};
          _loading = false;
          _loadFailed = false;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _liveLessons = {};
          _loading = false;
          _loadFailed = true;
        });
      },
    );
  }

  String _saveError(Object error) => switch (error) {
    FirebaseException(:final message) =>
      message ?? 'Could not update the lesson plan.',
    FormatException(:final message) => message,
    _ => 'Could not update the lesson plan. Please try again.',
  };

  void _changeWeek(int deltaWeeks) {
    setState(() {
      _currentWeekMonday = _currentWeekMonday.add(
        Duration(days: deltaWeeks * 7),
      );
      _selectedDay = _currentWeekMonday;
    });
  }

  void _resetToCurrentWeek() {
    final now = _today;
    setState(() {
      _currentWeekMonday = now.subtract(
        Duration(days: now.weekday - DateTime.monday),
      );
      _selectedDay = DateTime(now.year, now.month, now.day);
    });
  }

  List<DateTime> get _weekDays {
    return List.generate(
      5,
      (index) => _currentWeekMonday.add(Duration(days: index)),
    );
  }

  // -------------------------------------------------------------
  // LESSON MANAGEMENT MODAL (ADD / EDIT / TEMPLATE / AI SUGGESTION)
  // -------------------------------------------------------------
  void _openLessonPlanFormSheet({
    LessonPlanModel? existingPlan,
    LessonPlanTemplate? template,
    String? aiSuggestedTitle,
    String? aiSuggestedTheme,
    String? aiSuggestedObjective,
    String? aiSuggestedCategory,
    String? aiSuggestedMaterials,
    String? aiSuggestedActivities,
    String? aiSuggestedNotes,
    int? aiSuggestedDuration,
    LessonPlanStatus? aiSuggestedStatus,
  }) {
    final isEditing = existingPlan != null;
    final live = _live;
    final revision = _liveLessons[existingPlan?.id]?.revision ?? 0;
    final id = existingPlan?.id ?? live?.newId();
    final titleController = TextEditingController(
      text: existingPlan?.title ?? template?.title ?? aiSuggestedTitle ?? '',
    );
    final themeController = TextEditingController(
      text:
          existingPlan?.theme ??
          template?.theme ??
          aiSuggestedTheme ??
          'Preschool Play & Discovery',
    );
    final objectiveController = TextEditingController(
      text: existingPlan != null
          ? existingPlan.objectives.join('\n')
          : template != null
          ? template.objective
          : aiSuggestedObjective ?? 'Recognize common shapes and colors through interactive exploration.',
    );
    final materialsController = TextEditingController(
      text:
          existingPlan?.materials.join(', ') ??
          template?.materials.join(', ') ??
          aiSuggestedMaterials ??
          'Felt cutouts, sorting baskets',
    );
    final methodController = TextEditingController(
      text:
          existingPlan?.teachingMethod ??
          template?.teachingMethod ??
          'Interactive Circle & Guided Play',
    );
    final activitiesController = TextEditingController(
      text: existingPlan != null && existingPlan.stepActivities.isNotEmpty
          ? existingPlan.stepActivities.join('\n')
          : template != null
          ? template.stepActivities.join('\n')
          : aiSuggestedActivities ?? '1. Introduce concepts in circle\n2. Hands-on exploration\n3. Small group participation\n4. Closing recap',
    );
    final notesController = TextEditingController(
      text:
          existingPlan?.teacherNotes ??
          template?.teacherNotes ??
          aiSuggestedNotes ??
          '',
    );

    String selectedCategory =
        existingPlan?.category ??
        template?.category ??
        aiSuggestedCategory ??
        'Language';
    DateTime selectedDate = existingPlan?.date ?? _selectedDay;
    String startTime = existingPlan?.startTime ?? '09:00 AM';
    String endTime = existingPlan?.endTime ?? '09:45 AM';
    int durationMinutes =
        existingPlan?.estimatedDurationMinutes ??
        aiSuggestedDuration ??
        template?.durationMinutes ??
        45;
    LessonPlanStatus planStatus =
        existingPlan?.planStatus ??
        aiSuggestedStatus ??
        (live == null ? LessonPlanStatus.planned : LessonPlanStatus.draft);
    ClassroomModel formClassroom = _selectedClassroom;
    bool saving = false;
    String? formError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            // Check for potential schedule conflict
            final hasConflict =
                live == null &&
                repo.lessonPlans.any((p) {
                  if (existingPlan != null && p.id == existingPlan.id)
                    return false;
                  return p.classroomName == formClassroom.name &&
                      p.date.year == selectedDate.year &&
                      p.date.month == selectedDate.month &&
                      p.date.day == selectedDate.day &&
                      p.startTime == startTime;
                });
            Future<void> submit(
              LessonPlanStatus status, {
              required bool requireGoals,
            }) async {
              if (titleController.text.trim().isEmpty ||
                  (requireGoals && objectiveController.text.trim().isEmpty)) {
                setModalState(
                  () => formError = titleController.text.trim().isEmpty
                      ? 'Please enter a lesson title.'
                      : 'Please enter at least one learning objective.',
                );
                return;
              }
              setModalState(() {
                saving = true;
                formError = null;
              });
              try {
                await _saveLessonFromForm(
                  id: id,
                  revision: revision,
                  title: titleController.text.trim(),
                  classroom: formClassroom,
                  date: selectedDate,
                  startTime: startTime,
                  endTime: endTime,
                  category: selectedCategory,
                  theme: themeController.text.trim(),
                  objectiveText: objectiveController.text.trim(),
                  materialsText: materialsController.text.trim(),
                  method: methodController.text.trim(),
                  activitiesText: activitiesController.text.trim(),
                  duration: durationMinutes,
                  notes: notesController.text.trim(),
                  status: status,
                );
                if (modalCtx.mounted) Navigator.pop(modalCtx);
              } catch (error) {
                if (!modalCtx.mounted) return;
                setModalState(() {
                  saving = false;
                  formError = _saveError(error);
                });
              }
            }

            return Container(
              decoration:  BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(modalCtx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.palette.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sheet Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            isEditing
                                ? 'Edit Lesson Plan'
                                : 'Create Lesson Plan',
                            style: TeacherTextStyles.sectionHeading(
                              fontSize: 18,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (template != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.palette.skyTint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Template: ${template.templateName}',
                              style: TeacherTextStyles.caption(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.skyBlueDark,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Preschool curriculum planning for meaningful early childhood learning.',
                      style: TeacherTextStyles.caption(fontSize: 12),
                    ),
                    const SizedBox(height: 16),

                    // Conflict Warning Banner
                    if (hasConflict) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: context.palette.peachTint,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.peachDark),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 18,
                              color: AppColors.peachDark,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Schedule Warning: Another lesson is already scheduled at $startTime on this date. You may proceed if this is an intentional simultaneous learning center.',
                                style: TeacherTextStyles.caption(
                                  fontSize: 11,
                                  color: AppColors.peachDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Lesson Title
                    Text(
                      'Lesson Title *',
                      style: TeacherTextStyles.formLabel(),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Exploring Colors & Sponge Dabber Art',
                        filled: true,
                        fillColor: context.palette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:  BorderSide(
                            color: context.palette.border,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Classroom & Date Row
                    Row(
                      children: [
                        // Classroom Selector
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Classroom *',
                                style: TeacherTextStyles.formLabel(),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: context.palette.background,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: context.palette.border,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<ClassroomModel>(
                                    value: formClassroom,
                                    isExpanded: true,
                                    items: _classrooms.map((c) {
                                      return DropdownMenuItem<ClassroomModel>(
                                        value: c,
                                        child: Text(
                                          c.name,
                                          style: TeacherTextStyles.bodyText(
                                            fontSize: 13,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setModalState(
                                          () => formClassroom = val,
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Date Selector
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Date *',
                                style: TeacherTextStyles.formLabel(),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: modalCtx,
                                    useRootNavigator: false,
                                    initialDate: selectedDate,
                                    firstDate: live == null
                                        ? DateTime(2025)
                                        : DateTime(1970),
                                    lastDate: live == null
                                        ? DateTime(2027)
                                        : DateTime(9999, 12, 31),
                                  );
                                  if (picked != null && modalCtx.mounted) {
                                    setModalState(() => selectedDate = picked);
                                  }
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.palette.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: context.palette.border,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        DateFormat('MMM d, y')
                                            .format(selectedDate),
                                        style: TeacherTextStyles.bodyText(
                                          fontSize: 13,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.calendar_today_rounded,
                                        size: 15,
                                        color: AppColors.skyBlueDark,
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

                    const SizedBox(height: 14),

                    // Schedule Times & Duration
                    if (live != null)
                      Wrap(
                        spacing: 12,
                        children: [
                          for (final isStart in [true, false])
                            OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final format = DateFormat(
                                        'hh:mm a',
                                        'en_US',
                                      );
                                      final time = await showTimePicker(
                                        context: modalCtx,
                                        useRootNavigator: false,
                                        initialTime: TimeOfDay.fromDateTime(
                                          format.parse(
                                            isStart ? startTime : endTime,
                                          ),
                                        ),
                                      );
                                      if (time == null || !modalCtx.mounted)
                                        return;
                                      final label = format.format(
                                        DateTime(
                                          2000,
                                          1,
                                          1,
                                          time.hour,
                                          time.minute,
                                        ),
                                      );
                                      setModalState(() {
                                        if (isStart) {
                                          startTime = label;
                                        } else {
                                          endTime = label;
                                        }
                                      });
                                    },
                              child: Text(
                                isStart ? 'Start: $startTime' : 'End: $endTime',
                              ),
                            ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Start Time *',
                                  style: TeacherTextStyles.formLabel(),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.palette.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: context.palette.border,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: startTime,
                                      isExpanded: true,
                                      items:
                                          [
                                                '08:30 AM',
                                                '09:00 AM',
                                                '09:30 AM',
                                                '10:00 AM',
                                                '10:30 AM',
                                                '11:00 AM',
                                                '01:30 PM',
                                                '02:00 PM',
                                                '02:30 PM',
                                              ]
                                              .map(
                                                (t) => DropdownMenuItem(
                                                  value: t,
                                                  child: Text(
                                                    t,
                                                    style:
                                                        TeacherTextStyles.bodyText(
                                                          fontSize: 12.5,
                                                        ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                      onChanged: (val) {
                                        if (val != null)
                                          setModalState(() => startTime = val);
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'End Time *',
                                  style: TeacherTextStyles.formLabel(),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.palette.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: context.palette.border,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: endTime,
                                      isExpanded: true,
                                      items:
                                          [
                                                '09:15 AM',
                                                '09:45 AM',
                                                '10:15 AM',
                                                '10:45 AM',
                                                '11:15 AM',
                                                '11:45 AM',
                                                '02:15 PM',
                                                '02:45 PM',
                                                '03:15 PM',
                                              ]
                                              .map(
                                                (t) => DropdownMenuItem(
                                                  value: t,
                                                  child: Text(
                                                    t,
                                                    style:
                                                        TeacherTextStyles.bodyText(
                                                          fontSize: 12.5,
                                                        ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                      onChanged: (val) {
                                        if (val != null)
                                          setModalState(() => endTime = val);
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Duration',
                                  style: TeacherTextStyles.formLabel(),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.palette.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: context.palette.border,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      value: durationMinutes,
                                      isExpanded: true,
                                      items:
                                          ({
                                            30,
                                            35,
                                            40,
                                            45,
                                            60,
                                            durationMinutes,
                                          }.toList()..sort()).map((d) {
                                            return DropdownMenuItem(
                                              value: d,
                                              child: Text(
                                                '$d mins',
                                                style:
                                                    TeacherTextStyles.bodyText(
                                                      fontSize: 12.5,
                                                    ),
                                              ),
                                            );
                                          }).toList(),
                                      onChanged: (val) {
                                        if (val != null)
                                          setModalState(
                                            () => durationMinutes = val,
                                          );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                    const SizedBox(height: 14),

                    // Learning Category Selector (8 Categories)
                    Text(
                      'Learning Category *',
                      style: TeacherTextStyles.formLabel(),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: LessonPlanCategoryInfo.allCategories.map((cat) {
                        final isSel = selectedCategory == cat.name;
                        return ChoiceChip(
                          avatar: Icon(
                            cat.icon,
                            size: 14,
                            color: isSel ? cat.color : context.palette.textSecondary,
                          ),
                          label: Text(cat.name),
                          selected: isSel,
                          onSelected: (_) =>
                              setModalState(() => selectedCategory = cat.name),
                          selectedColor: cat.backgroundColor,
                          labelStyle: TeacherTextStyles.caption(
                            color: isSel ? cat.color : context.palette.textPrimary,
                            fontWeight: isSel
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: isSel ? cat.color : context.palette.border,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 14),

                    // Curriculum Theme
                    Text(
                      'Curriculum Theme',
                      style: TeacherTextStyles.formLabel(),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: themeController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Primary Colors & Tactile Blending',
                        filled: true,
                        fillColor: context.palette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:  BorderSide(
                            color: context.palette.border,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Learning Objectives
                    Text(
                      'Learning Objectives *',
                      style: TeacherTextStyles.formLabel(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'What will children discover, practice, or explore during this session?',
                      style: TeacherTextStyles.caption(fontSize: 11),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: objectiveController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'e.g. Recognize common colors through interactive play.',
                        filled: true,
                        fillColor: context.palette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:  BorderSide(
                            color: context.palette.border,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Required Materials
                    Text(
                      'Required Materials',
                      style: TeacherTextStyles.formLabel(),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: materialsController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Colored paper, toys, crayons, smocks',
                        filled: true,
                        fillColor: context.palette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:  BorderSide(
                            color: context.palette.border,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Teaching Method
                    Text(
                      'Teaching Method',
                      style: TeacherTextStyles.formLabel(),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: methodController,
                      decoration: InputDecoration(
                        hintText:
                            'e.g. Tactile Creative Art & Guided Color Mixing',
                        filled: true,
                        fillColor: context.palette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:  BorderSide(
                            color: context.palette.border,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Step-by-Step Activities
                    Text(
                      'Step-by-Step Activities (one per line)',
                      style: TeacherTextStyles.formLabel(),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: activitiesController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: '1. Introduce colors.\n2. Show matching objects.\n3. Encourage group participation.\n4. Finish with drawing activity.',
                        filled: true,
                        fillColor: context.palette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:  BorderSide(
                            color: context.palette.border,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Teacher Notes
                    Text('Teacher Notes', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: notesController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Safety precautions, center setup reminders, or individual notes...',
                        filled: true,
                        fillColor: context.palette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:  BorderSide(
                            color: context.palette.border,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Plan Status Selector (Draft, Planned, Completed, Cancelled)
                    Text('Plan Status', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: LessonPlanStatus.values
                          .where(
                            (status) =>
                                live == null ||
                                status == LessonPlanStatus.draft ||
                                status == LessonPlanStatus.planned,
                          )
                          .map((st) {
                            final isSel = planStatus == st;
                            return ChoiceChip(
                              label: Text(st.label),
                              selected: isSel,
                              onSelected: (_) =>
                                  setModalState(() => planStatus = st),
                              selectedColor: st.backgroundColor,
                              labelStyle: TeacherTextStyles.caption(
                                color: isSel ? st.color : context.palette.textPrimary,
                                fontWeight: isSel
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                              side: BorderSide(
                                color: isSel ? st.color : context.palette.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            );
                          })
                          .toList(),
                    ),

                    const SizedBox(height: 20),
                    if (formError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          formError!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),

                    // Submit Buttons
                    Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: OutlinedButton(
                            onPressed: saving
                                ? null
                                : () => submit(
                                    LessonPlanStatus.draft,
                                    requireGoals: false,
                                  ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: context.palette.textSecondary,
                              side:  BorderSide(
                                color: context.palette.border,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Save Draft'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 6,
                          child: ElevatedButton(
                            onPressed: saving
                                ? null
                                : () => submit(planStatus, requireGoals: true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.skyBlueDark,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              isEditing ? 'Update Lesson' : 'Save Lesson Plan',
                              style: TeacherTextStyles.button(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveLessonFromForm({
    String? id,
    required int revision,
    required String title,
    required ClassroomModel classroom,
    required DateTime date,
    required String startTime,
    required String endTime,
    required String category,
    required String theme,
    required String objectiveText,
    required String materialsText,
    required String method,
    required String activitiesText,
    required int duration,
    required String notes,
    required LessonPlanStatus status,
  }) async {
    final objectives = objectiveText
        .split('\n')
        .where((s) => s.trim().isNotEmpty)
        .toList();
    final materials = materialsText
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final stepActivities = activitiesText
        .split('\n')
        .where((s) => s.trim().isNotEmpty)
        .toList();
    final catInfo = LessonPlanCategoryInfo.getCategoryInfo(category);

    final plan = LessonPlanModel(
      id: id ?? 'lp_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      classroomName: classroom.name,
      classroomId: classroom.id,
      date: date,
      startTime: startTime,
      endTime: endTime,
      category: category,
      theme: theme.isNotEmpty ? theme : 'Preschool Playful Learning',
      objectives: objectives.isNotEmpty
          ? objectives
          : ['Age-appropriate preschool milestone exploration'],
      materials: materials.isNotEmpty
          ? materials
          : ['Classroom discovery materials'],
      teachingMethod: method.isNotEmpty
          ? method
          : 'Interactive Circle & Guided Play',
      stepActivities: stepActivities,
      estimatedDurationMinutes: duration,
      teacherNotes: notes,
      planStatus: status,
      iconEmoji: catInfo.emoji,
      aiRecommendationHint: 'AI suggestion: Pair sensory exploration with guided collaborative play.',
    );

    final live = _live;
    if (live == null) {
      repo.saveLessonPlan(plan);
    } else {
      await live.save(plan, revision);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          (live == null ? id != null : revision != 0)
              ? 'Lesson plan updated successfully.'
              : 'Lesson plan created successfully.',
        ),
        backgroundColor: AppColors.mintGreenDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // -------------------------------------------------------------
  // BUILD METHOD
  // -------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (!_demo && _live == null) {
      return Scaffold(
        appBar: widget.showAppBar ? AppBar(title: const Text('Lesson Planner')) : null,
        body: const Center(
          child: Text('Open Lesson Plans from an assigned classroom.'),
        ),
      );
    }
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBar ? AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Lesson Planner',
              style: TeacherTextStyles.cardTitle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Lesson Plan Management',
              style: TeacherTextStyles.caption(
                fontSize: 10,
                color: context.palette.textSecondary,
              ),
            ),
          ],
        ),
        centerTitle: true,
        automaticallyImplyLeading: widget.showAppBarBackButton,
        leading: widget.onBack == null
            ? null
            : BackButton(onPressed: widget.onBack),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: AppColors.skyBlueDark,
            ),
            tooltip: 'Create Lesson Plan',
            onPressed: _live != null && (_loading || _loadFailed)
                ? null
                : () => _openLessonPlanFormSheet(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: context.palette.border.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              labelColor: AppColors.skyBlueDark,
              unselectedLabelColor: context.palette.textSecondary,
              labelStyle: TeacherTextStyles.caption(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.calendar_view_week_rounded, size: 16),
                      SizedBox(width: 6),
                      Text('Weekly Planner'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.format_list_bulleted_rounded, size: 16),
                      SizedBox(width: 6),
                      Text('All Lessons'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ) : null,
      body: _live != null && _loading
          ? const Center(child: CircularProgressIndicator())
          : _live != null && _loadFailed
          ? Center(
              child: TextButton(
                onPressed: () => setState(_watchPlans),
                child: const Text('Could not load lesson plans. Retry'),
              ),
            )
          : Column(
              children: [
                if (!widget.showAppBar)
                  TabBar(
                    controller: _tabController,
                    labelColor: AppColors.skyBlueDark,
                    tabs: const [Tab(text: 'Weekly Planner'), Tab(text: 'All Lessons')],
                  ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [_buildWeeklyPlannerTab(), _buildAllLessonsTab()],
                  ),
                ),
              ],
            ),
      floatingActionButton: _live != null && (_loading || _loadFailed)
          ? null
          : FloatingActionButton.extended(
              heroTag: 'teacher_new_lesson_plan_fab',
              onPressed: () => _openLessonPlanFormSheet(),
              backgroundColor: AppColors.skyBlueDark,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                'New Lesson Plan',
                style: TeacherTextStyles.button(fontSize: 14),
              ),
            ),
    );
  }

  // -------------------------------------------------------------
  // TAB 1: WEEKLY PLANNER TAB
  // -------------------------------------------------------------
  Widget _buildWeeklyPlannerTab() {
    final assignedClasses = _classrooms;
    final plans = _plans;

    // Summary counters
    final totalLessons = plans.length;
    final plannedCount = plans
        .where((p) => p.planStatus == LessonPlanStatus.planned)
        .length;
    final completedCount = plans
        .where((p) => p.planStatus == LessonPlanStatus.completed)
        .length;
    final draftCount = plans
        .where((p) => p.planStatus == LessonPlanStatus.draft)
        .length;

    // Plans for selected day
    final dayPlans = plans.where((p) {
      return p.date.year == _selectedDay.year &&
          p.date.month == _selectedDay.month &&
          p.date.day == _selectedDay.day;
    }).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Screen Header Banner
          _buildHeaderBanner(assignedClasses),

          const SizedBox(height: 14),

          // 2. Week Navigation Controls
          _buildWeekNavigator(),

          const SizedBox(height: 14),

          // 3. Monday to Friday Day Selector
          _buildMondayToFridaySelector(plans),

          const SizedBox(height: 16),

          // 4. Lesson Overview Summary Cards (Total, Planned, Completed, Draft)
          _buildLessonOverviewCards(
            total: totalLessons,
            planned: plannedCount,
            completed: completedCount,
            draft: draftCount,
          ),

          const SizedBox(height: 16),

          // 5. SmartNest AI Lesson Ideas Card
          if (_live == null) _buildSmartNestAiSuggestionCard(),

          const SizedBox(height: 16),

          // 6. Reusable Lesson Templates Carousel
          _buildLessonTemplatesSection(),

          const SizedBox(height: 16),

          // 7. Day Scheduled Lessons Header & Cards
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Schedule: ${DateFormat('EEEE, MMM d').format(_selectedDay)}',
                style: TeacherTextStyles.sectionHeading(fontSize: 16),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.palette.skyTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${dayPlans.length} Lessons',
                  style: TeacherTextStyles.caption(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.skyBlueDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (dayPlans.isEmpty) ...[
            _buildEmptyDayState(),
          ] else ...[
            ...dayPlans.map((plan) => _buildLessonPlanCard(plan)),
          ],

          const SizedBox(height: 70), // Bottom padding for FAB
        ],
      ),
    );
  }

  // Header Banner with Classroom Selector
  Widget _buildHeaderBanner(List<ClassroomModel> assignedClasses) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: context.palette.yellowTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Text('📚', style: TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Lesson Planner',
                      style: TeacherTextStyles.sectionHeading(fontSize: 17),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.background,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: context.palette.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<ClassroomModel>(
                          value:
                              assignedClasses.any(
                                (c) => c.id == _selectedClassroom.id,
                              )
                              ? _selectedClassroom
                              : assignedClasses.first,
                          items: assignedClasses.map((c) {
                            return DropdownMenuItem<ClassroomModel>(
                              value: c,
                              child: Text(
                                c.name,
                                style: TeacherTextStyles.caption(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null)
                              setState(() => _selectedClassroom = val);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Plan meaningful little learning moments!',
                  style: TeacherTextStyles.caption(
                    fontSize: 12,
                    color: AppColors.peachDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Week Navigator Bar (Previous Week, Current Week, Next Week)
  Widget _buildWeekNavigator() {
    final friday = _currentWeekMonday.add(const Duration(days: 4));
    final weekStr =
        '${DateFormat('MMM d').format(_currentWeekMonday)} – ${DateFormat('MMM d, y').format(friday)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.skyBlueDark,
            ),
            tooltip: 'Previous Week',
            onPressed: () => _changeWeek(-1),
          ),
          Column(
            children: [
              Text(
                'Weekly Schedule',
                style: TeacherTextStyles.caption(
                  fontSize: 11,
                  color: context.palette.textSecondary,
                ),
              ),
              Text(
                weekStr,
                style: TeacherTextStyles.cardTitle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Row(
            children: [
              TextButton(
                onPressed: _resetToCurrentWeek,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Today',
                  style: TeacherTextStyles.caption(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.skyBlueDark,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.skyBlueDark,
                ),
                tooltip: 'Next Week',
                onPressed: () => _changeWeek(1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Monday to Friday Day Selector (5-day preschool week)
  Widget _buildMondayToFridaySelector(List<LessonPlanModel> plans) {
    final now = _today;
    final today = DateTime(now.year, now.month, now.day);

    return Row(
      children: _weekDays.map((day) {
        final isSelected =
            day.year == _selectedDay.year &&
            day.month == _selectedDay.month &&
            day.day == _selectedDay.day;
        final isToday =
            day.year == today.year &&
            day.month == today.month &&
            day.day == today.day;

        final dayPlanCount = plans.where((p) {
          return p.date.year == day.year &&
              p.date.month == day.month &&
              p.date.day == day.day;
        }).length;

        final dayName = DateFormat('EEE').format(day);
        final dayNum = DateFormat('d').format(day);

        return Expanded(
          child: InkWell(
            onTap: () => setState(() => _selectedDay = day),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.skyBlueDark
                    : isToday
                    ? context.palette.skyTint.withValues(alpha: 0.6)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppColors.skyBlueDark
                      : isToday
                      ? AppColors.skyBlueDark.withValues(alpha: 0.5)
                      : context.palette.border,
                  width: isToday ? 1.5 : 1.0,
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
              child: Column(
                children: [
                  Text(
                    dayName,
                    style: TeacherTextStyles.caption(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : context.palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dayNum,
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : context.palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.25)
                          : context.palette.background,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$dayPlanCount',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : AppColors.skyBlueDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // Lesson Overview Cards
  Widget _buildLessonOverviewCards({
    required int total,
    required int planned,
    required int completed,
    required int draft,
  }) {
    return Row(
      children: [
        _buildSummaryCard(
          'Total',
          '$total',
          Icons.menu_book_rounded,
          AppColors.skyBlueDark,
          context.palette.skyTint,
        ),
        const SizedBox(width: 8),
        _buildSummaryCard(
          'Planned',
          '$planned',
          Icons.calendar_today_rounded,
          AppColors.skyBlueDark,
          context.palette.skyTint,
        ),
        const SizedBox(width: 8),
        _buildSummaryCard(
          'Completed',
          '$completed',
          Icons.check_circle_rounded,
          AppColors.mintGreenDark,
          context.palette.mintTint,
        ),
        const SizedBox(width: 8),
        _buildSummaryCard(
          'Drafts',
          '$draft',
          Icons.edit_note_rounded,
          context.palette.textSecondary,
          const Color(0xFFF1F5F9),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String label,
    String value,
    IconData icon,
    Color color,
    Color bgColor,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.palette.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: TeacherTextStyles.sectionHeading(
                fontSize: 16,
                color: color,
              ),
            ),
            Text(
              label,
              style: TeacherTextStyles.caption(
                fontSize: 10.5,
                color: context.palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SmartNest AI Lesson Ideas Card
  Widget _buildSmartNestAiSuggestionCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lavender.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    size: 17,
                    color: AppColors.lavenderDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'SmartNest AI Lesson Ideas',
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.lavenderDark,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: context.palette.lavenderTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Simulation',
                  style: TeacherTextStyles.caption(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.lavenderDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '"Your class enjoyed shape matching last week. Try a classroom shape hunt for your next activity."',
            style: TeacherTextStyles.bodyText(fontSize: 12.5, height: 1.35),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () {
                _openLessonPlanFormSheet(
                  aiSuggestedTitle: 'Classroom Shape Hunt & Geometric Sorting',
                  aiSuggestedCategory: 'Early Mathematics',
                  aiSuggestedTheme: 'Geometric Shapes in Real Life',
                  aiSuggestedObjective: 'Identify circles, squares, and triangles in everyday objects and sort into bins.',
                );
              },
              icon: const Icon(Icons.lightbulb_outline_rounded, size: 14),
              label: const Text('Use Suggestion & Edit Plan'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.lavenderDark,
                side: const BorderSide(color: AppColors.lavenderDark),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Reusable Lesson Templates Carousel (6 Templates)
  Widget _buildLessonTemplatesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Quick Lesson Templates',
              style: TeacherTextStyles.sectionHeading(fontSize: 14),
            ),
            Text(
              '6 Available',
              style: TeacherTextStyles.caption(
                fontSize: 11,
                color: AppColors.skyBlueDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 105,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: LessonPlanTemplate.allTemplates.length,
            itemBuilder: (ctx, index) {
              final tmpl = LessonPlanTemplate.allTemplates[index];
              final catInfo = LessonPlanCategoryInfo.getCategoryInfo(
                tmpl.category,
              );

              return InkWell(
                onTap: () => _openLessonPlanFormSheet(template: tmpl),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 155,
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tmpl.emoji,
                            style: const TextStyle(fontSize: 18),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: catInfo.backgroundColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                tmpl.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: catInfo.color,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        tmpl.templateName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TeacherTextStyles.cardTitle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${tmpl.durationMinutes} mins',
                        style: TeacherTextStyles.caption(
                          fontSize: 10,
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Lesson Plan Card
  Widget _buildLessonPlanCard(LessonPlanModel plan) {
    final catInfo = LessonPlanCategoryInfo.getCategoryInfo(plan.category);
    final isExpanded = _expandedPlanIds.contains(plan.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Category Icon, Title, Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: catInfo.backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    plan.iconEmoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.title,
                      style: TeacherTextStyles.cardTitle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '${plan.startTime} - ${plan.endTime}',
                          style: TeacherTextStyles.caption(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '•',
                          style: TextStyle(
                            color: context.palette.textMuted,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${plan.estimatedDurationMinutes} mins',
                          style: TeacherTextStyles.caption(fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: plan.planStatus.backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  plan.planStatus.label,
                  style: TeacherTextStyles.caption(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: plan.planStatus.color,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Category Badge & Theme
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: catInfo.backgroundColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(catInfo.icon, size: 11, color: catInfo.color),
                    const SizedBox(width: 4),
                    Text(
                      plan.category,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: catInfo.color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Theme: ${plan.theme}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TeacherTextStyles.caption(
                    fontSize: 11.5,
                    color: context.palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Objective Summary
          Text(
            plan.objectives.isNotEmpty
                ? plan.objectives.first
                : 'Early childhood learning experience',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TeacherTextStyles.bodyText(fontSize: 12.5, height: 1.35),
          ),

          const SizedBox(height: 8),

          // Materials Preview Chips
          if (plan.materials.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: plan.materials.take(3).map((m) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Text(
                    m,
                    style: TeacherTextStyles.caption(
                      fontSize: 10.5,
                      color: context.palette.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
          ],

          // Expandable Section
          if (isExpanded) ...[
             Divider(height: 14, color: context.palette.border),
            if (plan.stepActivities.isNotEmpty) ...[
              Text(
                'Step-by-Step Activities:',
                style: TeacherTextStyles.formLabel(fontSize: 12),
              ),
              const SizedBox(height: 4),
              ...plan.stepActivities.map(
                (act) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '• $act',
                    style: TeacherTextStyles.caption(fontSize: 11.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (plan.teachingMethod.isNotEmpty) ...[
              Text(
                'Teaching Method: ${plan.teachingMethod}',
                style: TeacherTextStyles.caption(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (plan.teacherNotes.isNotEmpty) ...[
              Text(
                'Teacher Notes: ${plan.teacherNotes}',
                style: TeacherTextStyles.caption(
                  fontSize: 11.5,
                  color: context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
            ],
          ],

          // Actions Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    if (isExpanded) {
                      _expandedPlanIds.remove(plan.id);
                    } else {
                      _expandedPlanIds.add(plan.id);
                    }
                  });
                },
                icon: Icon(
                  isExpanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 16,
                ),
                label: Text(isExpanded ? 'Less Details' : 'More Details'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.skyBlueDark,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),

              if (_live != null)
                _buildLiveLessonActions(plan)
              else
                Row(
                  children: [
                    // Mark Completed Toggle
                    IconButton(
                      icon: Icon(
                        plan.planStatus == LessonPlanStatus.completed
                            ? Icons.check_circle_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 19,
                        color: plan.planStatus == LessonPlanStatus.completed
                            ? AppColors.mintGreenDark
                            : context.palette.textSecondary,
                      ),
                      tooltip: plan.planStatus == LessonPlanStatus.completed
                          ? 'Mark Planned'
                          : 'Mark Completed',
                      onPressed: () {
                        final newStatus =
                            plan.planStatus == LessonPlanStatus.completed
                            ? LessonPlanStatus.planned
                            : LessonPlanStatus.completed;
                        repo.setLessonPlanStatus(plan.id, newStatus);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Lesson status updated to ${newStatus.label}.',
                            ),
                            backgroundColor: AppColors.mintGreenDark,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),

                    // Duplicate Lesson
                    IconButton(
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: AppColors.skyBlueDark,
                      ),
                      tooltip: 'Duplicate Lesson',
                      onPressed: () {
                        repo.duplicateLessonPlan(plan.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Lesson plan duplicated as Draft.'),
                            backgroundColor: AppColors.skyBlueDark,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),

                    // Edit Lesson
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: AppColors.skyBlueDark,
                      ),
                      tooltip: 'Edit Lesson',
                      onPressed: () =>
                          _openLessonPlanFormSheet(existingPlan: plan),
                    ),

                    // Delete Lesson (Draft / Confirmation)
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.error,
                      ),
                      tooltip: 'Delete Lesson',
                      onPressed: () => _confirmDeleteLesson(plan),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveLessonActions(LessonPlanModel plan) {
    final editable =
        plan.planStatus == LessonPlanStatus.draft ||
        plan.planStatus == LessonPlanStatus.planned;
    return PopupMenuButton<_LiveLessonAction>(
      tooltip: 'Lesson Actions',
      enabled: !_acting,
      onSelected: (action) => _actOnLesson(plan, action),
      itemBuilder: (_) => [
        if (editable)
          const PopupMenuItem(
            value: _LiveLessonAction.edit,
            child: Text('Edit Lesson'),
          ),
        const PopupMenuItem(
          value: _LiveLessonAction.duplicate,
          child: Text('Duplicate as Draft'),
        ),
        if (plan.planStatus == LessonPlanStatus.planned)
          const PopupMenuItem(
            value: _LiveLessonAction.complete,
            child: Text('Mark Completed'),
          ),
        if (editable)
          const PopupMenuItem(
            value: _LiveLessonAction.cancel,
            child: Text('Cancel Lesson'),
          ),
      ],
    );
  }

  Future<void> _actOnLesson(
    LessonPlanModel plan,
    _LiveLessonAction action,
  ) async {
    final lesson = _liveLessons[plan.id];
    final live = _live;
    if (live == null || lesson == null || _acting) return;
    if (action == _LiveLessonAction.edit) {
      _openLessonPlanFormSheet(existingPlan: lesson.plan);
      return;
    }
    setState(() => _acting = true);
    try {
      if (action == _LiveLessonAction.duplicate) {
        await live.duplicate(plan.id, live.newId());
      } else {
        final completing = action == _LiveLessonAction.complete;
        final label = completing ? 'Mark Completed' : 'Cancel Lesson';
        final confirmed = await showDialog<bool>(
          context: context,
          useRootNavigator: false,
          builder: (context) => AlertDialog(
            title: Text(label),
            content: Text(plan.title),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(label),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        if (completing) {
          await live.complete(lesson);
        } else {
          await live.cancel(lesson);
        }
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_saveError(error))));
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  void _confirmDeleteLesson(LessonPlanModel plan) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Delete Lesson Plan?'),
        content: Text(
          'Are you sure you want to delete "${plan.title}"?\n\nNote: Deleting this plan will not remove any completed classroom activity records already logged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              repo.deleteLessonPlan(plan.id);
              Navigator.pop(dCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Lesson plan removed.'),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDayState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Center(
        child: Column(
          children: [
             Icon(
              Icons.calendar_today_outlined,
              size: 36,
              color: context.palette.textMuted,
            ),
            const SizedBox(height: 8),
            Text(
              'No Lessons Scheduled',
              style: TeacherTextStyles.sectionHeading(fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              'No lesson plans for ${DateFormat('EEEE, MMM d').format(_selectedDay)}.\nTap below to plan an activity or use a template!',
              textAlign: TextAlign.center,
              style: TeacherTextStyles.caption(fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _openLessonPlanFormSheet(),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text('Plan for This Day'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.skyBlueDark,
                side: const BorderSide(color: AppColors.skyBlueDark),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 2: ALL LESSONS TAB (SEARCHABLE & FILTERABLE)
  // -------------------------------------------------------------
  Widget _buildAllLessonsTab() {
    var list = _plans;

    // Filter by Category
    if (_selectedCategoryFilter != 'All') {
      list = list.where((p) => p.category == _selectedCategoryFilter).toList();
    }

    // Filter by Status
    if (_selectedStatusFilter != 'All') {
      list = list
          .where((p) => p.planStatus.label == _selectedStatusFilter)
          .toList();
    }

    // Filter by Search Query
    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((p) {
        return p.title.toLowerCase().contains(query) ||
            p.theme.toLowerCase().contains(query) ||
            p.category.toLowerCase().contains(query) ||
            p.objectives.any((o) => o.toLowerCase().contains(query));
      }).toList();
    }

    return SafeArea(
      child: Column(
        children: [
          // Filter Controls
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            color: context.palette.card,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText:
                        'Search lesson plans by title, theme, or objective...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.skyBlueDark,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: context.palette.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:  BorderSide(color: context.palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:  BorderSide(color: context.palette.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Category & Status Dropdown Filters
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: context.palette.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: context.palette.border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategoryFilter,
                            isExpanded: true,
                            items:
                                [
                                  'All',
                                  ...LessonPlanCategoryInfo.allCategories.map(
                                    (c) => c.name,
                                  ),
                                ].map((cat) {
                                  return DropdownMenuItem<String>(
                                    value: cat,
                                    child: Text(
                                      'Category: $cat',
                                      style: TeacherTextStyles.caption(
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  );
                                }).toList(),
                            onChanged: (val) {
                              if (val != null)
                                setState(() => _selectedCategoryFilter = val);
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: context.palette.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: context.palette.border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedStatusFilter,
                            isExpanded: true,
                            items:
                                [
                                  'All',
                                  'Planned',
                                  'Completed',
                                  'Draft',
                                  'Cancelled',
                                ].map((st) {
                                  return DropdownMenuItem<String>(
                                    value: st,
                                    child: Text(
                                      'Status: $st',
                                      style: TeacherTextStyles.caption(
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  );
                                }).toList(),
                            onChanged: (val) {
                              if (val != null)
                                setState(() => _selectedStatusFilter = val);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

           Divider(height: 1, color: context.palette.border),

          // All Lessons List
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                           Icon(
                            Icons.menu_book_rounded,
                            size: 48,
                            color: context.palette.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No lesson plans found',
                            style: TeacherTextStyles.sectionHeading(
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Try adjusting your search query or filters, or tap below to create a new plan.',
                            textAlign: TextAlign.center,
                            style: TeacherTextStyles.caption(fontSize: 12.5),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: () => _openLessonPlanFormSheet(),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('Create Lesson Plan'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.skyBlueDark,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    itemBuilder: (ctx, index) {
                      return _buildLessonPlanCard(list[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
