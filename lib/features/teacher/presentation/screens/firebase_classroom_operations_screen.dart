import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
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
    this.openDailyActivity,
  });

  final ClassroomOperations repository;
  final String classId;
  final String classroomName;
  final List<ChildModel> students;
  final VoidCallback onBack;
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
            child: const Text('Back'),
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
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        leading: BackButton(onPressed: widget.onBack),
        title: Text(
          widget.classroomName,
          style: TeacherTextStyles.sectionHeading(),
        ),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Classroom Plans'),
            Tab(text: 'Meals'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          _buildPlans(),
          Builder(builder: (_) => _buildMeals()),
        ],
      ),
    ),
  );

  Widget _buildPlans() => StreamBuilder<List<ClassroomPlan>>(
    stream: _plans,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Center(child: Text('Unable to load classroom plans.'));
      }
      final plans = snapshot.data;
      if (plans == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: _busy ? null : () => _editPlan(),
            icon: const Icon(Icons.add),
            label: const Text('Plan Activity'),
          ),
          if (plans.isEmpty)
            const ListTile(title: Text('No classroom activities planned.')),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(plan.title, style: TeacherTextStyles.cardTitle()),
            Text(
              '${classroomMealDate(plan.scheduledDate)} · ${plan.startTime}–${plan.endTime} · $status',
            ),
            Text(plan.description),
            for (final item in plan.preparationChecklist)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item.label),
                value: item.isCompleted,
                onChanged: !planned || _busy
                    ? null
                    : (value) => _run(
                        () => widget.repository.checkItem(entry, item, value!),
                      ),
              ),
            Wrap(
              children: [
                if (planned)
                  TextButton(
                    onPressed: _busy ? null : () => _editPlan(entry),
                    child: const Text('Edit'),
                  ),
                if (planned)
                  TextButton(
                    onPressed: _busy ? null : () => _cancel(entry),
                    child: const Text('Cancel Plan'),
                  ),
                if (widget.openDailyActivity != null &&
                    (planned || entry.dailyActivityId != null))
                  TextButton(
                    onPressed: _busy ? null : () => _openDaily(entry),
                    child: Text(
                      planned ? 'Create Daily Draft' : 'Open Daily Record',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeals() {
    if (_studentId == null) {
      return const Center(child: Text('No students enrolled.'));
    }
    if (_meals == null) _reloadMeals();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          initialValue: _studentId,
          decoration: const InputDecoration(labelText: 'Student'),
          items: [
            for (final student in widget.students)
              DropdownMenuItem(value: student.id, child: Text(student.name)),
          ],
          onChanged: _busy
              ? null
              : (value) => setState(() {
                  _studentId = value;
                  _reloadMeals();
                }),
        ),
        TextButton.icon(
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(classroomMealDate(_date)),
          onPressed: _busy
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
        ),
        FutureBuilder<List<ClassroomMeal>>(
          future: _meals,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () => setState(_reloadMeals),
                child: const Text('Unable to load meals. Retry'),
              );
            }
            final meals = {
              for (final entry in snapshot.data ?? <ClassroomMeal>[])
                entry.meal.mealType: entry,
            };
            return Column(
              children: [
                for (final type in MealType.values)
                  Card(
                    child: ListTile(
                      title: Text(_mealLabel(type)),
                      subtitle: Text(switch (meals[type]) {
                        final entry? =>
                          '${entry.meal.consumptionLabel} · ${entry.published ? 'Published' : 'Draft'}',
                        null => 'No meal recorded',
                      }),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: _busy ? null : () => _editMeal(type, meals[type]),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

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

  TimeOfDay _parseClock(String time) =>
      TimeOfDay.fromDateTime(DateFormat('hh:mm a', 'en_US').parse(time));
  String _formatClock(TimeOfDay time) => DateFormat(
    'hh:mm a',
    'en_US',
  ).format(DateTime(2000, 1, 1, time.hour, time.minute));

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _materials,
      _goals,
      _checklist,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final labels = _lines(_checklist.text);
    final duration =
        (_end.hour - _start.hour) * 60 + _end.minute - _start.minute;
    if (_title.text.trim().isEmpty ||
        _description.text.trim().isEmpty ||
        duration <= 0 ||
        labels.toSet().length != labels.length) {
      setState(
        () => _failure = 'Enter a title, description, valid time range and distinct checklist items.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _failure = null;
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
          title: _title.text,
          description: _description.text,
          category: _category,
          scheduledDate: _date,
          startTime: _formatClock(_start),
          endTime: _formatClock(_end),
          durationMinutes: duration,
          learningObjectives: _lines(_goals.text),
          materialsRequired: _materials.text,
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
  Widget build(BuildContext context) => _RecordDialog(
    title: _plan == null ? 'Plan Activity' : 'Edit Activity Plan',
    busy: _saving,
    error: _failure,
    actions: [
      FilledButton(
        onPressed: _saving ? null : _save,
        child: const Text('Save Plan'),
      ),
    ],
    fields: [
      _input('Activity Title', _title, 120),
      _input('Description', _description, 2000),
      DropdownButtonFormField<String>(
        initialValue: _category,
        decoration: const InputDecoration(labelText: 'Category'),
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
      DropdownButtonFormField<String>(
        initialValue: _lessonId ?? '',
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Linked Lesson'),
        items: [
          const DropdownMenuItem(value: '', child: Text('No linked lesson')),
          for (final entry in widget.lessons.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _saving
            ? null
            : (value) => setState(() => _lessonId = value == '' ? null : value),
      ),
      Wrap(
        children: [
          TextButton(
            onPressed: _saving
                ? null
                : () async {
                    final date = await showDatePicker(
                      context: context,
                      useRootNavigator: false,
                      initialDate: _date,
                      firstDate: DateTime(1970),
                      lastDate: DateTime(9999, 12, 31),
                    );
                    if (date != null && mounted) setState(() => _date = date);
                  },
            child: Text(classroomMealDate(_date)),
          ),
          for (final start in [true, false])
            TextButton(
              onPressed: _saving
                  ? null
                  : () async {
                      final time = await showTimePicker(
                        context: context,
                        useRootNavigator: false,
                        initialTime: start ? _start : _end,
                      );
                      if (time == null || !mounted) return;
                      setState(() {
                        if (start) {
                          _start = time;
                        } else {
                          _end = time;
                        }
                      });
                    },
              child: Text(
                start
                    ? 'Start: ${_formatClock(_start)}'
                    : 'End: ${_formatClock(_end)}',
              ),
            ),
        ],
      ),
      _input('Learning Goals (one per line)', _goals, 500, lines: 2),
      _input('Materials', _materials, 500, lines: 2),
      _input(
        'Preparation Checklist (one per line)',
        _checklist,
        4000,
        lines: 3,
      ),
    ],
  );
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
  late final _time = TextEditingController(text: _meal?.time);
  late final _foods = TextEditingController(text: _meal?.foodItems.join('\n'));
  late final _private = TextEditingController(text: widget.current?.dietNotes);
  late final _parent = TextEditingController(text: _meal?.teacherNote);
  late var _consumption =
      _meal?.consumptionStatus ?? MealConsumptionStatus.notRecorded;
  bool _saving = false;
  String? _failure;

  @override
  void dispose() {
    for (final controller in [_time, _foods, _private, _parent]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save(bool publish) async {
    final time = _time.text.trim();
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(time) ||
        (publish && _consumption == MealConsumptionStatus.notRecorded)) {
      setState(
        () => _failure = 'Enter a valid serving time and record consumption before publishing.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _failure = null;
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
          teacherNote: _parent.text,
        ),
        _private.text,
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
  Widget build(BuildContext context) => _RecordDialog(
    title: _mealLabel(widget.type),
    busy: _saving,
    error: _failure,
    actions: [
      TextButton(
        onPressed: _saving ? null : () => _save(false),
        child: Text(
          widget.current?.published == true ? 'Make Private' : 'Save Draft',
        ),
      ),
      FilledButton(
        onPressed: _saving ? null : () => _save(true),
        child: const Text('Publish'),
      ),
    ],
    fields: [
      _input('Serving time (HH:mm)', _time, 5),
      _input('Food served (one item per line)', _foods, 2000, lines: 3),
      DropdownButtonFormField<MealConsumptionStatus>(
        initialValue: _consumption,
        decoration: const InputDecoration(labelText: 'Observed Consumption'),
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
      _input('Private Diet Notes', _private, 2000, lines: 3),
      _input('Note for Parents', _parent, 1000, lines: 3),
    ],
  );
}

Widget _input(
  String label,
  TextEditingController controller,
  int limit, {
  int lines = 1,
}) => TextField(
  controller: controller,
  maxLength: limit,
  maxLines: lines,
  decoration: InputDecoration(labelText: label),
);

class _RecordDialog extends StatelessWidget {
  const _RecordDialog({
    required this.title,
    required this.busy,
    required this.error,
    required this.fields,
    required this.actions,
  });
  final String title;
  final bool busy;
  final String? error;
  final List<Widget> fields;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...fields,
          if (error != null)
            Text(error!, style: const TextStyle(color: AppColors.error)),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Back'),
      ),
      ...actions,
    ],
  );
}
