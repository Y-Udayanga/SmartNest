import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_dark_tokens.dart';
import '../../../../core/widgets/design_system/app_buttons.dart';
import '../../../../core/widgets/design_system/app_card.dart';
import '../../../../core/widgets/design_system/app_scaffold_header.dart';
import '../../../../core/widgets/design_system/app_text_field.dart';
import '../../../../core/widgets/design_system/empty_state.dart';
import '../../../../core/widgets/design_system/error_state.dart';
import '../../../../core/widgets/design_system/status_chip.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../data/firebase_teacher_observations.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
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
  String _activeFilter = 'All'; // 'All', 'Published', 'Drafts'
  String _searchQuery = '';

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
          backgroundColor: AppColorsDark.danger,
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
        backgroundColor: AppColorsDark.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
          side: const BorderSide(color: AppColorsDark.border, width: 1),
        ),
        title: Text(
          'Review for parents',
          style: AppTypography.title(color: AppColorsDark.textPrimary),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                model.studentName,
                style: AppTypography.section(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColorsDark.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEEE, d MMMM yyyy').format(model.date),
                style: AppTypography.caption(color: AppColorsDark.textSecondary),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                model.title,
                style: AppTypography.section(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColorsDark.primary,
                ),
              ),
              if (model.categories.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  model.categories.join(' • '),
                  style: AppTypography.caption(color: AppColorsDark.textSecondary),
                ),
              ],
              const SizedBox(height: 8),
              StatusChip.info(label: model.indicator.label),
              if (model.description.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s12),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s12),
                  decoration: BoxDecoration(
                    color: AppColorsDark.surface,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    border: Border.all(color: AppColorsDark.border, width: 1),
                  ),
                  child: Text(
                    model.description,
                    style: AppTypography.body(color: AppColorsDark.textPrimary),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: AppTypography.body(
                color: AppColorsDark.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColorsDark.success,
              foregroundColor: const Color(0xFF0B1220),
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.buttonRadius,
              ),
            ),
            child: Text('Publish'.tr()),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await widget.repository.publish(record);
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: Column(
          children: [
            AppScaffoldHeader(
              title: 'Child Observations',
              subtitle: 'Track development & share with parents',
              onBack: widget.onBack,
            ),
            Expanded(
              child: StreamBuilder<List<TeacherObservation>>(
                stream: _records,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s16),
                        child: ErrorState(
                          message: 'Unable to load classroom observations.',
                          onRetry: () => setState(() {}),
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColorsDark.primary,
                      ),
                    );
                  }

                  final allRecords = snapshot.data!;
                  final enrolled =
                      widget.students.map((student) => student.id).toSet();

                  final publishedCount = allRecords
                      .where((r) => r.model.isParentVisible)
                      .length;
                  final draftCount =
                      allRecords.where((r) => r.model.isDraft).length;

                  // Filtered observations
                  final filtered = allRecords.where((record) {
                    if (_activeFilter == 'Published' &&
                        !record.model.isParentVisible) {
                      return false;
                    }
                    if (_activeFilter == 'Drafts' && !record.model.isDraft) {
                      return false;
                    }

                    if (_searchQuery.isNotEmpty) {
                      final q = _searchQuery.toLowerCase();
                      final name = record.model.studentName.toLowerCase();
                      final title = record.model.title.toLowerCase();
                      final desc = record.model.description.toLowerCase();
                      final domain = record.model.domain.toLowerCase();
                      if (!name.contains(q) &&
                          !title.contains(q) &&
                          !desc.contains(q) &&
                          !domain.contains(q)) {
                        return false;
                      }
                    }
                    return true;
                  }).toList();

                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    children: [
                      // Record Observation Button (High Contrast Primary Filled)
                      AppPrimaryButton(
                        onPressed:
                            _busy || enrolled.isEmpty ? null : () => _edit(),
                        icon: const Icon(
                          Icons.add_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                        text: 'Record Observation',
                      ),
                      const SizedBox(height: AppSpacing.s16),

                      // Search input
                      AppTextField(
                        hintText: 'Search student, title, or domain…',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: AppColorsDark.textSecondary,
                        ),
                        initialValue: _searchQuery,
                        onChanged: (val) {
                          setState(() => _searchQuery = val.trim());
                        },
                      ),
                      const SizedBox(height: AppSpacing.s12),

                      // Filter Chips: All, Published, Drafts
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterChip('All', allRecords.length),
                            const SizedBox(width: AppSpacing.s8),
                            _buildFilterChip('Published', publishedCount),
                            const SizedBox(width: AppSpacing.s8),
                            _buildFilterChip('Drafts', draftCount),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s16),

                      // List of observation cards
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: EmptyState(
                            icon: Icons.note_alt_outlined,
                            title: allRecords.isEmpty
                                ? 'No observations yet'
                                : 'No matching observations',
                            hint: allRecords.isEmpty
                                ? 'Create an observation to track developmental milestones.'
                                : 'Try adjusting your search query or filter chips.',
                            buttonText: allRecords.isEmpty && enrolled.isNotEmpty
                                ? 'Record Observation'
                                : null,
                            onButtonPressed: allRecords.isEmpty && enrolled.isNotEmpty
                                ? () => _edit()
                                : null,
                          ),
                        )
                      else
                        for (int i = 0; i < filtered.length; i++) ...[
                          _buildObservationCard(
                            record: filtered[i],
                            canEdit: enrolled.contains(
                              filtered[i].model.studentId,
                            ),
                          ),
                          if (i < filtered.length - 1)
                            const SizedBox(height: AppSpacing.s12),
                        ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int count) {
    final isSelected = _activeFilter == label;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.chip),
      onTap: () => setState(() => _activeFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColorsDark.primary
              : AppColorsDark.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: isSelected
                ? AppColorsDark.primary
                : AppColorsDark.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTypography.body(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : AppColorsDark.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.25)
                    : AppColorsDark.border,
                borderRadius: BorderRadius.circular(AppRadius.chip),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColorsDark.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildObservationCard({
    required TeacherObservation record,
    required bool canEdit,
  }) {
    final model = record.model;
    final isPublished = model.isParentVisible;
    final student = widget.students.cast<ChildModel?>().firstWhere(
          (s) => s?.id == model.studentId,
          orElse: () => null,
        );

    final avatarEmoji =
        model.studentAvatar.isNotEmpty
            ? model.studentAvatar
            : (student?.avatarEmoji.isNotEmpty == true
                ? student!.avatarEmoji
                : '🌱');

    final formattedDate = DateFormat('d MMM yyyy').format(model.date);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Student Avatar + Name + Date on the right
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColorsDark.primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColorsDark.primary.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  avatarEmoji,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.studentName,
                      style: AppTypography.section(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColorsDark.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (student != null && student.className.isNotEmpty)
                      Text(
                        student.className,
                        style: AppTypography.caption(
                          color: AppColorsDark.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Text(
                formattedDate,
                style: AppTypography.caption(
                  color: AppColorsDark.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // Title in section style (max 2 lines with ellipsis)
          Text(
            model.title,
            style: AppTypography.section(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColorsDark.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.s8),

          // Chips Row: Development Area ("Showing Confidence") as colored StatusChip + "Published" / "Draft"
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip.info(label: model.indicator.label),
              if (isPublished)
                StatusChip.success(label: 'Published')
              else
                StatusChip.warning(label: 'Draft'),
              if (model.domain.isNotEmpty && model.domain != model.indicator.label)
                StatusChip.neutral(label: model.domain),
            ],
          ),

          // Description (max 3 lines with ellipsis)
          if (model.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s8),
            Text(
              model.description,
              style: AppTypography.body(
                fontSize: 13,
                color: AppColorsDark.textSecondary,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          // Footer with "Edit as draft" / "Edit" & "Publish", plus "..." menu
          if (canEdit) ...[
            const SizedBox(height: AppSpacing.s12),
            const Divider(color: AppColorsDark.border, height: 1),
            const SizedBox(height: 4),
            Row(
              children: [
                if (!isPublished) ...[
                  // Draft: hide "Edit as draft" wording (use "Edit" and "Publish")
                  TextButton.icon(
                    onPressed: _busy ? null : () => _edit(record),
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 15,
                      color: AppColorsDark.primary,
                    ),
                    label: Text(
                      'Edit',
                      style: AppTypography.body(
                        color: AppColorsDark.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s4),
                  TextButton.icon(
                    onPressed: _busy ? null : () => _review(record),
                    icon: const Icon(
                      Icons.send_rounded,
                      size: 15,
                      color: AppColorsDark.success,
                    ),
                    label: Text(
                      'Review for parents',
                      style: AppTypography.body(
                        color: AppColorsDark.success,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ] else ...[
                  // Published: "Edit as draft"
                  TextButton.icon(
                    onPressed: _busy ? null : () => _edit(record),
                    icon: const Icon(
                      Icons.edit_note_rounded,
                      size: 16,
                      color: AppColorsDark.primary,
                    ),
                    label: Text(
                      'Edit as draft',
                      style: AppTypography.body(
                        color: AppColorsDark.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColorsDark.textSecondary,
                    size: 20,
                  ),
                  tooltip: 'Observation options',
                  color: AppColorsDark.surfaceElevated,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    side: const BorderSide(color: AppColorsDark.border, width: 1),
                  ),
                  onSelected: (val) {
                    if (val == 'review') {
                      _review(record);
                    } else if (val == 'edit') {
                      _edit(record);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.edit_outlined,
                            size: 17,
                            color: AppColorsDark.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          Text(
                            isPublished ? 'Edit as draft' : 'Edit observation',
                            style: AppTypography.body(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    if (!isPublished)
                      PopupMenuItem(
                        value: 'review',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.visibility_outlined,
                              size: 17,
                              color: AppColorsDark.success,
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            Text(
                              'Review for parents'.tr(),
                              style: AppTypography.body(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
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
        _error =
            'Could not save the draft. Check your access or reopen the observation.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColorsDark.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
        side: const BorderSide(color: AppColorsDark.border, width: 1),
      ),
      title: Text(
        widget.observation == null ? 'Record Observation' : 'Edit Observation',
        style: AppTypography.title(color: AppColorsDark.textPrimary),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Student selector
              DropdownButtonFormField<String>(
                initialValue: _student,
                dropdownColor: AppColorsDark.surfaceElevated,
                style: AppTypography.body(color: AppColorsDark.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Student *'.tr(),
                  labelStyle: const TextStyle(color: AppColorsDark.textSecondary),
                  filled: true,
                  fillColor: AppColorsDark.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                ),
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
              const SizedBox(height: AppSpacing.s12),

              // Date selector
              InkWell(
                borderRadius: BorderRadius.circular(AppRadius.input),
                onTap: _saving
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
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColorsDark.surface,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    border: Border.all(color: AppColorsDark.border, width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: AppColorsDark.primary,
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Text(
                        DateFormat('EEEE, d MMMM yyyy').format(_date.toLocal()),
                        style: AppTypography.body(
                          color: AppColorsDark.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s12),

              // Title
              TextFormField(
                controller: _title,
                enabled: !_saving,
                maxLength: 120,
                style: AppTypography.body(color: AppColorsDark.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Observation Title *'.tr(),
                  labelStyle: const TextStyle(color: AppColorsDark.textSecondary),
                  filled: true,
                  fillColor: AppColorsDark.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                  counterStyle: AppTypography.caption(
                    color: AppColorsDark.textDisabled,
                  ),
                ),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Enter a title.' : null,
              ),
              const SizedBox(height: AppSpacing.s8),

              Text(
                'Observation Categories *'.tr(),
                style: AppTypography.section(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColorsDark.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final category in observationCategories)
                    FilterChip(
                      label: Text(category),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: _categories.contains(category)
                            ? Colors.white
                            : AppColorsDark.textSecondary,
                      ),
                      selected: _categories.contains(category),
                      selectedColor: AppColorsDark.primary,
                      backgroundColor: AppColorsDark.surface,
                      checkmarkColor: Colors.white,
                      side: BorderSide(
                        color: _categories.contains(category)
                            ? AppColorsDark.primary
                            : AppColorsDark.border,
                      ),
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
              const SizedBox(height: AppSpacing.s12),

              // Learning Indicator
              DropdownButtonFormField<LearningObservationIndicator>(
                initialValue: _indicator,
                dropdownColor: AppColorsDark.surfaceElevated,
                style: AppTypography.body(color: AppColorsDark.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Learning Indicator *',
                  labelStyle: const TextStyle(color: AppColorsDark.textSecondary),
                  filled: true,
                  fillColor: AppColorsDark.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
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
              const SizedBox(height: AppSpacing.s12),

              // Notes
              TextField(
                controller: _notes,
                enabled: !_saving,
                maxLength: 4000,
                maxLines: 3,
                style: AppTypography.body(color: AppColorsDark.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Private Teacher Notes',
                  labelStyle: const TextStyle(color: AppColorsDark.textSecondary),
                  filled: true,
                  fillColor: AppColorsDark.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                  counterStyle: AppTypography.caption(
                    color: AppColorsDark.textDisabled,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s8),

              // Summary for Parents
              TextField(
                controller: _summary,
                enabled: !_saving,
                maxLength: 2000,
                maxLines: 3,
                style: AppTypography.body(color: AppColorsDark.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Summary for Parents',
                  labelStyle: const TextStyle(color: AppColorsDark.textSecondary),
                  filled: true,
                  fillColor: AppColorsDark.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: const BorderSide(color: AppColorsDark.border),
                  ),
                  counterStyle: AppTypography.caption(
                    color: AppColorsDark.textDisabled,
                  ),
                ),
              ),
              if (widget.observation?.isParentVisible == true)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Saving this edit returns it to draft until you publish it again.',
                    style: AppTypography.caption(
                      color: AppColorsDark.warning,
                    ),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: AppTypography.caption(
                      color: AppColorsDark.danger,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: AppTypography.body(
              color: AppColorsDark.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        AppPrimaryButton(
          text: _saving ? 'Saving…' : 'Save Draft',
          onPressed: _saving ? null : _save,
          width: 140,
        ),
      ],
    );
  }
}
