import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dark_tokens.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/design_system/design_system.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/classroom_activity_model.dart';
import '../../../../data/models/classroom_model.dart';

import '../../data/firebase_daily_activity_repository.dart';

typedef LiveDailyActivities = ({
  FirebaseDailyActivityRepository repository,
  String classroomId,
  String classroomName,
  List<ChildModel> students,
});

/// Complete Teacher Add Daily Activity Screen.
/// Allows nursery teachers to record classroom activities, attach photos,
/// configure learning objectives and materials, mark student participation,
/// save drafts or publish to parents (demo simulation), and review/edit recent activities.
class TeacherAddDailyActivityScreen extends StatefulWidget {
  final ClassroomActivityRecord? initialActivityToEdit;
  final PlannedClassroomActivity? prefilledFromPlannedActivity;
  final bool showAppBarBackButton;
  final LiveDailyActivities? liveActivities;
  final DailyActivityVersion? initialLiveActivity;
  final VoidCallback? onBack;

  const TeacherAddDailyActivityScreen({
    super.key,
    this.initialActivityToEdit,
    this.prefilledFromPlannedActivity,
    this.showAppBarBackButton = true,
    this.liveActivities,
    this.initialLiveActivity,
    this.onBack,
  });

  @override
  State<TeacherAddDailyActivityScreen> createState() =>
      _TeacherAddDailyActivityScreenState();
}

class _TeacherAddDailyActivityScreenState
    extends State<TeacherAddDailyActivityScreen>
    with SingleTickerProviderStateMixin {
  late final _demo = widget.liveActivities == null
      ? MockTeacherRepository.instance
      : null;
  final _versions = <String, DailyActivityVersion>{};
  bool _loadingRecent = false;
  bool _saving = false;
  String? _recentError;
  String? _pendingId;
  int _editingRevision = 0;
  StreamSubscription<List<DailyActivityVersion>>? _recentSubscription;

  List<ClassroomActivityRecord> get _recent =>
      _demo?.classroomActivities ??
      _versions.values.map((version) => version.record).toList();

  DateTime get _today {
    final now = DateTime.now();
    final date = _demo == null ? dailyActivityWallTime(now) : now;
    return DateTime(date.year, date.month, date.day);
  }

  // Form Controllers
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _materialsController;
  late TextEditingController _notesController;
  late TextEditingController _searchStudentController;

  // Form State
  late ClassroomModel _selectedClassroom;
  late DateTime _selectedDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late String _selectedCategory;
  late List<String> _selectedObjectives;
  late List<ActivityPhotoAttachment> _attachedPhotos;
  late Map<String, StudentParticipationEntry> _participations;
  String? _editingActivityId;

  // Filter & Search
  String _studentSearchQuery = '';
  String _studentFilter =
      'All'; // All, Participated, Partial, Did Not Join, Not Recorded

  // Active Tab: 0 = Activity Form, 1 = Recent Activities
  late TabController _tabController;

  // Validation Banner
  String? _validationErrorMessage;
  bool _isFormDirty = false;

  // The 8 Activity Categories required
  static const List<Map<String, dynamic>> _categories = [
    {
      'name': 'Learning',
      'icon': Icons.lightbulb_rounded,
      'emoji': '🧠',
      'color': AppColors.lavenderDark,
      'bg': AppColors.lavenderLight,
    },
    {
      'name': 'Creative Arts',
      'icon': Icons.palette_rounded,
      'emoji': '🎨',
      'color': AppColors.peachDark,
      'bg': AppColors.peachLight,
    },
    {
      'name': 'Outdoor Play',
      'icon': Icons.nature_people_rounded,
      'emoji': '🌳',
      'color': AppColors.mintGreenDark,
      'bg': AppColors.mintGreenLight,
    },
    {
      'name': 'Music',
      'icon': Icons.music_note_rounded,
      'emoji': '🎵',
      'color': AppColors.skyBlueDark,
      'bg': AppColors.skyBlueLight,
    },
    {
      'name': 'Storytelling',
      'icon': Icons.auto_stories_rounded,
      'emoji': '📚',
      'color': AppColors.yellowDark,
      'bg': AppColors.yellowLight,
    },
    {
      'name': 'Physical Activity',
      'icon': Icons.sports_gymnastics_rounded,
      'emoji': '🏃',
      'color': AppColors.peachDark,
      'bg': AppColors.peachLight,
    },
    {
      'name': 'Social Skills',
      'icon': Icons.handshake_rounded,
      'emoji': '🤝',
      'color': AppColors.lavenderDark,
      'bg': AppColors.lavenderLight,
    },
    {
      'name': 'Rest',
      'icon': Icons.bedtime_rounded,
      'emoji': '💤',
      'color': AppColors.skyBlueDark,
      'bg': AppColors.skyBlueLight,
    },
  ];

  // The 6 Learning Objectives required
  static const List<String> _allLearningObjectives = [
    'Communication',
    'Creativity',
    'Problem-Solving',
    'Social Interaction',
    'Fine Motor Skills',
    'Gross Motor Skills',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final live = widget.liveActivities;
    _selectedClassroom = live == null
        ? _demo!.classrooms.first
        : ClassroomModel(
            id: live.classroomId,
            name: live.classroomName,
            ageGroup: '',
            roomNumber: '',
            totalCapacity: live.students.length,
            leadTeacherId: '',
            leadTeacherName: '',
            assistantTeacherName: '',
          );
    _selectedDate = _today;

    _titleController = TextEditingController();
    _descController = TextEditingController();
    _materialsController = TextEditingController();
    _notesController = TextEditingController();
    _searchStudentController = TextEditingController();

    if (live != null) {
      _resetFormDefaults();
      final initial = widget.initialLiveActivity;
      if (initial != null) {
        _versions[initial.record.id] = initial;
        if (initial.publication == DailyActivityPublication.published) {
          _tabController.index = 1;
        } else {
          _loadActivityForEditing(initial.record);
        }
      }
      final stream = live.repository.watchClassroom(
        live.classroomId, classroomName: live.classroomName,
        studentNames: {for (final student in live.students) student.id: student.name},
      );
      if (stream == null) {
        _loadRecent();
      } else {
        _loadingRecent = true;
        _recentSubscription = stream.listen(_applyRecent, onError: _recentFailed);
      }
    } else if (widget.initialActivityToEdit != null) {
      _loadActivityForEditing(widget.initialActivityToEdit!);
    } else if (widget.prefilledFromPlannedActivity != null) {
      _loadFromPlannedActivity(widget.prefilledFromPlannedActivity!);
    } else {
      _resetFormDefaults();
    }
  }

  void _loadFromPlannedActivity(PlannedClassroomActivity plan) {
    _editingActivityId = null;
    _titleController.text = plan.title;
    _descController.text = plan.description;
    _materialsController.text = plan.materialsRequired;
    _notesController.text = plan.teacherNotes ?? '';
    _selectedDate = plan.scheduledDate;
    _selectedCategory = plan.category;
    _selectedObjectives = List.from(plan.learningObjectives);
    _attachedPhotos = [];
    _startTime =
        _parseTimeOfDay(plan.startTime) ?? const TimeOfDay(hour: 9, minute: 30);
    _endTime =
        _parseTimeOfDay(plan.endTime) ?? const TimeOfDay(hour: 10, minute: 15);
    _participations = {};
    _validationErrorMessage = null;
    _isFormDirty = true;

    final matchedClass = _demo!.classrooms.firstWhere(
      (c) => c.id == plan.classroomId,
      orElse: () => _demo.classrooms.first,
    );
    _selectedClassroom = matchedClass;
    _initializeStudentParticipations();
  }

  @override
  void dispose() {
    unawaited(_recentSubscription?.cancel());
    _tabController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _materialsController.dispose();
    _notesController.dispose();
    _searchStudentController.dispose();
    super.dispose();
  }

  void _resetFormDefaults() {
    _editingActivityId = null;
    _editingRevision = 0;
    _pendingId = null;
    _titleController.clear();
    _descController.clear();
    _materialsController.clear();
    _notesController.clear();
    _searchStudentController.clear();

    _selectedDate = _today;
    _startTime = const TimeOfDay(hour: 9, minute: 30);
    _endTime = const TimeOfDay(hour: 10, minute: 15);
    _selectedCategory = 'Learning';
    _selectedObjectives = ['Communication', 'Creativity'];
    _attachedPhotos = [];
    _participations = {};
    _validationErrorMessage = null;
    _isFormDirty = false;

    _initializeStudentParticipations();
  }

  void _loadActivityForEditing(ClassroomActivityRecord act) {
    _editingActivityId = act.id;
    _editingRevision = _versions[act.id]?.revision ?? 0;
    _pendingId = null;
    _titleController.text = act.title;
    _descController.text = act.description;
    _materialsController.text = act.materialsUsed ?? '';
    _notesController.text = act.teacherNotes ?? '';
    _selectedDate = act.date;
    _selectedCategory = act.category;
    _selectedObjectives = List.from(act.learningObjectives);
    _attachedPhotos = List.from(act.photos);
    _startTime =
        _parseTimeOfDay(act.startTime) ?? const TimeOfDay(hour: 9, minute: 30);
    _endTime =
        _parseTimeOfDay(act.endTime) ?? const TimeOfDay(hour: 10, minute: 15);
    _participations = Map.from(act.studentParticipations);
    _validationErrorMessage = null;
    _isFormDirty = false;

    // Fill missing students if any
    final students = _getClassroomStudents();
    if (_demo == null) {
      final rosterIds = students.map((student) => student.id).toSet();
      _participations.removeWhere((id, _) => !rosterIds.contains(id));
    }
    for (final s in students) {
      if (!_participations.containsKey(s.id)) {
        final isAbsent = _isStudentAbsentToday(s.id);
        _participations[s.id] = StudentParticipationEntry(
          studentId: s.id,
          studentName: s.name,
          status: StudentParticipationStatus.notRecorded,
          wasAbsentToday: isAbsent,
        );
      }
    }
  }

  TimeOfDay? _parseTimeOfDay(String timeStr) {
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

  String _formatTimeOfDay(TimeOfDay tod) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
    return DateFormat('hh:mm a').format(dt);
  }

  List<ChildModel> _getClassroomStudents() {
    final live = widget.liveActivities;
    if (live != null) return live.students;
    return _demo!.allStudents
        .where(
          (s) =>
              s.className.toLowerCase() ==
              _selectedClassroom.name.toLowerCase(),
        )
        .toList();
  }

  bool _isStudentAbsentToday(String studentId) {
    final attMap = _demo?.getAttendanceForDate(_selectedDate) ?? {};
    final record = attMap[studentId];
    return record?.status == AttendanceStatus.absent;
  }

  void _initializeStudentParticipations() {
    final students = _getClassroomStudents();
    final newMap = <String, StudentParticipationEntry>{};
    for (final s in students) {
      final isAbsent = _isStudentAbsentToday(s.id);
      newMap[s.id] = StudentParticipationEntry(
        studentId: s.id,
        studentName: s.name,
        status: isAbsent || _demo == null
            ? StudentParticipationStatus.notRecorded
            : StudentParticipationStatus.participated,
        wasAbsentToday: isAbsent,
      );
    }
    setState(() {
      _participations = newMap;
    });
  }

  // Apply Quick Template
  void _applyTemplate(ActivityTemplateDefinition tmpl) {
    setState(() {
      _titleController.text = tmpl.title;
      _descController.text = tmpl.description;
      _materialsController.text = tmpl.materialsUsed;
      _notesController.text = tmpl.teacherNotes;
      _selectedCategory = tmpl.category;
      _selectedObjectives = List.from(tmpl.learningObjectives);
      _startTime = _parseTimeOfDay(tmpl.startTime) ?? _startTime;
      _endTime = _parseTimeOfDay(tmpl.endTime) ?? _endTime;
      _isFormDirty = true;
      _validationErrorMessage = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Text(tmpl.emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Template applied: "${tmpl.templateName}". Customize details below.',
                style: TeacherTextStyles.bodyText(
                  color: Colors.white,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.skyBlueDark,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Validate form
  bool _validateActivityForm() {
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();

    if (title.isEmpty) {
      setState(
        () => _validationErrorMessage = 'Please enter an Activity Title.',
      );
      return false;
    }

    if (desc.isEmpty) {
      setState(
        () =>
            _validationErrorMessage = 'Please provide an Activity Description.',
      );
      return false;
    }

    // Check end time is after start time
    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (endMinutes <= startMinutes) {
      setState(
        () => _validationErrorMessage =
            'End time (${_formatTimeOfDay(_endTime)}) must be after start time (${_formatTimeOfDay(_startTime)}).',
      );
      return false;
    }

    setState(() => _validationErrorMessage = null);
    return true;
  }

  // Save Record (Draft or Publish)
  Future<void> _saveActivity({required bool isPublished}) async {
    if (_saving || _loadingRecent || !_validateActivityForm()) {
      return;
    }

    final live = widget.liveActivities;
    final id =
        _editingActivityId ??
        (live == null
            ? 'act_rec_${DateTime.now().millisecondsSinceEpoch}'
            : _pendingId ??= live.repository.newId());
    final record = ClassroomActivityRecord(
      id: id,
      classroomId: _selectedClassroom.id,
      classroomName: _selectedClassroom.name,
      title: _titleController.text.trim(),
      date: _selectedDate,
      startTime: _formatTimeOfDay(_startTime),
      endTime: _formatTimeOfDay(_endTime),
      category: _selectedCategory,
      description: _descController.text.trim(),
      learningObjectives: _selectedObjectives,
      materialsUsed: _materialsController.text.trim().isNotEmpty
          ? _materialsController.text.trim()
          : null,
      teacherNotes: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
      photos: _attachedPhotos,
      studentParticipations: live == null
          ? _participations
          : {
              for (final entry in _participations.entries)
                if (entry.value.status !=
                        StudentParticipationStatus.notRecorded ||
                    (entry.value.notes?.trim().isNotEmpty ?? false))
                  entry.key: entry.value,
            },
      isPublished: isPublished,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    if (live == null) {
      _demo!.saveClassroomActivity(record);
      setState(() => _isFormDirty = false);
    } else {
      final saved = await _saveLive(
        () => live.repository.save(
          record,
          startsAt: dailyActivityInstant(
            _selectedDate,
            _startTime.hour,
            _startTime.minute,
          ),
          endsAt: dailyActivityInstant(
            _selectedDate,
            _endTime.hour,
            _endTime.minute,
          ),
          revision: _editingRevision,
          publish: isPublished,
        ),
      );
      if (!saved || !mounted) return;
      _resetFormDefaults();
      _tabController.animateTo(1);
      return;
    }

    final actionLabel = isPublished
        ? 'Published to Parents (Demo Simulation)!'
        : 'Saved as Private Draft';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isPublished ? Icons.cloud_done_rounded : Icons.save_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Activity "${record.title}" $actionLabel',
                style: TeacherTextStyles.bodyText(
                  color: Colors.white,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isPublished
            ? AppColors.mintGreenDark
            : AppColors.skyBlueDark,
        behavior: SnackBarBehavior.floating,
      ),
    );

    // Switch to Recent Activities tab or pop if standalone
    _tabController.animateTo(1);
  }

  // Confirm parent publication
  void _showPublishConfirmDialog() {
    if (_saving || _loadingRecent || !_validateActivityForm()) return;

    final trackedCount = _participations.length;
    final participatedCount = _participations.values
        .where((p) => p.status == StudentParticipationStatus.participated)
        .length;

    showDialog(
      context: context,
      useRootNavigator: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.mintGreenLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: AppColors.mintGreenDark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Publish to Parents?',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _demo == null ? 'Parent Timeline' : 'Publishing Simulation:',
                style: TeacherTextStyles.formLabel(
                  color: AppColors.primaryText,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _demo == null
                    ? 'Parents of students with recorded participation will see the title, description, and their own child’s participation.'
                    : 'This activity will be published to the local mock Parent Daily Activity Feed. Parents will see this learning activity along with their child\'s individual participation status ($participatedCount of $trackedCount marked participated).',
                style: TeacherTextStyles.bodyText(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              if (_demo != null) const SizedBox(height: 12),
              if (_demo != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.skyBlueLight.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.skyBlueDark,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Demo mode: Stored in shared local repository.',
                          style: TeacherTextStyles.caption(
                            color: AppColors.skyBlueDark,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancel',
                style: TeacherTextStyles.button(color: AppColors.textMuted),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _saveActivity(isPublished: true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mintGreenDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Publish Now',
                style: TeacherTextStyles.button(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  void _leaveScreen() {
    final onBack = widget.onBack;
    if (onBack == null) {
      Navigator.of(context).pop();
    } else {
      onBack();
    }
  }

  Future<void> _loadRecent() async {
    final live = widget.liveActivities;
    if (live == null || _loadingRecent) return;
    setState(() {
      _loadingRecent = true;
      _recentError = null;
    });
    try {
      final activities = await live.repository.loadClassroom(
        live.classroomId,
        classroomName: live.classroomName,
        studentNames: {
          for (final student in live.students) student.id: student.name,
        },
      );
      _applyRecent(activities);
    } catch (error) {
      _recentFailed(error);
    }
  }

  void _applyRecent(List<DailyActivityVersion> activities) {
    if (!mounted) return;
    setState(() {
      _loadingRecent = false;
      _recentError = null;
      _versions
        ..clear()
        ..addEntries(activities.map((version) => MapEntry(version.record.id, version)));
      final initial = widget.initialLiveActivity;
      if (initial != null) _versions.putIfAbsent(initial.record.id, () => initial);
    });
  }

  void _recentFailed(Object error) {
    if (!mounted) return;
    setState(() {
      _loadingRecent = false;
      _versions.clear();
      _recentError = error is FirebaseException && error.code == 'permission-denied'
          ? 'You do not have access to these activities.' : 'Unable to load recent activities.';
    });
  }

  Future<bool> _saveLive(Future<void> Function() action) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);
    try {
      await action();
      if (!mounted) return false;
      await _loadRecent();
      return mounted;
    } catch (error) {
      if (!mounted) return false;
      final message = error is FirebaseException ? error.message : null;
      setState(
        () => _validationErrorMessage =
            message ?? 'Unable to save. Refresh Recent before retrying.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(_validationErrorMessage!),
        ),
      );
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmRetract(DailyActivityVersion version) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text('Retract Activity?'),
        content: const Text(
          'This activity will be removed from parent timelines.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Retract'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _saving) return;
    if (await _saveLive(
          () => widget.liveActivities!.repository.retract(version),
        ) &&
        mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Activity retracted.'.tr())));
    }
  }

  // Handle Back Navigation with unsaved changes warning
  Future<bool> _onWillPop() async {
    if (_saving) return false;
    if (!_isFormDirty) return true;

    final shouldLeave = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Unsaved Activity Changes',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: Text(
            'You have unsaved changes in this daily activity record. Discard these edits?',
            style: TeacherTextStyles.bodyText(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Keep Editing',
                style: TeacherTextStyles.button(color: AppColors.skyBlueDark),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Discard',
                style: TeacherTextStyles.button(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    return shouldLeave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.onBack == null && !_isFormDirty && !_saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldLeave = await _onWillPop();
        if (shouldLeave && context.mounted) {
          _leaveScreen();
        }
      },
      child: Scaffold(
        backgroundColor: AppColorsDark.background,
        body: SafeArea(
          child: Column(
            children: [
              // 1. Screen Header
              _buildScreenHeader(),

              // Tab Bar (New Activity Form / Recent Activities)
              Container(
                color: AppColorsDark.surface,
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppColorsDark.primary,
                  unselectedLabelColor: AppColorsDark.textSecondary,
                  indicatorColor: AppColorsDark.primary,
                  indicatorWeight: 3,
                  labelStyle: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w700),
                  unselectedLabelStyle: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w500),
                  tabs: [
                    Tab(
                      icon: const Icon(Icons.edit_note_rounded, size: 19),
                      text: _editingActivityId != null
                          ? 'Edit Activity'
                          : 'Activity Form',
                    ),
                    Tab(
                      icon: const Icon(Icons.history_rounded, size: 19),
                      text: _recentError != null
                          ? 'Recent'
                          : 'Recent (${_recent.length})',
                    ),
                  ],
                ),
              ),

              // Tab Views
              Expanded(
                child: AbsorbPointer(
                  absorbing: _saving,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildFormTabView(),
                      _buildRecentActivitiesTabView(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. SCREEN HEADER
  // ===========================================================================
  Widget _buildScreenHeader() {
    final formattedDate = DateFormat('EEE, d MMM').format(_selectedDate);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: AppColorsDark.surface,
        border: Border(bottom: BorderSide(color: AppColorsDark.border, width: 1.0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (widget.showAppBarBackButton)
                IconButton(
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    size: 20,
                    color: AppColorsDark.textPrimary,
                  ),
                  onPressed: () async {
                    if (await _onWillPop() && mounted) {
                      _leaveScreen();
                    }
                  },
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _editingActivityId != null
                          ? 'Edit Daily Activity'
                          : 'Add Daily Activity',
                      style: AppTypography.title(fontSize: 20),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Capture today's learning moments!",
                      style: AppTypography.caption(
                        color: AppColorsDark.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Friendly school/learning illustration
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColorsDark.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColorsDark.border,
                    width: 1.0,
                  ),
                ),
                child: const Center(
                  child: Text('🎨', style: TextStyle(fontSize: 22)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // Classroom & Date Info Pills - Non-truncating single row
          Row(
            children: [
              // Classroom Selector Pill
              Flexible(
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColorsDark.surfaceElevated,
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(color: AppColorsDark.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.school_rounded,
                        size: 14,
                        color: AppColorsDark.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _selectedClassroom.name,
                          style: AppTypography.caption(
                            color: AppColorsDark.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),

              // Date Picker Pill
              InkWell(
                onTap: _pickActivityDate,
                borderRadius: AppRadius.pillRadius,
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColorsDark.surfaceElevated,
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(color: AppColorsDark.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 14,
                        color: AppColorsDark.warning,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formattedDate,
                        style: AppTypography.caption(
                          color: AppColorsDark.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickActivityDate() async {
    final picked = await showDatePicker(
      context: context,
      useRootNavigator: false,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColorsDark.primary,
              surface: AppColorsDark.surface,
              onSurface: AppColorsDark.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _isFormDirty = true;
      });
      _initializeStudentParticipations();
    }
  }

  // ===========================================================================
  // 2. FORM TAB VIEW
  // ===========================================================================
  Widget _buildFormTabView() {
    return Column(
      children: [
        // Validation Error Banner (if any)
        if (_validationErrorMessage != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.peachLight,
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.peachDark,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _validationErrorMessage!,
                    style: TeacherTextStyles.bodyText(
                      color: AppColors.peachDark,
                      fontSize: 12,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.peachDark,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () =>
                      setState(() => _validationErrorMessage = null),
                ),
              ],
            ),
          ),

        // Scrollable Form Fields
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Quick Activity Templates Section
                _buildTemplateSection(),
                const SizedBox(height: 18),

                // 2. Activity Entry Form (Title, Category, Time)
                _buildBasicDetailsCard(),
                const SizedBox(height: 18),

                // 6. Learning Objectives & Description
                _buildLearningObjectivesCard(),
                const SizedBox(height: 18),

                // Materials & Teacher Notes (Optional)
                _buildMaterialsAndNotesCard(),
                const SizedBox(height: 18),

                // 5. Activity Photos
                if (_demo != null) ...[
                  _buildActivityPhotosCard(),
                  const SizedBox(height: 18),
                ],

                // 4. Student Participation Section
                _buildStudentParticipationSection(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),

        // Sticky Bottom Action Area
        _buildStickyBottomBar(),
      ],
    );
  }

  // ===========================================================================
  // 7. ACTIVITY TEMPLATES SECTION
  // ===========================================================================
  Widget _buildTemplateSection() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: AppColorsDark.warning,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Quick Activity Templates',
                  style: AppTypography.section(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Text(
                'Auto-fills fields',
                style: AppTypography.caption(
                  fontSize: 11,
                  color: AppColorsDark.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ActivityTemplateDefinition.allTemplates.map((tmpl) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    avatar: Text(
                      tmpl.emoji,
                      style: const TextStyle(fontSize: 15),
                    ),
                    label: Text(tmpl.templateName),
                    labelStyle: AppTypography.caption(
                      color: AppColorsDark.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: AppColorsDark.surfaceElevated,
                    side: const BorderSide(color: AppColorsDark.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.pillRadius,
                    ),
                    onPressed: () => _applyTemplate(tmpl),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BASIC DETAILS CARD (Title, Category, Time Range)
  // ===========================================================================
  Widget _buildBasicDetailsCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.edit_calendar_rounded,
                size: 18,
                color: AppColorsDark.primary,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Activity Details',
                  style: AppTypography.section(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              StatusChip.warning(
                label: 'Required *',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // Title
          Text(
            'Activity Title *'.tr(),
            style: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _titleController,
            onChanged: (_) => setState(() => _isFormDirty = true),
            style: AppTypography.body(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'e.g. Alphabet Phonics & Letter Tracing',
              hintStyle: const TextStyle(color: AppColorsDark.textSecondary, fontSize: 14),
              filled: true,
              fillColor: AppColorsDark.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.primary),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),

          // 3. Activity Categories
          Text(
            'Activity Category *'.tr(),
            style: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _categories.map((cat) {
              final isSel = _selectedCategory == cat['name'];
              final color = cat['color'] as Color;
              return InkWell(
                onTap: () {
                  setState(() {
                    _selectedCategory = cat['name'] as String;
                    _isFormDirty = true;
                  });
                },
                borderRadius: AppRadius.pillRadius,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSel
                        ? color
                        : AppColorsDark.surfaceElevated,
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(
                      color: isSel ? color : AppColorsDark.border,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        cat['emoji'] as String,
                        style: const TextStyle(fontSize: 15),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        cat['name'] as String,
                        style: AppTypography.caption(
                          color: isSel ? Colors.white : AppColorsDark.textPrimary,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.s16),

          // Start & End Time Controls
          Text(
            'Time Schedule *',
            style: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // Start Time
              Expanded(
                child: InkWell(
                  onTap: () => _pickTime(isStart: true),
                  borderRadius: AppRadius.inputRadius,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColorsDark.surfaceElevated,
                      borderRadius: AppRadius.inputRadius,
                      border: Border.all(color: AppColorsDark.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start Time'.tr(),
                          style: AppTypography.caption(
                            fontSize: 11,
                            color: AppColorsDark.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.access_time_rounded,
                              size: 16,
                              color: AppColorsDark.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatTimeOfDay(_startTime),
                              style: AppTypography.body(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '—',
                  style: TextStyle(
                    color: AppColorsDark.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // End Time
              Expanded(
                child: InkWell(
                  onTap: () => _pickTime(isStart: false),
                  borderRadius: AppRadius.inputRadius,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColorsDark.surfaceElevated,
                      borderRadius: AppRadius.inputRadius,
                      border: Border.all(color: AppColorsDark.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'End Time'.tr(),
                          style: AppTypography.caption(
                            fontSize: 11,
                            color: AppColorsDark.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 16,
                              color: AppColorsDark.warning,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatTimeOfDay(_endTime),
                              style: AppTypography.body(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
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
        ],
      ),
    );
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart ? _startTime : _endTime;
    final picked = await showTimePicker(
      context: context,
      useRootNavigator: false,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColorsDark.primary,
              surface: AppColorsDark.surface,
              onSurface: AppColorsDark.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
        _isFormDirty = true;
      });
    }
  }

  // ===========================================================================
  // LEARNING OBJECTIVES & DESCRIPTION CARD
  // ===========================================================================
  Widget _buildLearningObjectivesCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.psychology_rounded,
                size: 18,
                color: AppColorsDark.primary,
              ),
              const SizedBox(width: AppSpacing.s8),
              Text(
                'Learning Goals & Description',
                style: AppTypography.section(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // Description
          Text(
            'Activity Description *'.tr(),
            style: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _descController,
            maxLines: 3,
            onChanged: (_) => setState(() => _isFormDirty = true),
            style: AppTypography.body(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Describe learning experiences, interactive prompts, and child engagement...',
              hintStyle: const TextStyle(color: AppColorsDark.textSecondary, fontSize: 13),
              filled: true,
              fillColor: AppColorsDark.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.primary),
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),

          // 6. Learning Objectives (Multi-select)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Learning Objectives'.tr(),
                style: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Text(
                '${_selectedObjectives.length} selected',
                style: AppTypography.caption(
                  color: AppColorsDark.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _allLearningObjectives.map((obj) {
              final isSel = _selectedObjectives.contains(obj);
              return FilterChip(
                label: Text(obj),
                selected: isSel,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedObjectives.add(obj);
                    } else {
                      _selectedObjectives.remove(obj);
                    }
                    _isFormDirty = true;
                  });
                },
                selectedColor: AppColorsDark.primary.withValues(alpha: 0.2),
                backgroundColor: AppColorsDark.surfaceElevated,
                checkmarkColor: AppColorsDark.primary,
                labelStyle: AppTypography.caption(
                  color: isSel ? AppColorsDark.primary : AppColorsDark.textPrimary,
                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: isSel ? AppColorsDark.primary : AppColorsDark.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.pillRadius,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MATERIALS & TEACHER NOTES (OPTIONAL)
  // ===========================================================================
  Widget _buildMaterialsAndNotesCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.note_alt_rounded,
                size: 18,
                color: AppColorsDark.success,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Materials & Observations',
                  style: AppTypography.section(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Text(
                'Optional'.tr(),
                style: AppTypography.caption(
                  color: AppColorsDark.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // Materials Used
          Row(
            children: [
              Text(
                'Materials Used'.tr(),
                style: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 6),
              Text(
                '(Optional)'.tr(),
                style: AppTypography.caption(
                  color: AppColorsDark.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _materialsController,
            onChanged: (_) => setState(() => _isFormDirty = true),
            style: AppTypography.body(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'e.g. Washable paints, textured sponges, safety smocks',
              hintStyle: const TextStyle(color: AppColorsDark.textSecondary, fontSize: 13),
              filled: true,
              fillColor: AppColorsDark.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.primary),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),

          // Teacher Notes
          Row(
            children: [
              Text(
                'Teacher Notes / Highlights',
                style: AppTypography.section(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 6),
              Text(
                '(Optional)'.tr(),
                style: AppTypography.caption(
                  color: AppColorsDark.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _notesController,
            maxLines: 2,
            onChanged: (_) => setState(() => _isFormDirty = true),
            style: AppTypography.body(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'e.g. Children showed exceptional teamwork sharing art trays.',
              hintStyle: const TextStyle(color: AppColorsDark.textSecondary, fontSize: 13),
              filled: true,
              fillColor: AppColorsDark.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
                borderSide: const BorderSide(color: AppColorsDark.primary),
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. ACTIVITY PHOTOS
  // ===========================================================================
  Widget _buildActivityPhotosCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.photo_library_rounded,
                size: 18,
                color: AppColorsDark.warning,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Activity Photos',
                  style: AppTypography.section(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Text(
                '${_attachedPhotos.length}/4 Photos (Optional)',
                style: AppTypography.caption(
                  color: AppColorsDark.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // Attached Photos List or Empty State
          if (_attachedPhotos.isNotEmpty) ...[
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount:
                    _attachedPhotos.length +
                    (_attachedPhotos.length < 4 ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s12),
                itemBuilder: (ctx, i) {
                  if (i == _attachedPhotos.length) {
                    // Add more button
                    return InkWell(
                      onTap: _showPhotoSelectionModal,
                      borderRadius: AppRadius.cardRadius,
                      child: Container(
                        width: 90,
                        decoration: BoxDecoration(
                          color: AppColorsDark.surfaceElevated,
                          borderRadius: AppRadius.cardRadius,
                          border: Border.all(
                            color: AppColorsDark.border,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.add_photo_alternate_rounded,
                            color: AppColorsDark.primary,
                            size: 28,
                          ),
                        ),
                      ),
                    );
                  }

                  final photo = _attachedPhotos[i];
                  return Stack(
                    children: [
                      Container(
                        width: 120,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColorsDark.surfaceElevated,
                          borderRadius: AppRadius.cardRadius,
                          border: Border.all(
                            color: photo.accentColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              photo.emoji,
                              style: const TextStyle(fontSize: 32),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              photo.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _attachedPhotos.removeAt(i);
                              _isFormDirty = true;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: AppColorsDark.surface,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: AppColorsDark.danger,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ] else ...[
            // Empty State
            InkWell(
              onTap: _showPhotoSelectionModal,
              borderRadius: AppRadius.cardRadius,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColorsDark.surfaceElevated,
                  borderRadius: AppRadius.cardRadius,
                  border: Border.all(
                    color: AppColorsDark.border,
                    style: BorderStyle.solid,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: AppColorsDark.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add_a_photo_rounded,
                        color: AppColorsDark.primary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Attach Classroom Activity Photos',
                      style: AppTypography.section(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select authorized preset activity moments to share with parents',
                      textAlign: TextAlign.center,
                      style: AppTypography.caption(
                        fontSize: 11,
                        color: AppColorsDark.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _showPhotoSelectionModal,
                      icon: const Icon(Icons.image_search_rounded, size: 16),
                      label: Text(
                        'Browse Preset Photos',
                        style: AppTypography.caption(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColorsDark.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.pillRadius,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showPhotoSelectionModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          decoration: const BoxDecoration(
            color: AppColorsDark.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColorsDark.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.photo_library_rounded,
                    color: AppColorsDark.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Select Activity Photo',
                    style: AppTypography.title(fontSize: 17),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Choose from authorized classroom moments to attach to this activity record:',
                style: AppTypography.caption(
                  fontSize: 12,
                  color: AppColorsDark.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.15,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: PresetActivityPhotos.availablePhotos.length,
                  itemBuilder: (modalCtx, i) {
                    final photo = PresetActivityPhotos.availablePhotos[i];
                    final isAlreadyAdded = _attachedPhotos.any(
                      (p) => p.id == photo.id,
                    );

                    return InkWell(
                      onTap: () {
                        if (isAlreadyAdded) {
                          setState(
                            () => _attachedPhotos.removeWhere(
                              (p) => p.id == photo.id,
                            ),
                          );
                        } else {
                          if (_attachedPhotos.length >= 4) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Maximum 4 photos per activity.'),
                              ),
                            );
                            return;
                          }
                          setState(() {
                            _attachedPhotos.add(photo);
                            _isFormDirty = true;
                          });
                        }
                        Navigator.pop(ctx);
                      },
                      borderRadius: AppRadius.cardRadius,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isAlreadyAdded
                              ? AppColorsDark.primary.withValues(alpha: 0.15)
                              : AppColorsDark.surfaceElevated,
                          borderRadius: AppRadius.cardRadius,
                          border: Border.all(
                            color: isAlreadyAdded
                                ? AppColorsDark.primary
                                : AppColorsDark.border,
                            width: isAlreadyAdded ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              photo.emoji,
                              style: const TextStyle(fontSize: 32),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              photo.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.section(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              photo.category,
                              style: AppTypography.caption(
                                fontSize: 10,
                                color: photo.accentColor,
                                fontWeight: FontWeight.w700,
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
          ),
        );
      },
    );
  }

  // ===========================================================================
  // 4. STUDENT PARTICIPATION SECTION
  // ===========================================================================
  Widget _buildStudentParticipationSection() {
    final students = _getClassroomStudents();
    final filteredStudents = students.where((s) {
      final matchesSearch =
          s.name.toLowerCase().contains(_studentSearchQuery.toLowerCase()) ||
          s.id.toLowerCase().contains(_studentSearchQuery.toLowerCase());
      if (!matchesSearch) return false;

      final part = _participations[s.id];
      if (_studentFilter == 'All') return true;
      if (_studentFilter == 'Participated') {
        return part?.status == StudentParticipationStatus.participated;
      }
      if (_studentFilter == 'Partial') {
        return part?.status == StudentParticipationStatus.partiallyParticipated;
      }
      if (_studentFilter == 'Did Not Join') {
        return part?.status == StudentParticipationStatus.didNotParticipate;
      }
      if (_studentFilter == 'Not Marked') {
        return part?.status == StudentParticipationStatus.notRecorded;
      }
      return true;
    }).toList();

    // Summary counts
    final participatedCount = _participations.values
        .where((p) => p.status == StudentParticipationStatus.participated)
        .length;
    final partialCount = _participations.values
        .where(
          (p) => p.status == StudentParticipationStatus.partiallyParticipated,
        )
        .length;
    final didNotJoinCount = _participations.values
        .where((p) => p.status == StudentParticipationStatus.didNotParticipate)
        .length;
    final notMarkedCount = _participations.values
        .where((p) => p.status == StudentParticipationStatus.notRecorded)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.groups_rounded,
              size: 20,
              color: AppColorsDark.primary,
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(
                'Student Participation (${students.length} Total)',
                style: AppTypography.section(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Mark individual participation or bulk select. Absence notes are preserved.',
          style: AppTypography.caption(color: AppColorsDark.textSecondary),
        ),
        const SizedBox(height: AppSpacing.s12),

        // Stat Pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildParticipationStatChip(
                'Participated',
                participatedCount,
                AppColorsDark.success,
                AppColorsDark.success.withValues(alpha: 0.15),
              ),
              const SizedBox(width: AppSpacing.s8),
              _buildParticipationStatChip(
                'Partial',
                partialCount,
                AppColorsDark.warning,
                AppColorsDark.warning.withValues(alpha: 0.15),
              ),
              const SizedBox(width: AppSpacing.s8),
              _buildParticipationStatChip(
                'Did Not Join',
                didNotJoinCount,
                AppColorsDark.danger,
                AppColorsDark.danger.withValues(alpha: 0.15),
              ),
              const SizedBox(width: AppSpacing.s8),
              _buildParticipationStatChip(
                'Not Marked',
                notMarkedCount,
                AppColorsDark.textSecondary,
                AppColorsDark.surfaceElevated,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),

        // Search Bar & Top Shortcut: "All Participated"
        Row(
          children: [
            Expanded(
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: AppColorsDark.surface,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(color: AppColorsDark.border),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: AppColorsDark.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: TextField(
                        controller: _searchStudentController,
                        onChanged: (val) => setState(() => _studentSearchQuery = val),
                        style: AppTypography.body(fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: 'Search student name or ID...',
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: AppColorsDark.textSecondary,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Tooltip(
              message: 'Mark all participated',
              child: SizedBox(
                height: 42,
                child: OutlinedButton.icon(
                  onPressed: _markAllParticipated,
                  icon: const Icon(Icons.done_all_rounded, size: 16, color: AppColorsDark.success),
                  label: Text(
                    'All Participated',
                    style: AppTypography.caption(
                      color: AppColorsDark.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColorsDark.success),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.pillRadius,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),

        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              'All',
              'Participated',
              'Partial',
              'Did Not Join',
              'Not Marked',
            ].map((f) {
              final isSel = _studentFilter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(f),
                  selected: isSel,
                  onSelected: (_) => setState(() => _studentFilter = f),
                  selectedColor: AppColorsDark.primary,
                  backgroundColor: AppColorsDark.surfaceElevated,
                  labelStyle: AppTypography.caption(
                    color: isSel ? Colors.white : AppColorsDark.textPrimary,
                    fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: isSel ? AppColorsDark.primary : AppColorsDark.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),

        // Student List (No inner bordered container - scrolls smoothly at full width)
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredStudents.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
          itemBuilder: (ctx, i) {
            final student = filteredStudents[i];
            final part =
                _participations[student.id] ??
                StudentParticipationEntry(
                  studentId: student.id,
                  studentName: student.name,
                  status: StudentParticipationStatus.notRecorded,
                );
            final isAbsent = _isStudentAbsentToday(student.id);

            return _buildStudentParticipationTile(student, part, isAbsent);
          },
        ),
      ],
    );
  }

  Widget _buildParticipationStatChip(
    String label,
    int count,
    Color color,
    Color bg,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: AppTypography.caption(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.caption(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentParticipationTile(
    ChildModel student,
    StudentParticipationEntry entry,
    bool isAbsentToday,
  ) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar circle with emoji or initials
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColorsDark.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    student.avatarEmoji.isNotEmpty
                        ? student.avatarEmoji
                        : (student.name.isNotEmpty ? student.name[0].toUpperCase() : 'S'),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),

              // Name & Absence Info - HIDE RAW DATABASE IDs! Only "Age 4"
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            student.name,
                            style: AppTypography.section(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isAbsentToday) ...[
                          const SizedBox(width: AppSpacing.s8),
                          const StatusChip(
                            label: 'Absent Today',
                            color: AppColorsDark.danger,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Age ${student.age}',
                      style: AppTypography.caption(
                        color: AppColorsDark.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Individual Note Edit Button with Tooltip
              IconButton(
                icon: Icon(
                  entry.notes?.isNotEmpty == true
                      ? Icons.comment_rounded
                      : Icons.add_comment_outlined,
                  size: 20,
                  color: entry.notes?.isNotEmpty == true
                      ? AppColorsDark.primary
                      : AppColorsDark.textSecondary,
                ),
                tooltip: 'Student observation note',
                onPressed: () => _editStudentNote(student, entry),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // 4 Status Segmented Buttons (equal width, height 40, no line-wrapping)
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: AppColorsDark.surfaceElevated,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: AppColorsDark.border, width: 1.0),
            ),
            padding: const EdgeInsets.all(2),
            child: Row(
              children: [
                _buildStatusButton(
                  student.id,
                  'Joined',
                  StudentParticipationStatus.participated,
                  entry.status,
                  AppColorsDark.success,
                  Icons.check_rounded,
                ),
                _buildStatusButton(
                  student.id,
                  'Partial',
                  StudentParticipationStatus.partiallyParticipated,
                  entry.status,
                  AppColorsDark.warning,
                  Icons.access_time_rounded,
                ),
                _buildStatusButton(
                  student.id,
                  'No Join',
                  StudentParticipationStatus.didNotParticipate,
                  entry.status,
                  AppColorsDark.danger,
                  Icons.close_rounded,
                ),
                _buildStatusButton(
                  student.id,
                  'Skip',
                  StudentParticipationStatus.notRecorded,
                  entry.status,
                  AppColorsDark.textDisabled,
                  Icons.remove_rounded,
                ),
              ],
            ),
          ),

          // Note preview if present
          if (entry.notes?.isNotEmpty == true) ...[
            const SizedBox(height: AppSpacing.s8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColorsDark.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColorsDark.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.sticky_note_2_rounded,
                    size: 14,
                    color: AppColorsDark.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      entry.notes!,
                      style: AppTypography.caption(
                        color: AppColorsDark.textPrimary,
                        fontSize: 11,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusButton(
    String studentId,
    String label,
    StudentParticipationStatus status,
    StudentParticipationStatus current,
    Color activeColor,
    IconData icon,
  ) {
    final isSelected = status == current;
    final fgColor = isSelected
        ? (activeColor == AppColorsDark.textDisabled ? Colors.white : const Color(0xFF0B1220))
        : AppColorsDark.textSecondary;

    return Expanded(
      child: InkWell(
        key: Key('btn_status_${status.name}_$studentId'),
        onTap: () {
          setState(() {
            final old = _participations[studentId]!;
            _participations[studentId] = old.copyWith(status: status);
            _isFormDirty = true;
          });
        },
        borderRadius: AppRadius.pillRadius,
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: AppRadius.pillRadius,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: fgColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.caption(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: fgColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _markAllParticipated() {
    setState(() {
      final updated = <String, StudentParticipationEntry>{};
      _participations.forEach((k, v) {
        updated[k] = v.copyWith(
          status: StudentParticipationStatus.participated,
        );
      });
      _participations = updated;
      _isFormDirty = true;
    });

    if (_demo == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Marked all students as Participated.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _editStudentNote(ChildModel student, StudentParticipationEntry entry) {
    final noteController = TextEditingController(text: entry.notes ?? '');

    showDialog(
      context: context,
      useRootNavigator: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Observation: ${student.name}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: noteController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'e.g. Enthusiastic participation, supported peer during color mixing.',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel'.tr()),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _participations[student.id] = entry.copyWith(
                    notes: noteController.text.trim().isNotEmpty
                        ? noteController.text.trim()
                        : null,
                  );
                  _isFormDirty = true;
                });
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.skyBlueDark,
              ),
              child: const Text(
                'Save Note',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // ===========================================================================
  // 9. STICKY BOTTOM SAVE ACTION BAR
  // ===========================================================================
  Widget _buildStickyBottomBar() {
    final publishLabel = _editingActivityId != null
        ? 'Update & Publish'
        : (_demo == null ? 'Publish' : 'Publish (Demo)');

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: AppColorsDark.surface,
          border: Border(top: BorderSide(color: AppColorsDark.border, width: 1.0)),
        ),
        child: Row(
          children: [
            // Save Draft Button
            Expanded(
              child: SizedBox(
                height: 48,
                child: AppSecondaryButton(
                  onPressed: _saving || _loadingRecent
                      ? null
                      : () => _saveActivity(isPublished: false),
                  icon: const Icon(Icons.bookmark_border_rounded, size: 18),
                  text: 'Save Draft',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s12),

            // Publish Button (Green Primary)
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving || _loadingRecent
                      ? null
                      : _showPublishConfirmDialog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColorsDark.success,
                    disabledBackgroundColor:
                        AppColorsDark.success.withValues(alpha: 0.3),
                    foregroundColor: const Color(0xFF0B1220),
                    disabledForegroundColor: AppColorsDark.textDisabled,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.buttonRadius,
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.send_rounded,
                        size: 18,
                        color: Color(0xFF0B1220),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Text(
                        _saving ? 'Saving…' : publishLabel,
                        style: AppTypography.body(
                          color: const Color(0xFF0B1220),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 10. RECENT ACTIVITIES TAB VIEW
  // ===========================================================================
  Widget _buildRecentActivitiesTabView() {
    final activities = _recent;
    if (_loadingRecent) {
      return const Center(
        child: CircularProgressIndicator(color: AppColorsDark.primary),
      );
    }
    if (_recentError != null) {
      return Center(
        child: ErrorState(
          icon: Icons.cloud_off_rounded,
          message: "Couldn't load recent activities",
          retryText: 'Retry',
          onRetry: _loadRecent,
        ),
      );
    }

    if (activities.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: Icons.history_toggle_off_rounded,
          title: 'No Recorded Activities Yet',
          hint: 'Switch back to the form tab to log your first daily activity.',
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.s16),
      itemCount: activities.length + (_demo == null ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
      itemBuilder: (ctx, i) {
        if (_demo == null && i == 0) {
          return Align(
            alignment: Alignment.centerRight,
            child: AppTextButton(
              onPressed: _saving ? null : _loadRecent,
              text: 'Refresh',
            ),
          );
        }
        final act = activities[i - (_demo == null ? 1 : 0)];
        return _buildRecentActivityCard(act);
      },
    );
  }

  Widget _buildRecentActivityCard(ClassroomActivityRecord act) {
    final formattedDate = DateFormat('MMM d, y').format(act.date);
    final version = _versions[act.id];
    final statusLabel = switch (version?.publication) {
      DailyActivityPublication.retracted => 'Retracted',
      _ => act.isPublished ? 'Published' : 'Draft',
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Category Badge + Visibility status
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColorsDark.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  act.category,
                  style: AppTypography.caption(
                    color: AppColorsDark.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  '• $formattedDate • ${act.startTime}–${act.endTime}',
                  style: AppTypography.caption(
                    fontSize: 11,
                    color: AppColorsDark.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),

              // Visibility Status Badge
              if (act.isPublished)
                StatusChip.success(label: statusLabel)
              else if (statusLabel == 'Retracted')
                const StatusChip(label: 'Retracted', color: AppColorsDark.danger)
              else
                StatusChip.warning(label: statusLabel),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),

          // Title & Description
          Text(
            act.title,
            style: AppTypography.section(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            act.description,
            style: AppTypography.body(
              fontSize: 13,
              color: AppColorsDark.textSecondary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.s12),

          // Participation Summary & Action Buttons
          Row(
            children: [
              const Icon(
                Icons.people_outline_rounded,
                size: 16,
                color: AppColorsDark.primary,
              ),
              const SizedBox(width: 6),
              Text(
                '${act.participatedCount} Participated  •  ${act.didNotParticipateCount} Absent/No Join',
                style: AppTypography.caption(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColorsDark.textSecondary,
                ),
              ),
              const Spacer(),

              // View Details
              IconButton(
                icon: const Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: AppColorsDark.primary,
                ),
                tooltip: 'View Activity Details',
                onPressed: () => _showActivityDetailSheet(act),
              ),

              // Published records can be edited after retraction.
              if (version != null && act.isPublished)
                IconButton(
                  icon: const Icon(
                    Icons.visibility_off_outlined,
                    color: AppColorsDark.danger,
                  ),
                  tooltip: 'Retract Activity',
                  onPressed: _saving ? null : () => _confirmRetract(version),
                )
              else
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColorsDark.warning,
                  ),
                  tooltip: 'Edit Activity'.tr(),
                  onPressed: _saving
                      ? null
                      : () {
                          _loadActivityForEditing(act);
                          _tabController.animateTo(0);
                        },
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // ACTIVITY DETAIL BOTTOM SHEET
  // ===========================================================================
  void _showActivityDetailSheet(ClassroomActivityRecord act) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: AppColorsDark.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Title & Category
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        act.title,
                        style: TeacherTextStyles.sectionHeading(fontSize: 18),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: act.isPublished
                            ? AppColors.mintGreenLight
                            : AppColors.peachLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        act.isPublished
                            ? 'Published to Parents'
                            : 'Private Draft',
                        style: TeacherTextStyles.caption(
                          color: act.isPublished
                              ? AppColors.mintGreenDark
                              : AppColors.peachDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${act.category} • ${act.classroomName} • ${DateFormat('EEEE, MMM d, y').format(act.date)}',
                  style: TeacherTextStyles.caption(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  'Time: ${act.startTime} – ${act.endTime} (${act.durationDisplay})',
                  style: TeacherTextStyles.caption(
                    fontSize: 12,
                    color: AppColors.skyBlueDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.cardBorder),
                const SizedBox(height: 14),

                // Description
                Text(
                  'Description'.tr(),
                  style: TeacherTextStyles.formLabel(fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  act.description,
                  style: TeacherTextStyles.bodyText(fontSize: 13),
                ),
                const SizedBox(height: 14),

                // Objectives
                if (act.learningObjectives.isNotEmpty) ...[
                  Text(
                    'Learning Objectives'.tr(),
                    style: TeacherTextStyles.formLabel(fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: act.learningObjectives.map((obj) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lavenderLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          obj,
                          style: TeacherTextStyles.caption(
                            color: AppColors.lavenderDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                ],

                // Materials
                if (act.materialsUsed?.isNotEmpty == true) ...[
                  Text(
                    'Materials Used'.tr(),
                    style: TeacherTextStyles.formLabel(fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    act.materialsUsed!,
                    style: TeacherTextStyles.bodyText(fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                ],

                // Teacher Notes
                if (act.teacherNotes?.isNotEmpty == true) ...[
                  Text(
                    'Teacher Notes'.tr(),
                    style: TeacherTextStyles.formLabel(fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    act.teacherNotes!,
                    style: TeacherTextStyles.bodyText(fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                ],

                // Attached Photos
                if (act.photos.isNotEmpty) ...[
                  Text(
                    'Attached Photos (${act.photos.length})',
                    style: TeacherTextStyles.formLabel(fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 90,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: act.photos.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (photoCtx, pIdx) {
                        final p = act.photos[pIdx];
                        return Container(
                          width: 110,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundCream,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                p.emoji,
                                style: const TextStyle(fontSize: 26),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                p.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TeacherTextStyles.caption(fontSize: 10),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Student Participation Breakdown
                Text(
                  'Student Participation (${act.studentParticipations.length})',
                  style: TeacherTextStyles.formLabel(fontSize: 13),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundCream,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: act.studentParticipations.values.map((part) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              part.status.icon,
                              size: 16,
                              color: part.status.color,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                part.studentName,
                                style: TeacherTextStyles.bodyText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: part.status.backgroundColor,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                part.status.label,
                                style: TeacherTextStyles.caption(
                                  color: part.status.color,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Close Button
                SizedBox(
                  width: double.infinity,
                  child: AppPrimaryButton(
                    onPressed: () => Navigator.pop(ctx),
                    text: 'Close Details',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
