import 'package:flutter/material.dart';

import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../data/firebase_teacher_observations.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class FirebaseTeacherObservationsScreen extends StatefulWidget {
  const FirebaseTeacherObservationsScreen({
    super.key,
    required this.repository,
    required this.students,
    required this.onBack,
  });

  final TeacherObservations repository;
  final List<ChildModel> students;
  final VoidCallback onBack;

  @override
  State<FirebaseTeacherObservationsScreen> createState() =>
      _FirebaseTeacherObservationsScreenState();
}

class _FirebaseTeacherObservationsScreenState
    extends State<FirebaseTeacherObservationsScreen> {
  late final _records = widget.repository.watch();
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not complete the action. Check your access and reopen the observation.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit([TeacherObservation? record]) => _run(() async {
    final notes = record == null
        ? ''
        : await widget.repository.readNotes(record.model.id, record.revision);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => _ObservationEditor(
        students: widget.students,
        id: record?.model.id ?? widget.repository.newId(),
        observation: record?.model,
        notes: notes,
        onSave: (model) =>
            widget.repository.saveDraft(model, record?.revision ?? 0),
      ),
    );
  });

  Future<void> _review(TeacherObservation record) => _run(() async {
    final model = record.model;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text('Review for parents'),
        content: SingleChildScrollView(
          child: Text(
            [
              model.studentName,
              MaterialLocalizations.of(context).formatMediumDate(model.date),
              model.title,
              model.categories.join(', '),
              model.indicator.label,
              model.description,
            ].join('\n\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Publish'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await widget.repository.publish(record);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.palette.background,
    appBar: AppBar(
      leading: BackButton(onPressed: widget.onBack),
      title: Text(
        'Child Observations',
        style: TeacherTextStyles.sectionHeading(),
      ),
    ),
    body: StreamBuilder<List<TeacherObservation>>(
      stream: _records,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load classroom observations.'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final enrolled = widget.students.map((student) => student.id).toSet();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              onPressed: _busy || enrolled.isEmpty ? null : () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Record Observation'),
            ),
            if (snapshot.data!.isEmpty)
              const ListTile(title: Text('No observations yet.')),
            for (final record in snapshot.data!)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.model.title,
                        style: TeacherTextStyles.cardTitle(),
                      ),
                      Text(
                        '${record.model.studentName} · ${record.model.isParentVisible ? 'Published' : 'Private draft'}',
                      ),
                      Text(record.model.indicator.label),
                      if (record.model.description.isNotEmpty)
                        Text(record.model.description),
                      if (enrolled.contains(record.model.studentId))
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: _busy ? null : () => _edit(record),
                              child: Text(
                                record.model.isParentVisible
                                    ? 'Edit as draft'
                                    : 'Edit Observation',
                              ),
                            ),
                            if (record.model.isDraft &&
                                record.model.description.isNotEmpty)
                              TextButton(
                                onPressed: _busy ? null : () => _review(record),
                                child: const Text('Review for parents'),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _ObservationEditor extends StatefulWidget {
  const _ObservationEditor({
    required this.students,
    required this.id,
    required this.observation,
    required this.notes,
    required this.onSave,
  });

  final List<ChildModel> students;
  final String id;
  final ChildObservationModel? observation;
  final String notes;
  final Future<void> Function(ChildObservationModel) onSave;

  @override
  State<_ObservationEditor> createState() => _ObservationEditorState();
}

class _ObservationEditorState extends State<_ObservationEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.observation?.title);
  late final _summary = TextEditingController(
    text: widget.observation?.description,
  );
  late final _notes = TextEditingController(text: widget.notes);
  late final _categories = {...?widget.observation?.categories};
  late String _student =
      widget.observation?.studentId ?? widget.students.first.id;
  late var _indicator =
      widget.observation?.indicator ?? LearningObservationIndicator.notObserved;
  late DateTime _date = widget.observation?.date ?? DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_categories.isEmpty) {
      setState(() => _error = 'Select at least one category.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final student = widget.students.firstWhere(
      (student) => student.id == _student,
    );
    try {
      await widget.onSave(
        ChildObservationModel(
          id: widget.id,
          studentId: student.id,
          studentName: student.name,
          studentAvatar: student.avatarEmoji,
          date: _date,
          domain: _categories.first,
          categories: _categories.toList(),
          indicator: _indicator,
          title: _title.text,
          description: _summary.text,
          observationNotes: _notes.text,
          aiSuggestedSummary: '',
          isDraft: true,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save the draft. Check your access or reopen the observation.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.observation == null ? 'Record Observation' : 'Edit Observation',
    ),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _student,
              decoration: const InputDecoration(labelText: 'Student'),
              items: [
                for (final student in widget.students)
                  DropdownMenuItem(
                    value: student.id,
                    child: Text(student.name),
                  ),
              ],
              onChanged: _saving || widget.observation != null
                  ? null
                  : (value) => setState(() => _student = value!),
            ),
            TextButton(
              onPressed: _saving
                  ? null
                  : () async {
                      final now = DateTime.now();
                      final selected = await showDatePicker(
                        context: context,
                        useRootNavigator: false,
                        initialDate: _date.toLocal(),
                        firstDate: DateTime(1900),
                        lastDate: now,
                      );
                      if (selected != null && mounted) {
                        setState(() => _date = selected);
                      }
                    },
              child: Text(
                MaterialLocalizations.of(context)
                    .formatMediumDate(_date.toLocal()),
              ),
            ),
            TextFormField(
              controller: _title,
              enabled: !_saving,
              maxLength: 120,
              decoration: const InputDecoration(labelText: 'Observation Title'),
              validator: (value) =>
                  value!.trim().isEmpty ? 'Enter a title.' : null,
            ),
            const Text('Observation Categories'),
            Wrap(
              spacing: 6,
              children: [
                for (final category in observationCategories)
                  FilterChip(
                    label: Text(category),
                    selected: _categories.contains(category),
                    onSelected: _saving
                        ? null
                        : (selected) => setState(() {
                            if (selected) {
                              _categories.add(category);
                            } else {
                              _categories.remove(category);
                            }
                          }),
                  ),
              ],
            ),
            DropdownButtonFormField<LearningObservationIndicator>(
              initialValue: _indicator,
              decoration: const InputDecoration(
                labelText: 'Learning Observation Indicator',
              ),
              items: [
                for (final indicator in LearningObservationIndicator.values)
                  DropdownMenuItem(
                    value: indicator,
                    child: Text(indicator.label),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _indicator = value!),
            ),
            TextField(
              controller: _notes,
              enabled: !_saving,
              maxLength: 4000,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Private Teacher Notes',
              ),
            ),
            TextField(
              controller: _summary,
              enabled: !_saving,
              maxLength: 2000,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Summary for Parents',
              ),
            ),
            if (widget.observation?.isParentVisible == true)
              const Text(
                'Saving this edit removes it from parent view until you publish it again.',
              ),
            if (_error != null) Text(_error!),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: const Text('Save Draft'),
      ),
    ],
  );
}
