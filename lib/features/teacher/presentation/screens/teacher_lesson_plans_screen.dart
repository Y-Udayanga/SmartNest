import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/design_system/design_system.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/classroom_model.dart';
import '../../../../data/models/lesson_plan_model.dart';
import '../../data/firebase_daily_activity_repository.dart';
import '../../data/firebase_teacher_lesson_plans.dart';

enum _LiveLessonAction { edit, duplicate, complete, cancel }

/// Redesigned Teacher Lesson Plans Screen using SmartNest Dark Theme Design System.
class TeacherLessonPlansScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final VoidCallback? onBack;
  final dynamic livePlans;
  final ClassroomModel? liveClassroom;
  final dynamic draftPrefill;

  const TeacherLessonPlansScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.onBack,
    this.livePlans,
    this.liveClassroom,
    this.draftPrefill,
  });

  @override
  State<TeacherLessonPlansScreen> createState() =>
      _TeacherLessonPlansScreenState();
}

class _TeacherLessonPlansScreenState extends State<TeacherLessonPlansScreen>
    with SingleTickerProviderStateMixin {
  MockTeacherRepository get repo => MockTeacherRepository.instance;
  TeacherLessonPlans? get _live =>
      widget.livePlans is TeacherLessonPlans ? widget.livePlans as TeacherLessonPlans : null;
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
  int _tabIndex = 0;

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
    _tabController.addListener(() {
      if (_tabController.indexIsChanging ||
          _tabController.index != _tabIndex) {
        setState(() {
          _tabIndex = _tabController.index;
        });
      }
    });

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
    _selectedClassroom =
        assigned.isNotEmpty ? assigned.first : repo.classrooms.first;

    final now = _today;
    _currentWeekMonday =
        now.subtract(Duration(days: now.weekday - DateTime.monday));
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    if (_demo) {
      repo.removeListener(_onRepoUpdated);
    }
    _subscription?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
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
      message ?? 'Firebase operation failed.',
    _ => 'Failed to update lesson plan.',
  };

  void _onRepoUpdated() {
    if (mounted) setState(() {});
  }

  void _changeWeek(int deltaWeeks) {
    setState(() {
      _currentWeekMonday =
          _currentWeekMonday.add(Duration(days: deltaWeeks * 7));
      _selectedDay = _currentWeekMonday;
    });
  }

  void _resetToCurrentWeek() {
    final now = DateTime.now();
    setState(() {
      _currentWeekMonday =
          now.subtract(Duration(days: now.weekday - DateTime.monday));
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
  }) {
    final isEditing = existingPlan != null;
    final titleController = TextEditingController(
      text: existingPlan?.title ?? template?.title ?? aiSuggestedTitle ?? '',
    );
    final themeController = TextEditingController(
      text: existingPlan?.theme ?? template?.theme ?? aiSuggestedTheme ?? '',
    );
    final objectiveController = TextEditingController(
      text: existingPlan?.objectives.join('\n') ??
          (template != null ? template.objective : null) ??
          aiSuggestedObjective ??
          '',
    );
    final materialsController = TextEditingController(
      text: existingPlan?.materials.join(', ') ??
          template?.materials.join(', ') ??
          '',
    );
    final methodController = TextEditingController(
      text: existingPlan?.teachingMethod ?? template?.teachingMethod ?? '',
    );
    final activitiesController = TextEditingController(
      text: existingPlan?.stepActivities.join('\n') ??
          template?.stepActivities.join('\n') ??
          '',
    );
    final notesController = TextEditingController(
      text: existingPlan?.teacherNotes ?? '',
    );

    String selectedCategory = existingPlan?.category ??
        template?.category ??
        aiSuggestedCategory ??
        'Arts & Crafts';
    ClassroomModel formClassroom = _selectedClassroom;
    DateTime selectedDate = existingPlan?.date ?? _selectedDay;
    String startTime = existingPlan?.startTime ?? '09:30 AM';
    String endTime = existingPlan?.endTime ?? '10:15 AM';
    int durationMinutes = existingPlan?.estimatedDurationMinutes ??
        template?.durationMinutes ??
        45;
    LessonPlanStatus planStatus =
        existingPlan?.planStatus ?? LessonPlanStatus.planned;
    String? titleError;
    String? objectiveError;
    final formScrollController = ScrollController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final hasConflict = repo.lessonPlans.any((p) =>
                p.classroomName == formClassroom.name &&
                p.date.year == selectedDate.year &&
                p.date.month == selectedDate.month &&
                p.date.day == selectedDate.day &&
                p.startTime == startTime &&
                p.id != existingPlan?.id);

            Widget buildFormSectionHeader(String sectionTitle) {
              return Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.s20,
                  bottom: AppSpacing.s12,
                ),
                child: Row(
                  children: [
                    Text(
                      sectionTitle,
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

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(modalCtx).size.height * 0.90,
              ),
              decoration: const BoxDecoration(
                color: AppColorsDark.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.dialog),
                ),
                border: Border(
                  top: BorderSide(color: AppColorsDark.border, width: 1.0),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top Drag Handle & Fixed Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.s16,
                      AppSpacing.screenHorizontal,
                      AppSpacing.s8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColorsDark.border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isEditing
                                    ? 'Edit Lesson Plan'
                                    : 'Create Lesson Plan',
                                style: AppTypography.title(fontSize: 20),
                              ),
                            ),
                            if (template != null)
                              StatusChip.info(
                                label: 'Template: ${template.templateName}',
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Preschool curriculum planning for meaningful early childhood learning.',
                          style: AppTypography.caption(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColorsDark.border,
                  ),

                  // Scrollable Body
                  Expanded(
                    child: SingleChildScrollView(
                      controller: formScrollController,
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        AppSpacing.s12,
                        AppSpacing.screenHorizontal,
                        AppSpacing.s24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // SECTION: Basics
                          buildFormSectionHeader('Basics'),

                          // Lesson Title
                          AppTextField(
                            controller: titleController,
                            label: 'Lesson Title *',
                            hintText:
                                'e.g. Exploring Colors & Sponge Dabber Art',
                            maxLength: 120,
                            errorText: titleError,
                            onChanged: (val) {
                              if (titleError != null && val.trim().isNotEmpty) {
                                setModalState(() => titleError = null);
                              }
                            },
                          ),
                          const SizedBox(height: AppSpacing.s16),

                          // Classroom
                          AppDropdownField<ClassroomModel>(
                            label: 'Classroom *',
                            value: formClassroom,
                            margin: EdgeInsets.zero,
                            items: repo.assignedClassrooms.map((c) {
                              return DropdownMenuItem<ClassroomModel>(
                                value: c,
                                child: Text(c.name),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => formClassroom = val);
                              }
                            },
                          ),
                          const SizedBox(height: AppSpacing.s16),

                          // Category
                          AppDropdownField<String>(
                            label: 'Category *',
                            value: selectedCategory,
                            margin: EdgeInsets.zero,
                            items: LessonPlanCategoryInfo.allCategories
                                .map((cat) {
                              return DropdownMenuItem<String>(
                                value: cat.name,
                                child: Text(cat.name),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => selectedCategory = val);
                              }
                            },
                          ),
                          const SizedBox(height: AppSpacing.s16),

                          // Theme
                          AppTextField(
                            controller: themeController,
                            label: 'Curriculum Theme',
                            hintText: 'e.g. Primary Colors & Tactile Blending',
                            maxLength: 200,
                          ),

                          // SECTION: Schedule
                          buildFormSectionHeader('Schedule'),

                          // Conflict Warning Banner
                          if (hasConflict) ...[
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.s12),
                              margin: const EdgeInsets.only(
                                  bottom: AppSpacing.s12),
                              decoration: BoxDecoration(
                                color: AppColorsDark.warning
                                    .withValues(alpha: 0.15),
                                borderRadius: AppRadius.inputRadius,
                                border: Border.all(
                                  color: AppColorsDark.warning
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.warning_amber_rounded,
                                    size: 18,
                                    color: AppColorsDark.warning,
                                  ),
                                  const SizedBox(width: AppSpacing.s8),
                                  Expanded(
                                    child: Text(
                                      'Schedule Warning: Another lesson is scheduled at $startTime on this date.',
                                      style: AppTypography.caption(
                                        color: AppColorsDark.warning,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // Date Tile (Tappable field tile)
                          InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: modalCtx,
                                initialDate: selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setModalState(() => selectedDate = picked);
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
                                  const Icon(Icons.calendar_today_rounded,
                                      size: 18, color: AppColorsDark.primary),
                                  const SizedBox(width: AppSpacing.s12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Scheduled Date'.tr(),
                                        style: AppTypography.caption(
                                          color: AppColorsDark.textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        DateFormat('EEEE, MMM d, yyyy')
                                            .format(selectedDate),
                                        style: AppTypography.body(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  const Icon(Icons.keyboard_arrow_down_rounded,
                                      color: AppColorsDark.textSecondary),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s12),

                          // Start & End Time Tiles
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final picked = await showTimePicker(
                                      context: modalCtx,
                                      initialTime: const TimeOfDay(
                                          hour: 9, minute: 30),
                                    );
                                    if (picked != null) {
                                      setModalState(() {
                                        startTime = picked.format(modalCtx);
                                      });
                                    }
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
                                          color: AppColorsDark.border,
                                          width: 1.0),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.schedule_rounded,
                                            size: 18,
                                            color: AppColorsDark.info),
                                        const SizedBox(width: AppSpacing.s8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                'Start Time'.tr(),
                                                style: AppTypography.caption(
                                                  color: AppColorsDark
                                                      .textSecondary,
                                                  fontSize: 10,
                                                ),
                                              ),
                                              Text(
                                                startTime,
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
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final picked = await showTimePicker(
                                      context: modalCtx,
                                      initialTime: const TimeOfDay(
                                          hour: 10, minute: 15),
                                    );
                                    if (picked != null) {
                                      setModalState(() {
                                        endTime = picked.format(modalCtx);
                                      });
                                    }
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
                                          color: AppColorsDark.border,
                                          width: 1.0),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.schedule_rounded,
                                            size: 18,
                                            color: AppColorsDark.warning),
                                        const SizedBox(width: AppSpacing.s8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                'End Time'.tr(),
                                                style: AppTypography.caption(
                                                  color: AppColorsDark
                                                      .textSecondary,
                                                  fontSize: 10,
                                                ),
                                              ),
                                              Text(
                                                endTime,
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
                          const SizedBox(height: AppSpacing.s16),

                          // Plan Status
                          Text(
                            'Plan Status',
                            style: AppTypography.caption(
                              color: AppColorsDark.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s8),
                          SegmentedChoice<LessonPlanStatus>(
                            height: 44,
                            options: const [
                              SegmentedOption(
                                value: LessonPlanStatus.draft,
                                label: 'Draft',
                                icon: Icons.edit_note_rounded,
                                selectedColor: AppColorsDark.warning,
                                selectedTextColor: Color(0xFF0B1220),
                              ),
                              SegmentedOption(
                                value: LessonPlanStatus.planned,
                                label: 'Planned',
                                icon: Icons.calendar_today_rounded,
                                selectedColor: AppColorsDark.primary,
                              ),
                            ],
                            selectedValue: planStatus,
                            onSelected: (st) =>
                                setModalState(() => planStatus = st),
                          ),

                          // SECTION: Materials & Method
                          buildFormSectionHeader('Materials & Method'),

                          // Learning Objectives
                          AppTextField(
                            controller: objectiveController,
                            label: 'Learning Objectives *',
                            hintText:
                                'e.g. Recognize common colors through interactive play.',
                            minLines: 3,
                            maxLines: 5,
                            maxLength: 500,
                            errorText: objectiveError,
                            onChanged: (val) {
                              if (objectiveError != null &&
                                  val.trim().isNotEmpty) {
                                setModalState(() => objectiveError = null);
                              }
                            },
                          ),
                          const SizedBox(height: AppSpacing.s16),

                          // Required Materials
                          AppTextField(
                            controller: materialsController,
                            label: 'Required Materials',
                            hintText:
                                'e.g. Colored paper, toys, crayons, smocks',
                            minLines: 3,
                            maxLines: 5,
                            maxLength: 500,
                          ),
                          const SizedBox(height: AppSpacing.s16),

                          // Teaching Method
                          AppTextField(
                            controller: methodController,
                            label: 'Teaching Method',
                            hintText:
                                'e.g. Tactile Creative Art & Guided Color Mixing',
                            minLines: 3,
                            maxLines: 5,
                          ),
                          const SizedBox(height: AppSpacing.s16),

                          // Step-by-Step Activities
                          AppTextField(
                            controller: activitiesController,
                            label: 'Step-by-Step Activities (one per line)',
                            hintText:
                                '1. Introduce colors.\n2. Show matching objects.\n3. Group activity.',
                            minLines: 3,
                            maxLines: 6,
                            maxLength: 2000,
                          ),

                          // SECTION: Notes
                          buildFormSectionHeader('Notes'),

                          // Teacher Notes
                          AppTextField(
                            controller: notesController,
                            label: 'Teacher Notes',
                            hintText:
                                'Safety precautions, center reminders, or notes...',
                            minLines: 3,
                            maxLines: 5,
                            maxLength: 2000,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Sticky Footer with side-by-side buttons
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.s12,
                      AppSpacing.screenHorizontal,
                      MediaQuery.of(modalCtx).viewInsets.bottom +
                          AppSpacing.s16,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColorsDark.surface,
                      border: Border(
                        top: BorderSide(
                            color: AppColorsDark.border, width: 1.0),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: AppSecondaryButton(
                            text: 'Save Draft',
                            onPressed: () {
                              if (titleController.text.trim().isEmpty) {
                                setModalState(() {
                                  titleError =
                                      'Please enter a lesson title.';
                                });
                                formScrollController.animateTo(
                                  0,
                                  duration:
                                      const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                                return;
                              }
                              _saveLessonFromForm(
                                id: existingPlan?.id,
                                title: titleController.text.trim(),
                                classroom: formClassroom,
                                date: selectedDate,
                                startTime: startTime,
                                endTime: endTime,
                                category: selectedCategory,
                                theme: themeController.text.trim(),
                                objectiveText:
                                    objectiveController.text.trim(),
                                materialsText:
                                    materialsController.text.trim(),
                                method: methodController.text.trim(),
                                activitiesText:
                                    activitiesController.text.trim(),
                                duration: durationMinutes,
                                notes: notesController.text.trim(),
                                status: LessonPlanStatus.draft,
                              );
                              Navigator.pop(ctx);
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: AppPrimaryButton(
                            text: isEditing
                                ? 'Update Lesson'
                                : 'Save Lesson Plan',
                            onPressed: () {
                              if (titleController.text.trim().isEmpty) {
                                setModalState(() {
                                  titleError =
                                      'Please enter a lesson title.';
                                });
                                formScrollController.animateTo(
                                  0,
                                  duration:
                                      const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                                return;
                              }
                              if (objectiveController.text.trim().isEmpty) {
                                setModalState(() {
                                  objectiveError =
                                      'Please enter at least one learning objective.';
                                });
                                formScrollController.animateTo(
                                  380,
                                  duration:
                                      const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                                return;
                              }
                              _saveLessonFromForm(
                                id: existingPlan?.id,
                                title: titleController.text.trim(),
                                classroom: formClassroom,
                                date: selectedDate,
                                startTime: startTime,
                                endTime: endTime,
                                category: selectedCategory,
                                theme: themeController.text.trim(),
                                objectiveText:
                                    objectiveController.text.trim(),
                                materialsText:
                                    materialsController.text.trim(),
                                method: methodController.text.trim(),
                                activitiesText:
                                    activitiesController.text.trim(),
                                duration: durationMinutes,
                                notes: notesController.text.trim(),
                                status: planStatus,
                              );
                              Navigator.pop(ctx);
                            },
                          ),
                        ),
                      ],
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

  void _saveLessonFromForm({
    String? id,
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
  }) {
    final objectives = objectiveText
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final materials = materialsText
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final activities = activitiesText
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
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
      theme: theme.isNotEmpty ? theme : 'General Play & Exploration',
      objectives: objectives.isNotEmpty
          ? objectives
          : ['Participate and engage with curiosity.'],
      materials: materials,
      teachingMethod: method.isNotEmpty
          ? method
          : 'Interactive Circle & Guided Exploration',
      stepActivities: activities,
      estimatedDurationMinutes: duration,
      planStatus: status,
      teacherNotes: notes.isNotEmpty ? notes : '',
      iconEmoji: catInfo.emoji,
    );

    repo.saveLessonPlan(plan);
    if (id != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lesson plan updated successfully.'),
          backgroundColor: AppColorsDark.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lesson plan created successfully.'),
          backgroundColor: AppColorsDark.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignedClasses = repo.assignedClassrooms;

    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Compact AppScaffoldHeader (No duplicate + button)
            AppScaffoldHeader(
              title: 'Lesson Planner',
              subtitle: 'Lesson Plan Management',
              showBackButton: widget.showAppBarBackButton,
            ),

            // 1b. Full-width Classroom Selector (AppDropdownField under title)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              child: AppDropdownField<ClassroomModel>(
                label: 'Classroom',
                value: assignedClasses
                        .any((c) => c.id == _selectedClassroom.id)
                    ? _selectedClassroom
                    : (assignedClasses.isNotEmpty
                        ? assignedClasses.first
                        : repo.classrooms.first),
                items: assignedClasses.map((c) {
                  return DropdownMenuItem<ClassroomModel>(
                    value: c,
                    child: Text(c.name),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedClassroom = val);
                },
              ),
            ),

            const SizedBox(height: AppSpacing.s8),

            // 2. Tabs "Weekly Planner | All Lessons": Equal widths & clear selected state
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              child: SegmentedChoice<int>(
                height: 44,
                options: const [
                  SegmentedOption(
                    value: 0,
                    label: 'Weekly Planner',
                    icon: Icons.calendar_view_week_rounded,
                  ),
                  SegmentedOption(
                    value: 1,
                    label: 'All Lessons',
                    icon: Icons.format_list_bulleted_rounded,
                  ),
                ],
                selectedValue: _tabIndex,
                onSelected: (idx) {
                  setState(() {
                    _tabIndex = idx;
                    _tabController.animateTo(idx);
                  });
                },
              ),
            ),

            const SizedBox(height: AppSpacing.s12),

            // Tab Views
            Expanded(
              child: _live != null && _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _live != null && _loadFailed
                      ? Center(
                          child: TextButton(
                            onPressed: () => setState(_watchPlans),
                            child: const Text('Could not load lesson plans. Retry'),
                          ),
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildWeeklyPlannerTab(),
                            _buildAllLessonsTab(),
                          ],
                        ),
            ),
          ],
        ),
      ),

      // 8. Extended Floating Action Button with bottom margin (No duplicate + in header)
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.s8),
        child: FloatingActionButton.extended(
          onPressed: () => _openLessonPlanFormSheet(),
          backgroundColor: AppColorsDark.primary,
          foregroundColor: AppColorsDark.textPrimary,
          icon: const Icon(Icons.add_rounded),
          label: Text(
            'New Lesson Plan',
            style: AppTypography.section(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 1: WEEKLY PLANNER TAB
  // -------------------------------------------------------------
  Widget _buildWeeklyPlannerTab() {
    final plans = _plans;

    // Summary counters
    final totalLessons = plans.length;
    final plannedCount =
        plans.where((p) => p.planStatus == LessonPlanStatus.planned).length;
    final completedCount =
        plans.where((p) => p.planStatus == LessonPlanStatus.completed).length;
    final draftCount =
        plans.where((p) => p.planStatus == LessonPlanStatus.draft).length;

    // Plans for selected day
    final dayPlans = plans.where((p) {
      return p.date.year == _selectedDay.year &&
          p.date.month == _selectedDay.month &&
          p.date.day == _selectedDay.day;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.s4,
        AppSpacing.screenHorizontal,
        AppSpacing.fabListBottomPadding + 24, // Guarantees content not hidden behind FAB
      ),
      children: [
        // 3. Week Navigation Bar [<] "Nov 23 – 27, 2026" [>] with "Today" pill
        _buildWeekNavigator(),

        const SizedBox(height: AppSpacing.s12),

        // 4. Monday to Friday 5 Equal Day Chips
        _buildMondayToFridaySelector(plans),

        const SizedBox(height: AppSpacing.s16),

        // 5. Stats Overview 4 Equal Tiles (Total, Planned, Completed, Drafts)
        _buildLessonOverviewCards(
          total: totalLessons,
          planned: plannedCount,
          completed: completedCount,
          draft: draftCount,
        ),

        const SizedBox(height: AppSpacing.s16),

        // SmartNest AI Lesson Ideas Card
        _buildSmartNestAiSuggestionCard(),

        const SizedBox(height: AppSpacing.s16),

        // 6. Quick Lesson Templates Carousel (width = 72% of screen)
        _buildLessonTemplatesSection(),

        const SizedBox(height: AppSpacing.s16),

        // 7. Schedule: Day section with EmptyState fallback
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Schedule: ${DateFormat('EEEE').format(_selectedDay)}',
              style: AppTypography.section(fontSize: 16),
            ),
            StatusChip.info(
              label: '${dayPlans.length} Lessons',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),

        if (dayPlans.isEmpty) ...[
          EmptyState(
            title:
                'No lessons planned for ${DateFormat('EEEE').format(_selectedDay)}',
            hint:
                'Tap below to plan a lesson or pick a quick template.',
            buttonText: 'Plan a lesson',
            onButtonPressed: () => _openLessonPlanFormSheet(),
          ),
        ] else ...[
          ...dayPlans.map((plan) => _buildLessonPlanCard(plan)),
        ],
      ],
    );
  }

  // 3. Week Navigator Bar (Same height as other cards)
  Widget _buildWeekNavigator() {
    final friday = _currentWeekMonday.add(const Duration(days: 4));
    final weekStr =
        '${DateFormat('MMM d').format(_currentWeekMonday)} – ${DateFormat('d, y').format(friday)}';

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: AppColorsDark.textPrimary,
            ),
            tooltip: 'Previous Week'.tr(),
            visualDensity: VisualDensity.compact,
            onPressed: () => _changeWeek(-1),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Weekly Schedule',
                  style: AppTypography.caption(
                    color: AppColorsDark.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    weekStr,
                    style: AppTypography.section(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusChip.info(
                label: 'Today',
                onTap: _resetToCurrentWeek,
              ),
              IconButton(
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColorsDark.textPrimary,
                ),
                tooltip: 'Next Week'.tr(),
                visualDensity: VisualDensity.compact,
                onPressed: () => _changeWeek(1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 4. Monday to Friday 5 Equal Day Chips in a Row
  Widget _buildMondayToFridaySelector(List<LessonPlanModel> plans) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Row(
      children: _weekDays.map((day) {
        final isSelected = day.year == _selectedDay.year &&
            day.month == _selectedDay.month &&
            day.day == _selectedDay.day;
        final isToday = day.year == today.year &&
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
            borderRadius: AppRadius.cardRadius,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColorsDark.primary
                    : AppColorsDark.surface,
                borderRadius: AppRadius.cardRadius,
                border: Border.all(
                  color: isSelected
                      ? AppColorsDark.primary
                      : (isToday
                          ? AppColorsDark.primary
                          : AppColorsDark.border),
                  width: isToday ? 1.5 : 1.0,
                ),
                boxShadow: isSelected ? AppElevation.cardShadow : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    dayName,
                    style: AppTypography.caption(
                      color: isSelected
                          ? AppColorsDark.textPrimary
                          : AppColorsDark.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dayNum,
                    style: AppTypography.section(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? AppColorsDark.textPrimary
                          : AppColorsDark.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (dayPlanCount > 0)
                    Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.25)
                            : AppColorsDark.surfaceElevated,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? null
                            : Border.all(
                                color: AppColorsDark.border,
                                width: 0.8,
                              ),
                      ),
                      child: Text(
                        '$dayPlanCount',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : AppColorsDark.primary,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 18),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // 5. Lesson Overview Stats: 4 Equal Tiles, Same Height, Colored Icon, Number 20/700, Label 12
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
          AppColorsDark.info,
        ),
        const SizedBox(width: AppSpacing.s8),
        _buildSummaryCard(
          'Planned',
          '$planned',
          Icons.calendar_today_rounded,
          AppColorsDark.primary,
        ),
        const SizedBox(width: AppSpacing.s8),
        _buildSummaryCard(
          'Completed',
          '$completed',
          Icons.check_circle_rounded,
          AppColorsDark.success,
        ),
        const SizedBox(width: AppSpacing.s8),
        _buildSummaryCard(
          'Drafts',
          '$draft',
          Icons.edit_note_rounded,
          AppColorsDark.warning,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        height: 80,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: AppColorsDark.surface,
          borderRadius: AppRadius.inputRadius,
          border: Border.all(color: AppColorsDark.border, width: 1.0),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTypography.title(
                fontSize: 20,
                color: color,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppTypography.caption(
                  fontSize: 12,
                  color: AppColorsDark.textSecondary,
                ),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SmartNest AI Lesson Ideas Card
  Widget _buildSmartNestAiSuggestionCard() {
    return AppCard(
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
                    size: 16,
                    color: AppColorsDark.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'SmartNest AI Lesson Ideas',
                    style: AppTypography.section(
                      fontSize: 14,
                      color: AppColorsDark.textPrimary,
                    ),
                  ),
                ],
              ),
              StatusChip.info(label: 'Simulation'),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            '"Your class enjoyed shape matching last week. Try a classroom shape hunt for your next activity."',
            style: AppTypography.body(
              color: AppColorsDark.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Align(
            alignment: Alignment.centerRight,
            child: AppSecondaryButton(
              text: 'Use Suggestion & Edit Plan',
              icon: const Icon(Icons.lightbulb_outline_rounded, size: 16),
              onPressed: () {
                _openLessonPlanFormSheet(
                  aiSuggestedTitle:
                      'Classroom Shape Hunt & Geometric Sorting',
                  aiSuggestedCategory: 'Early Mathematics',
                  aiSuggestedTheme: 'Geometric Shapes in Real Life',
                  aiSuggestedObjective:
                      'Identify circles, squares, and triangles in everyday objects and sort into bins.',
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // 6. Reusable Lesson Templates Carousel (Card width = 72% of screen)
  Widget _buildLessonTemplatesSection() {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth * 0.72).clamp(240.0, 320.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Quick Lesson Templates',
              style: AppTypography.section(fontSize: 15),
            ),
            StatusChip.info(
              label: '${LessonPlanTemplate.allTemplates.length} Available',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        SizedBox(
          height: 140,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (int index = 0;
                    index < LessonPlanTemplate.allTemplates.length;
                    index++) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.s8),
                  () {
                    final tmpl = LessonPlanTemplate.allTemplates[index];
                    final catInfo =
                        LessonPlanCategoryInfo.getCategoryInfo(tmpl.category);
                    return InkWell(
                      onTap: () => _openLessonPlanFormSheet(template: tmpl),
                      borderRadius: AppRadius.cardRadius,
                      child: Container(
                        width: cardWidth,
                        padding: const EdgeInsets.all(AppSpacing.s12),
                        decoration: BoxDecoration(
                          color: AppColorsDark.surface,
                          borderRadius: AppRadius.cardRadius,
                          border: Border.all(
                            color: AppColorsDark.border,
                            width: 1.0,
                          ),
                          boxShadow: AppElevation.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: StatusChip(
                                    label: tmpl.category,
                                    color: catInfo.color,
                                    icon: catInfo.icon,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                StatusChip.neutral(
                                  label: '${tmpl.durationMinutes}m',
                                  icon: Icons.schedule_rounded,
                                ),
                              ],
                            ),
                            Text(
                              tmpl.templateName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.section(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              tmpl.theme,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(
                                color: AppColorsDark.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }(),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Lesson Plan Card
  Widget _buildLessonPlanCard(LessonPlanModel plan) {
    final catInfo = LessonPlanCategoryInfo.getCategoryInfo(plan.category);
    final isExpanded = _expandedPlanIds.contains(plan.id);

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Category Icon, Title, Status Chip
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColorsDark.surfaceElevated,
                  borderRadius: AppRadius.inputRadius,
                  border: Border.all(color: AppColorsDark.border),
                ),
                child: Text(
                  plan.iconEmoji,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.title,
                      style: AppTypography.section(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '${plan.startTime} - ${plan.endTime}',
                          style: AppTypography.caption(
                            color: AppColorsDark.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '•',
                          style: AppTypography.caption(
                            color: AppColorsDark.textDisabled,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${plan.estimatedDurationMinutes} mins',
                          style: AppTypography.caption(
                            color: AppColorsDark.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              _buildPlanStatusChip(plan.planStatus),
            ],
          ),

          const SizedBox(height: AppSpacing.s8),

          // Category Badge & Theme
          Row(
            children: [
              StatusChip(
                label: plan.category,
                color: catInfo.color,
                icon: catInfo.icon,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Theme: ${plan.theme}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(
                    color: AppColorsDark.textSecondary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.s8),

          // Objective Summary
          Text(
            plan.objectives.isNotEmpty
                ? plan.objectives.first
                : 'Early childhood learning experience',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body(
              color: AppColorsDark.textPrimary,
            ),
          ),

          const SizedBox(height: AppSpacing.s8),

          // Materials Preview Chips
          if (plan.materials.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: plan.materials.take(3).map((m) {
                return StatusChip.neutral(label: m);
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.s8),
          ],

          // Expandable Section
          if (isExpanded) ...[
            const Divider(
              height: 14,
              color: AppColorsDark.border,
            ),
            if (plan.stepActivities.isNotEmpty) ...[
              Text(
                'Step-by-Step Activities:',
                style: AppTypography.caption(
                  color: AppColorsDark.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              ...plan.stepActivities.map(
                (act) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '• $act',
                    style: AppTypography.body(fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (plan.teachingMethod.isNotEmpty) ...[
              Text(
                'Teaching Method: ${plan.teachingMethod}',
                style: AppTypography.body(
                  fontSize: 13,
                  color: AppColorsDark.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (plan.teacherNotes != null &&
                plan.teacherNotes!.isNotEmpty) ...[
              Text(
                'Teacher Notes: ${plan.teacherNotes}',
                style: AppTypography.caption(
                  color: AppColorsDark.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
            ],
          ],

          // Actions Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppTextButton(
                text: isExpanded ? 'Less Details' : 'More Details',
                icon: Icon(
                  isExpanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 16,
                  color: AppColorsDark.primary,
                ),
                onPressed: () {
                  setState(() {
                    if (isExpanded) {
                      _expandedPlanIds.remove(plan.id);
                    } else {
                      _expandedPlanIds.add(plan.id);
                    }
                  });
                },
              ),

              if (_live != null)
                _buildLiveLessonActions(plan)
              else
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        plan.planStatus == LessonPlanStatus.completed
                            ? Icons.check_circle_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 20,
                        color: plan.planStatus == LessonPlanStatus.completed
                            ? AppColorsDark.success
                            : AppColorsDark.textSecondary,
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
                            backgroundColor: AppColorsDark.success,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: AppColorsDark.primary,
                      ),
                      tooltip: 'Duplicate Lesson',
                      onPressed: () {
                        repo.duplicateLessonPlan(plan.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Lesson plan duplicated as Draft.',
                            ),
                            backgroundColor: AppColorsDark.primary,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: AppColorsDark.primary,
                      ),
                      tooltip: 'Edit Lesson',
                      onPressed: () =>
                          _openLessonPlanFormSheet(existingPlan: plan),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColorsDark.danger,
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

  Widget _buildPlanStatusChip(LessonPlanStatus status) {
    switch (status) {
      case LessonPlanStatus.completed:
        return StatusChip.success(label: status.label);
      case LessonPlanStatus.planned:
        return StatusChip.info(label: status.label);
      case LessonPlanStatus.draft:
        return StatusChip.warning(label: status.label);
      case LessonPlanStatus.cancelled:
        return StatusChip.danger(label: status.label);
    }
  }

  void _confirmDeleteLesson(LessonPlanModel plan) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: AppColorsDark.surface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
        title: Text(
          'Delete Lesson Plan?',
          style: AppTypography.section(fontSize: 18),
        ),
        content: Text(
          'Are you sure you want to delete "${plan.title}"?\n\nNote: Deleting this plan will not remove any completed classroom activity records.',
          style: AppTypography.body(color: AppColorsDark.textSecondary),
        ),
        actions: [
          AppTextButton(
            text: 'Cancel',
            onPressed: () => Navigator.pop(dCtx),
          ),
          AppPrimaryButton(
            text: 'Delete',
            onPressed: () {
              repo.deleteLessonPlan(plan.id);
              Navigator.pop(dCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Lesson plan removed.'),
                  backgroundColor: AppColorsDark.danger,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 2: ALL LESSONS TAB (SEARCHABLE & FILTERABLE)
  // -------------------------------------------------------------
  Widget _buildAllLessonsTab() {
    var list = _plans;

    if (_selectedCategoryFilter != 'All') {
      list =
          list.where((p) => p.category == _selectedCategoryFilter).toList();
    }

    if (_selectedStatusFilter != 'All') {
      list = list
          .where((p) => p.planStatus.label == _selectedStatusFilter)
          .toList();
    }

    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((p) {
        return p.title.toLowerCase().contains(query) ||
            p.theme.toLowerCase().contains(query) ||
            p.category.toLowerCase().contains(query) ||
            p.objectives.any((o) => o.toLowerCase().contains(query));
      }).toList();
    }

    return Column(
      children: [
        // Filter Controls
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.s8,
          ),
          child: Column(
            children: [
              AppTextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                hintText: 'Search by title, theme, objective...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColorsDark.textSecondary,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.clear_rounded,
                          size: 18,
                          color: AppColorsDark.textSecondary,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              const SizedBox(height: AppSpacing.s8),

              // Category & Status Dropdown Filters
              Row(
                children: [
                  Expanded(
                    child: AppDropdownField<String>(
                      label: 'Category',
                      value: _selectedCategoryFilter,
                      items: [
                        'All',
                        ...LessonPlanCategoryInfo.allCategories
                            .map((c) => c.name),
                      ].map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategoryFilter = val);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: AppDropdownField<String>(
                      label: 'Status',
                      value: _selectedStatusFilter,
                      items: [
                        'All',
                        'Planned',
                        'Completed',
                        'Draft',
                        'Cancelled',
                      ].map((st) {
                        return DropdownMenuItem<String>(
                          value: st,
                          child: Text(st),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedStatusFilter = val);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        Divider(height: 1, color: AppColorsDark.border),

        // All Lessons List
        Expanded(
          child: list.isEmpty
              ? EmptyState(
                  title: 'No lesson plans found',
                  hint:
                      'Try adjusting your search query or filters, or tap below to create a new plan.',
                  buttonText: 'Create Lesson Plan',
                  onButtonPressed: () => _openLessonPlanFormSheet(),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.s8,
                    AppSpacing.screenHorizontal,
                    AppSpacing.fabListBottomPadding + 24,
                  ),
                  itemCount: list.length,
                  itemBuilder: (ctx, index) {
                    return _buildLessonPlanCard(list[index]);
                  },
                ),
        ),
      ],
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
}
