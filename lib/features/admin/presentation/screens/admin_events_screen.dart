import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models/admin_event_model.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_events_repository.dart';
import '../widgets/admin_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AdminEventsScreen extends StatefulWidget {
  const AdminEventsScreen({super.key, this.repository});
  final AdminEventsRepository? repository;

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  late final AdminEventsRepository repository;
  late final Listenable changes;
  late final bool ownsRepository;
  AdminEventStatus? filter;

  @override
  void initState() {
    super.initState();
    final injected = widget.repository ?? AdminScope.maybeOf(context)?.events;
    ownsRepository = injected == null;
    repository =
        injected ??
        AdminEventsRepository.forAdmin(AdminScope.repositoryOf(context));
    changes = Listenable.merge([repository, repository.session]);
  }

  @override
  void dispose() {
    if (ownsRepository) repository.dispose();
    super.dispose();
  }

  Future<void> _form([AdminEventModel? event]) async {
    if (!repository.canManage) return;
    await showAdminBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AdminEventForm(repository: repository, event: event),
    );
  }

  Future<void> _archive(AdminEventModel event) async {
    final confirmed = await showAdminDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive event?'),
        content: Text(
          'Archive "${event.title}"? Its event and RSVP history will be retained.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Archive'.tr()),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final error = await repository.archive(event.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error ?? 'Event archived.')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.palette.background,
    appBar: AppBar(title: Text('Nursery Events'.tr())),
    body: AnimatedBuilder(
      animation: changes,
      builder: (context, _) {
        if (repository.loading || repository.session.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final error = repository.error ?? repository.session.error?.message;
        if (error != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(error),
            ),
          );
        }
        final events = repository.events
            .where((event) => filter == null || event.status == filter)
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            const Text(
              'Schedule and publish events for families. All times use Asia/Colombo.',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<AdminEventStatus?>(
              isExpanded: true,
              initialValue: filter,
              decoration: const InputDecoration(labelText: 'Show events'),
              items: [
                DropdownMenuItem(value: null, child: Text('All events'.tr())),
                for (final status in AdminEventStatus.values)
                  DropdownMenuItem(value: status, child: Text(status.name)),
              ],
              onChanged: (value) => setState(() => filter = value),
            ),
            const SizedBox(height: 16),
            if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No events in this view. Create an event to get started.',
                ),
              ),
            for (final event in events)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(event.scheduleLabel),
                      Text(event.location),
                      Text('${event.category} • ${event.status.name}'),
                      Text(
                        event.audience == AdminEventAudience.nursery
                            ? 'Audience: Whole nursery'
                            : 'Audience: ${event.classroomIds.map((id) => repository.session.getClassroomById(id)?.name ?? 'Unavailable classroom').join(', ')}',
                      ),
                      if (event.rsvpEnabled && event.rsvpClosesAt != null)
                        Text(
                          'RSVP closes ${DateFormat('MMM d, h:mm a').format(AdminEventModel.colomboClock(event.rsvpClosesAt!))}',
                        ),
                      if (event.status != AdminEventStatus.archived)
                        Wrap(
                          spacing: 12,
                          children: [
                            TextButton(
                              onPressed: repository.canManage
                                  ? () => _form(event)
                                  : null,
                              child: Text('Edit event'.tr()),
                            ),
                            TextButton(
                              onPressed: repository.canManage
                                  ? () => _archive(event)
                                  : null,
                              child: Text('Archive'.tr()),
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
    floatingActionButton: AnimatedBuilder(
      animation: changes,
      builder: (_, _) => FloatingActionButton.extended(
        backgroundColor: context.palette.isDark ? AppColors.skyBlueDark : AppColors.primarySkyBlue,
        foregroundColor: context.palette.isDark ? Colors.white : AppColors.primaryText,
        onPressed: repository.canManage ? () => _form() : null,
        icon: const Icon(Icons.event_available),
        label: Text(
          'Create event',
          style: TextStyle(
            color: context.palette.isDark ? Colors.white : AppColors.primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}

class AdminEventForm extends StatefulWidget {
  const AdminEventForm({super.key, required this.repository, this.event});
  final AdminEventsRepository repository;
  final AdminEventModel? event;
  @override
  State<AdminEventForm> createState() => _AdminEventFormState();
}

class _AdminEventFormState extends State<AdminEventForm> {
  final form = GlobalKey<FormState>();
  late final TextEditingController title, description, location;
  late final String nurseryId;
  late DateTime startsAt;
  late DateTime? endsAt, closesAt;
  late String category;
  late AdminEventStatus status;
  late AdminEventAudience audience;
  late Set<String> classroomIds;
  late bool rsvpEnabled;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    final tomorrow = AdminEventModel.colomboClock(DateTime.now())
        .add(const Duration(days: 1));
    final defaultStart = AdminEventModel.instantFromColombo(
      DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9),
    );
    title = TextEditingController(text: event?.title ?? '');
    description = TextEditingController(text: event?.description ?? '');
    location = TextEditingController(text: event?.location ?? '');
    startsAt = event?.startsAt ?? defaultStart;
    endsAt = event == null
        ? startsAt.add(const Duration(hours: 1))
        : event.endsAt;
    closesAt =
        event?.rsvpClosesAt ?? startsAt.subtract(const Duration(hours: 1));
    category = event?.category ?? AdminEventModel.categories.first;
    status = event?.status ?? AdminEventStatus.draft;
    audience = event?.audience ?? AdminEventAudience.nursery;
    classroomIds = {...?event?.classroomIds};
    rsvpEnabled = event?.rsvpEnabled ?? false;
    nurseryId = widget.repository.session.nursery.id;
    widget.repository.session.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.repository.session.removeListener(_sessionChanged);
    title.dispose();
    description.dispose();
    location.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime? current) async {
    final local = AdminEventModel.colomboClock(current ?? startsAt);
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(local.year, local.month, local.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(9999, 12, 31),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: local.hour, minute: local.minute),
    );
    if (time == null) return null;
    return AdminEventModel.instantFromColombo(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  Future<void> _save() async {
    if (saving || !form.currentState!.validate()) return;
    final repository = widget.repository;
    if (!repository.canManage || repository.session.nursery.id != nurseryId) {
      setState(() => error = 'The admin session changed. Reopen this form.');
      return;
    }
    final event = AdminEventModel(
      id: widget.event?.id ?? '',
      title: title.text.trim(),
      description: description.text.trim(),
      location: location.text.trim(),
      category: category,
      startsAt: startsAt,
      endsAt: endsAt,
      status: status,
      audience: audience,
      classroomIds: List.unmodifiable(
        audience == AdminEventAudience.nursery ? <String>[] : classroomIds,
      ),
      rsvpEnabled: rsvpEnabled,
      rsvpClosesAt: rsvpEnabled ? closesAt : null,
    );
    final validation = event.validate(
      now: DateTime.now(),
      previous: widget.event,
    );
    if (validation != null) {
      setState(() => error = validation);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final failure = await repository.save(
      event,
      creating: widget.event == null,
    );
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (failure != null) {
      setState(() {
        saving = false;
        error = failure;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  Widget _time(String label, DateTime? value, ValueChanged<DateTime> change) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: Text(
          value == null
              ? 'Select date and time'
              : DateFormat('MMM d, yyyy • h:mm a')
                    .format(AdminEventModel.colomboClock(value)),
        ),
        trailing: const Icon(Icons.calendar_month),
        onTap: saving
            ? null
            : () async {
                final picked = await _pick(value);
                if (picked != null && mounted) setState(() => change(picked));
              },
      );

  @override
  Widget build(BuildContext context) {
    if (!widget.repository.canManage ||
        widget.repository.session.nursery.id != nurseryId) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('The admin session changed. Reopen this form.'),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'.tr()),
            ),
          ],
        ),
      );
    }
    final rooms = widget.repository.session.classrooms
        .where((room) => room.status == ClassroomStatus.active)
        .toList();
    final unavailable = classroomIds
        .where((id) => !rooms.any((room) => room.id == id))
        .toList();
    return FractionallySizedBox(
      heightFactor: .93,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.event == null
                          ? 'Create nursery event'
                          : 'Edit nursery event',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Text('All dates and times use Asia/Colombo.'),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              TextFormField(
                controller: title,
                maxLength: 160,
                decoration: InputDecoration(labelText: 'Event title'.tr()),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a title.'
                    : null,
              ),
              TextFormField(
                controller: location,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Venue',
                  helperText: 'Use a venue name. Avoid personal phone numbers and email addresses.',
                  helperMaxLines: 2,
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a venue.'
                    : null,
              ),
              TextFormField(
                controller: description,
                maxLength: 2000,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Event description',
                ),
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: category,
                decoration: InputDecoration(labelText: 'Category'.tr()),
                items: [
                  if (!AdminEventModel.categories.contains(category))
                    DropdownMenuItem(value: category, child: Text(category)),
                  for (final value in AdminEventModel.categories)
                    DropdownMenuItem(value: value, child: Text(value)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => category = value);
                },
              ),
              _time('Starts', startsAt, (value) => startsAt = value),
              _time('Ends', endsAt, (value) => endsAt = value),
              DropdownButtonFormField<AdminEventAudience>(
                isExpanded: true,
                initialValue: audience,
                decoration: const InputDecoration(labelText: 'Audience'),
                items: const [
                  DropdownMenuItem(
                    value: AdminEventAudience.nursery,
                    child: Text('Whole nursery'),
                  ),
                  DropdownMenuItem(
                    value: AdminEventAudience.classrooms,
                    child: Text('Selected classrooms'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => audience = value);
                },
              ),
              if (audience == AdminEventAudience.classrooms) ...[
                for (final room in rooms)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(room.name),
                    value: classroomIds.contains(room.id),
                    onChanged: (selected) => setState(() {
                      if (selected == true) {
                        classroomIds.add(room.id);
                      } else {
                        classroomIds.remove(room.id);
                      }
                    }),
                  ),
                for (final id in unavailable)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Unavailable classroom ($id)'),
                    value: true,
                    onChanged: (_) => setState(() => classroomIds.remove(id)),
                  ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Accept RSVPs'.tr()),
                value: rsvpEnabled,
                onChanged: (value) => setState(() => rsvpEnabled = value),
              ),
              if (rsvpEnabled)
                _time('RSVP deadline', closesAt, (value) => closesAt = value),
              DropdownButtonFormField<AdminEventStatus>(
                isExpanded: true,
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Publication'),
                items: const [
                  DropdownMenuItem(
                    value: AdminEventStatus.draft,
                    child: Text('Draft'),
                  ),
                  DropdownMenuItem(
                    value: AdminEventStatus.published,
                    child: Text('Published to families'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => status = value);
                },
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: saving ? null : _save,
                child: Text(saving ? 'Saving…' : 'Save event'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
