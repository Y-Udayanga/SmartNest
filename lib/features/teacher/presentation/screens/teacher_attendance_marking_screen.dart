import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/design_system/design_system.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';
import '../../data/firebase_teacher_attendance_repository.dart';

typedef LiveTeacherRegister = ({
  FirebaseTeacherAttendanceRepository repository,
  String classroomId,
  String classroomName,
  List<ChildModel> students,
});

/// Complete Student Attendance Marking Screen (Redesigned with SmartNest Design System).
/// Enables nursery teachers to mark and edit attendance records for all students
/// in their assigned classroom, review dynamically calculated attendance metrics,
/// manage date navigation and history, enter late arrival and absence remarks,
/// and save records locally to the shared repository.
class TeacherAttendanceMarkingScreen extends StatefulWidget {
  final DateTime? initialDate;
  final bool showAppBarBackButton;
  final VoidCallback? onBack;
  final LiveTeacherRegister? liveRegister;

  const TeacherAttendanceMarkingScreen({
    super.key,
    this.initialDate,
    this.showAppBarBackButton = false,
    this.onBack,
    this.liveRegister,
  });

  @override
  State<TeacherAttendanceMarkingScreen> createState() =>
      _TeacherAttendanceMarkingScreenState();
}

class _TeacherAttendanceMarkingScreenState
    extends State<TeacherAttendanceMarkingScreen> {
  final MockTeacherRepository repo = MockTeacherRepository.instance;
  final TextEditingController _searchController = TextEditingController();

  late DateTime _selectedDate;
  String _searchQuery = '';
  String _activeFilter = 'All'; // All, Present, Late, Absent, Unmarked

  // Local working copy for the selected date
  final Map<String, AttendanceRecord> _workingAttendance = {};
  // Reference copy of last saved state from repository
  final Map<String, AttendanceRecord> _savedAttendance = {};
  // Set of child IDs with unsaved local modifications
  final Set<String> _unsavedStudentIds = {};

  List<ChildModel> get _students =>
      widget.liveRegister?.students ?? repo.currentStudents;
  String get _classroomId =>
      widget.liveRegister?.classroomId ?? repo.selectedClassId;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate =
        widget.initialDate ?? DateTime(now.year, now.month, now.day);
    _loadAttendanceForSelectedDate();
    repo.addListener(_onRepoUpdated);
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoUpdated);
    _searchController.dispose();
    super.dispose();
  }

  void _onRepoUpdated() {
    if (mounted && _unsavedStudentIds.isEmpty && widget.liveRegister == null) {
      _loadAttendanceForSelectedDate();
    }
  }

  void _loadAttendanceForSelectedDate() {
    final live = widget.liveRegister;
    if (live != null) {
      live.repository.load(live.classroomId, _selectedDate).then((records) {
        if (!mounted) return;
        setState(() {
          _workingAttendance.clear();
          _savedAttendance.clear();
          _unsavedStudentIds.clear();

          for (final s in _students) {
            final existing = records[s.id];
            final record = existing ??
                AttendanceRecord(
                  id: 'att_${_formatDateKey(_selectedDate)}_${s.id}',
                  childId: s.id,
                  classroomId: _classroomId,
                  date: _selectedDate,
                  status: AttendanceStatus.unmarked,
                );
            _workingAttendance[s.id] = record;
            _savedAttendance[s.id] = record;
          }
        });
      });
      return;
    }

    final hasSaved = repo.hasSavedAttendanceForDate(_selectedDate);
    final records = hasSaved
        ? repo.getAttendanceForDate(_selectedDate)
        : <String, AttendanceRecord>{};

    setState(() {
      _workingAttendance.clear();
      _savedAttendance.clear();
      _unsavedStudentIds.clear();

      for (final s in _students) {
        final existing = records[s.id];
        // Do NOT pre-mark students as Present automatically; unmarked is default state
        final record = existing ??
            AttendanceRecord(
              id: 'att_${_formatDateKey(_selectedDate)}_${s.id}',
              childId: s.id,
              classroomId: _classroomId,
              date: _selectedDate,
              status: AttendanceStatus.unmarked,
            );
        _workingAttendance[s.id] = record;
        _savedAttendance[s.id] = record;
      }
    });
  }

  String _formatDateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  bool get _isFutureDate {
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    return _selectedDate.isAfter(todayMidnight);
  }

  // Dynamic summary counts
  int get _totalCount => repo.currentStudents.length;

  int get _presentCount => _workingAttendance.values
      .where((a) => a.status == AttendanceStatus.present)
      .length;

  int get _absentCount => _workingAttendance.values
      .where((a) => a.status == AttendanceStatus.absent)
      .length;

  int get _lateCount => _workingAttendance.values
      .where((a) => a.status == AttendanceStatus.lateArrival)
      .length;

  int get _unmarkedCount => _workingAttendance.values
      .where((a) => a.status == AttendanceStatus.unmarked)
      .length;

  double get _attendancePercentage {
    if (_totalCount == 0) return 0;
    return ((_presentCount + _lateCount) / _totalCount) * 100;
  }

  List<ChildModel> _getFilteredStudents() {
    final students = repo.currentStudents;
    final query = _searchQuery.trim().toLowerCase();

    return students.where((s) {
      if (query.isNotEmpty) {
        final matchesName = s.name.toLowerCase().contains(query);
        final matchesId = s.id.toLowerCase().contains(query) ||
            s.studentDisplayId.toLowerCase().contains(query);
        if (!matchesName && !matchesId) return false;
      }

      final att = _workingAttendance[s.id];
      final status = att?.status ?? AttendanceStatus.unmarked;

      switch (_activeFilter) {
        case 'Present':
          return status == AttendanceStatus.present;
        case 'Late':
          return status == AttendanceStatus.lateArrival;
        case 'Absent':
          return status == AttendanceStatus.absent;
        case 'Unmarked':
          return status == AttendanceStatus.unmarked;
        case 'All':
        default:
          return true;
      }
    }).toList();
  }

  // Status updates
  void _updateStudentStatus(String childId, AttendanceStatus newStatus) {
    if (_isFutureDate) {
      _showFutureDateWarning();
      return;
    }

    final current = _workingAttendance[childId];
    if (current == null) return;

    String? checkInTime = current.checkInTime;
    double? temp = current.morningTemperatureCelsius;

    if (newStatus == AttendanceStatus.present) {
      checkInTime ??= '8:25 AM';
      temp ??= 36.5;
    } else if (newStatus == AttendanceStatus.lateArrival) {
      checkInTime ??= '9:15 AM';
      temp ??= 36.6;
    } else if (newStatus == AttendanceStatus.absent) {
      checkInTime = null;
      temp = null;
    }

    final updated = current.copyWith(
      status: newStatus,
      checkInTime: checkInTime,
      morningTemperatureCelsius: temp,
      checkedInBy: repo.teacher.title,
    );

    setState(() {
      _workingAttendance[childId] = updated;
      _unsavedStudentIds.add(childId);
    });
  }

  // Quick Action: Mark All Present
  Future<void> _handleMarkAllPresent() async {
    if (_isFutureDate) {
      _showFutureDateWarning();
      return;
    }

    final nonPresentCount = _workingAttendance.values
        .where((r) => r.status != AttendanceStatus.present)
        .length;

    if (nonPresentCount > 0) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColorsDark.surface,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
          title: Text(
            'Mark All as Present?',
            style: AppTypography.section(fontSize: 18),
          ),
          content: Text(
            'This action will update $nonPresentCount student(s) to Present with standard morning check-in time (8:25 AM).',
            style: AppTypography.body(color: AppColorsDark.textSecondary),
          ),
          actions: [
            AppTextButton(
              text: 'Cancel',
              onPressed: () => Navigator.pop(ctx, false),
            ),
            AppPrimaryButton(
              text: 'Confirm All Present',
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      );

      if (confirm != true) return;
    }

    setState(() {
      for (final s in repo.currentStudents) {
        final existing = _workingAttendance[s.id]!;
        if (existing.status != AttendanceStatus.present) {
          _workingAttendance[s.id] = existing.copyWith(
            status: AttendanceStatus.present,
            checkInTime: existing.checkInTime ?? '8:25 AM',
            morningTemperatureCelsius:
                existing.morningTemperatureCelsius ?? 36.5,
            checkedInBy: repo.teacher.title,
          );
          _unsavedStudentIds.add(s.id);
        }
      }
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Marked all students as Present. Tap Save to store changes.',
          style: AppTypography.caption(
            color: AppColorsDark.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: AppColorsDark.primaryContainer,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.inputRadius),
      ),
    );
  }

  // Quick Action: Reset Unsaved Changes
  void _handleResetUnsaved() {
    if (_unsavedStudentIds.isEmpty) return;

    setState(() {
      for (final id in _unsavedStudentIds) {
        if (_savedAttendance.containsKey(id)) {
          _workingAttendance[id] = _savedAttendance[id]!;
        }
      }
      _unsavedStudentIds.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Unsaved modifications have been reverted.',
          style: AppTypography.caption(color: AppColorsDark.textPrimary),
        ),
        backgroundColor: AppColorsDark.surfaceElevated,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.inputRadius),
      ),
    );
  }

  // Quick Action: Save Attendance
  Future<void> _handleSaveAttendance() async {
    if (_isFutureDate) {
      _showFutureDateWarning();
      return;
    }

    // Validation: Check for unmarked students
    if (_unmarkedCount > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColorsDark.surface,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
          title: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColorsDark.warning,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Incomplete Register',
                  style: AppTypography.section(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Text(
            '$_unmarkedCount student(s) are currently marked as "Unmarked". Do you want to proceed and save them as Unmarked, or return to complete the register?',
            style: AppTypography.body(color: AppColorsDark.textSecondary),
          ),
          actions: [
            AppTextButton(
              text: 'Complete Register',
              onPressed: () => Navigator.pop(ctx, false),
            ),
            AppPrimaryButton(
              text: 'Save as Unmarked',
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      );

      if (proceed != true) return;
    }

    // Commit working copy into the repository
    repo.saveAttendanceForDate(_selectedDate, _workingAttendance);

    setState(() {
      _savedAttendance.clear();
      _savedAttendance.addAll(_workingAttendance);
      _unsavedStudentIds.clear();
    });

    final dateFormatted = DateFormat('MMMM d, y').format(_selectedDate);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✓ Saved attendance for ${repo.currentClassroom.name} ($dateFormatted)! '
          '$_presentCount Present, $_lateCount Late, $_absentCount Absent.',
          style: AppTypography.caption(
            color: AppColorsDark.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: AppColorsDark.success.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.inputRadius),
      ),
    );
  }

  void _showFutureDateWarning() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Future attendance cannot be marked in advance.',
          style: AppTypography.caption(color: AppColorsDark.textPrimary),
        ),
        backgroundColor: AppColorsDark.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.inputRadius),
      ),
    );
  }

  // Date Navigation
  Future<void> _changeDate(DateTime newDate) async {
    if (_unsavedStudentIds.isNotEmpty) {
      final discard = await _showDiscardChangesDialog();
      if (discard != true) return;
    }

    setState(() {
      _selectedDate = DateTime(newDate.year, newDate.month, newDate.day);
    });
    _loadAttendanceForSelectedDate();
  }

  Future<bool?> _showDiscardChangesDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColorsDark.surface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
        title: Text(
          'Discard Unsaved Edits?',
          style: AppTypography.section(fontSize: 18),
        ),
        content: Text(
          'You have ${_unsavedStudentIds.length} unsaved attendance modifications that will be lost.',
          style: AppTypography.body(color: AppColorsDark.textSecondary),
        ),
        actions: [
          AppTextButton(
            text: 'Keep Editing',
            onPressed: () => Navigator.pop(ctx, false),
          ),
          AppPrimaryButton(
            text: 'Discard Changes',
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
  }

  Future<void> _openDatePicker() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              surface: AppColorsDark.surface,
              primary: AppColorsDark.primary,
              onPrimary: Colors.white,
              onSurface: AppColorsDark.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      await _changeDate(picked);
    }
  }

  // Detailed Modal for Late Arrival, Absence Reason, Remarks
  void _showStudentDetailEditSheet(ChildModel student) {
    if (_isFutureDate) {
      _showFutureDateWarning();
      return;
    }

    final att = _workingAttendance[student.id];
    AttendanceStatus modalStatus = att?.status ?? AttendanceStatus.present;
    final timeController =
        TextEditingController(text: att?.checkInTime ?? '8:30 AM');
    final departureController =
        TextEditingController(text: att?.checkOutTime ?? '');
    final tempController = TextEditingController(
      text: att?.morningTemperatureCelsius != null
          ? att!.morningTemperatureCelsius.toString()
          : '36.5',
    );
    final remarkController =
        TextEditingController(text: att?.teacherNote ?? '');
    String selectedReason = att?.absenceReason ?? 'Mild Illness / Fever';

    final commonAbsenceReasons = [
      'Mild Illness / Fever',
      'Doctor / Clinic Appointment',
      'Family Travel / Vacation',
      'Mild Cold / Resting at Home',
      'Parent Request / Personal',
      'Unknown / Not Disclosed',
    ];

    AppDialog.show(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final isAbsent = modalStatus == AttendanceStatus.absent;

            return AppDialog(
              title: student.name,
              subtitle: 'Age ${student.age} • ${student.className}',
              backButtonText: 'Cancel',
              onBack: () => Navigator.pop(modalCtx),
              publishButtonText: 'Update Child Record',
              onPublish: () {
                final temp = double.tryParse(tempController.text.trim());
                final updated = att!.copyWith(
                  status: modalStatus,
                  checkInTime: !isAbsent ? timeController.text.trim() : null,
                  checkOutTime:
                      !isAbsent && departureController.text.trim().isNotEmpty
                          ? departureController.text.trim()
                          : null,
                  morningTemperatureCelsius: !isAbsent ? temp : null,
                  absenceReason: isAbsent ? selectedReason : null,
                  teacherNote: remarkController.text.trim().isNotEmpty
                      ? remarkController.text.trim()
                      : null,
                  checkedInBy: repo.teacher.title,
                );

                setState(() {
                  _workingAttendance[student.id] = updated;
                  _unsavedStudentIds.add(student.id);
                });

                Navigator.pop(ctx);
              },
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Select Status',
                    style: AppTypography.caption(
                      color: AppColorsDark.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  SegmentedChoice<AttendanceStatus>(
                    options: const [
                      SegmentedOption(
                        value: AttendanceStatus.present,
                        label: 'Present',
                        icon: Icons.check_circle_rounded,
                        selectedColor: AppColorsDark.success,
                      ),
                      SegmentedOption(
                        value: AttendanceStatus.lateArrival,
                        label: 'Late',
                        icon: Icons.access_time_filled_rounded,
                        selectedColor: AppColorsDark.warning,
                        selectedTextColor: Color(0xFF0B1220),
                      ),
                      SegmentedOption(
                        value: AttendanceStatus.absent,
                        label: 'Absent',
                        icon: Icons.cancel_rounded,
                        selectedColor: AppColorsDark.danger,
                      ),
                    ],
                    selectedValue: modalStatus == AttendanceStatus.unmarked
                        ? null
                        : modalStatus,
                    onSelected: (val) {
                      setModalState(() {
                        modalStatus = val;
                        if (val == AttendanceStatus.present &&
                            timeController.text.isEmpty) {
                          timeController.text = '8:25 AM';
                        } else if (val == AttendanceStatus.lateArrival &&
                            timeController.text == '8:25 AM') {
                          timeController.text = '9:15 AM';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.s16),

                  if (!isAbsent) ...[
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            controller: timeController,
                            label: 'Arrival Time',
                            hintText: '8:30 AM',
                            prefixIcon: const Icon(
                              Icons.access_time_rounded,
                              size: 18,
                              color: AppColorsDark.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: AppTextField(
                            controller: departureController,
                            label: 'Departure (Opt)',
                            hintText: '1:00 PM',
                            prefixIcon: const Icon(
                              Icons.logout_rounded,
                              size: 18,
                              color: AppColorsDark.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    AppTextField(
                      controller: tempController,
                      label: 'Morning Temp (°C)',
                      hintText: '36.5',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      prefixIcon: const Icon(
                        Icons.thermostat_rounded,
                        size: 18,
                        color: AppColorsDark.warning,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                  ],

                  if (isAbsent) ...[
                    AppDropdownField<String>(
                      label: 'Absence Reason',
                      value: commonAbsenceReasons.contains(selectedReason)
                          ? selectedReason
                          : commonAbsenceReasons.first,
                      items: commonAbsenceReasons
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(r),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedReason = val);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.s8),
                  ],

                  AppTextField(
                    controller: remarkController,
                    label: 'Teacher Notes / Remarks',
                    hintText: 'Add parent notes or observations...'.tr(),
                    maxLines: 2,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _deriveInitials(ChildModel student) {
    final trimmed = student.name.trim();
    if (trimmed.isEmpty) return 'S';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final currentClass = repo.currentClassroom;
    final filteredStudents = _getFilteredStudents();

    return PopScope(
      canPop: _unsavedStudentIds.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await _showDiscardChangesDialog();
        if (discard == true && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColorsDark.background,
        body: SafeArea(
          child: Column(
            children: [
              // 1. Scaffold Header with Unsaved Dot Indicator (No duplicate save button)
              AppScaffoldHeader(
                title: 'Mark Attendance',
                actions: [
                  if (_unsavedStudentIds.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColorsDark.warning.withValues(alpha: 0.15),
                        borderRadius: AppRadius.pillRadius,
                        border: Border.all(
                          color: AppColorsDark.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColorsDark.warning,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${_unsavedStudentIds.length} unsaved',
                            style: AppTypography.caption(
                              color: AppColorsDark.warning,
                            ).copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),

              // 2. Merged Header Card with Dark Gradient & Date Navigation
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                ),
                child: _buildMergedHeaderCard(currentClass),
              ),

              const SizedBox(height: AppSpacing.s12),

              // 3. Attendance Summary 5 Equal-Width Stats (Height 72)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                ),
                child: _buildAttendanceSummaryMetrics(),
              ),

              const SizedBox(height: AppSpacing.s12),

              // 4. Search Bar & Horizontal Filter Chips
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                ),
                child: AppTextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  hintText: 'Search student by name or ID...'.tr(),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColorsDark.textSecondary,
                    size: 20,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear_rounded,
                            size: 16,
                            color: AppColorsDark.textSecondary,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
              ),

              const SizedBox(height: AppSpacing.s8),

              // Horizontally scrollable filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                ),
                child: Row(
                  children: [
                    _buildFilterChip('All', _totalCount),
                    _buildFilterChip('Present', _presentCount),
                    _buildFilterChip('Late', _lateCount),
                    _buildFilterChip('Absent', _absentCount),
                    _buildFilterChip('Unmarked', _unmarkedCount),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.s8),

              // 5. Student Attendance List (12px gap, 96px bottom padding for sticky bar)
              Expanded(
                child: filteredStudents.isEmpty
                    ? EmptyState(
                        title: 'No Students Found',
                        hint: _searchQuery.isNotEmpty
                            ? 'No students match "$_searchQuery".'
                            : 'No students under the "$_activeFilter" filter.',
                        icon: Icons.person_search_rounded,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          AppSpacing.s8,
                          AppSpacing.screenHorizontal,
                          96, // guarantees sticky bar never covers the last card
                        ),
                        itemCount: filteredStudents.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: AppSpacing.s12),
                        itemBuilder: (ctx, index) {
                          final student = filteredStudents[index];
                          return _buildStudentAttendanceCard(student);
                        },
                      ),
              ),
            ],
          ),
        ),

        // 6. Sticky Bottom Action Bar with [Mark all present] [Save (n)]
        bottomSheet: _buildStickyBottomActionBar(),
      ),
    );
  }

  /// 1 & 2. Merged Header Card with Dark Gradient & Integrated Date Selector
  Widget _buildMergedHeaderCard(dynamic currentClass) {
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final isAtToday = _selectedDate.isAtSameMomentAs(todayMidnight) ||
        _selectedDate.isAfter(todayMidnight);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColorsDark.surfaceElevated,
            AppColorsDark.primaryContainer,
          ],
        ),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColorsDark.border, width: 1.0),
        boxShadow: AppElevation.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top section: Class chip, date title, register subtitle, and real calendar icon in 48px circle
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusChip(
                        label: 'Class: ${currentClass.name}',
                        color: AppColorsDark.primary,
                        icon: Icons.school_rounded,
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        DateFormat('EEEE, d MMM y').format(_selectedDate),
                        style: AppTypography.section(
                          color: AppColorsDark.textPrimary,
                        ).copyWith(fontSize: 18, fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isToday
                            ? 'Live Daily Register • $_totalCount students'
                            : 'Historical Register Record • $_totalCount students',
                        style: AppTypography.caption(
                          color: AppColorsDark.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                // Real calendar icon in 48px circle
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColorsDark.surface.withValues(alpha: 0.60),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColorsDark.border,
                      width: 1.0,
                    ),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    color: AppColorsDark.primary,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, thickness: 1, color: AppColorsDark.border),

          // Integrated date selector bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColorsDark.surface.withValues(alpha: 0.35),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.card - 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: AppColorsDark.textPrimary,
                  ),
                  tooltip: 'Previous Day'.tr(),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _changeDate(
                    _selectedDate.subtract(const Duration(days: 1)),
                  ),
                ),
                InkWell(
                  onTap: _openDatePicker,
                  borderRadius: AppRadius.pillRadius,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: AppColorsDark.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DateFormat('MMM d, y').format(_selectedDate),
                          style: AppTypography.section(
                            color: AppColorsDark.textPrimary,
                          ).copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (_isToday) ...[
                          const SizedBox(width: 6),
                          StatusChip.success(label: 'TODAY'),
                        ],
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    color: isAtToday
                        ? AppColorsDark.textDisabled
                        : AppColorsDark.textPrimary,
                  ),
                  tooltip: isAtToday ? 'Cannot mark future dates' : 'Next Day',
                  visualDensity: VisualDensity.compact,
                  onPressed: isAtToday
                      ? null
                      : () => _changeDate(
                            _selectedDate.add(const Duration(days: 1)),
                          ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 3. Attendance Summary Metrics: 5 equal-width tiles (Height 72), Dark Tinted Surfaces
  Widget _buildAttendanceSummaryMetrics() {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  label: 'Total',
                  value: '$_totalCount',
                  bgColor: AppColorsDark.primary.withValues(alpha: 0.12),
                  textColor: AppColorsDark.primary,
                  icon: Icons.groups_rounded,
                  onTap: () => setState(() => _activeFilter = 'All'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  label: 'Present',
                  value: '$_presentCount',
                  bgColor: AppColorsDark.success.withValues(alpha: 0.12),
                  textColor: AppColorsDark.success,
                  icon: Icons.check_circle_rounded,
                  onTap: () => setState(() => _activeFilter = 'Present'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  label: 'Late',
                  value: '$_lateCount',
                  bgColor: AppColorsDark.warning.withValues(alpha: 0.12),
                  textColor: AppColorsDark.warning,
                  icon: Icons.access_time_filled_rounded,
                  onTap: () => setState(() => _activeFilter = 'Late'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  label: 'Absent',
                  value: '$_absentCount',
                  bgColor: AppColorsDark.danger.withValues(alpha: 0.12),
                  textColor: AppColorsDark.danger,
                  icon: Icons.cancel_rounded,
                  onTap: () => setState(() => _activeFilter = 'Absent'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  label: 'Unmarked',
                  value: '$_unmarkedCount',
                  bgColor: AppColorsDark.textSecondary.withValues(alpha: 0.12),
                  textColor: AppColorsDark.textSecondary,
                  icon: Icons.help_outline_rounded,
                  onTap: () => setState(() => _activeFilter = 'Unmarked'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // Slim Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: _totalCount > 0
                  ? (_totalCount - _unmarkedCount) / _totalCount
                  : 0,
              backgroundColor: AppColorsDark.surfaceElevated,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColorsDark.success,
              ),
              minHeight: 4,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${_totalCount - _unmarkedCount} of $_totalCount marked (${_attendancePercentage.toStringAsFixed(0)}% present)',
                  style: AppTypography.caption(
                    color: AppColorsDark.textSecondary,
                    fontWeight: FontWeight.w600,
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

  Widget _buildMetricTile({
    required String label,
    required String value,
    required Color bgColor,
    required Color textColor,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isSelected =
        _activeFilter == label || (_activeFilter == 'All' && label == 'Total');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 72,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? textColor : Colors.transparent,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: textColor),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTypography.section(color: textColor).copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppTypography.caption(color: textColor).copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 4. Filter Chip with dark surface and count
  Widget _buildFilterChip(String label, int count) {
    final isSelected = _activeFilter == label;

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: () => setState(() => _activeFilter = label),
        borderRadius: AppRadius.pillRadius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColorsDark.primary
                : AppColorsDark.surfaceElevated,
            borderRadius: AppRadius.pillRadius,
            border: Border.all(
              color: isSelected
                  ? AppColorsDark.primary
                  : AppColorsDark.border,
              width: 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '$label ($count)',
            style: AppTypography.caption(
              color: isSelected
                  ? AppColorsDark.textPrimary
                  : AppColorsDark.textSecondary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  /// 6 & 7. Student Card with avatar initials, clean subtitle, orange unsaved dot, and 3-option SegmentedChoice
  Widget _buildStudentAttendanceCard(ChildModel student) {
    final att = _workingAttendance[student.id];
    final status = att?.status ?? AttendanceStatus.unmarked;
    final isUnsaved = _unsavedStudentIds.contains(student.id);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s12),
      borderColor: isUnsaved
          ? AppColorsDark.warning.withValues(alpha: 0.60)
          : AppColorsDark.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Avatar with Initials + Small Orange Dot for Unsaved status (never squeezes name)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColorsDark.surfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isUnsaved
                            ? AppColorsDark.warning
                            : AppColorsDark.border,
                        width: 1.0,
                      ),
                    ),
                    child: Text(
                      _deriveInitials(student),
                      style: AppTypography.section(
                        color: AppColorsDark.primary,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (isUnsaved)
                    Positioned(
                      top: -1,
                      right: -1,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColorsDark.warning,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColorsDark.surface,
                            width: 2.0,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.s12),

              // Student Name & Clean Subtitle (NO sn_sample_... ID)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: AppTypography.section(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Age ${student.age} • ${student.className}',
                      style: AppTypography.caption(
                        color: AppColorsDark.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (att?.checkInTime != null &&
                        (status == AttendanceStatus.present ||
                            status == AttendanceStatus.lateArrival)) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Check-in: ${att!.checkInTime}',
                        style: AppTypography.caption(
                          color: status == AttendanceStatus.present
                              ? AppColorsDark.success
                              : AppColorsDark.warning,
                        ).copyWith(fontSize: 11),
                      ),
                    ],
                    if (att?.absenceReason != null &&
                        att!.absenceReason!.isNotEmpty &&
                        status == AttendanceStatus.absent) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Reason: ${att.absenceReason}',
                        style: AppTypography.caption(
                          color: AppColorsDark.danger,
                        ).copyWith(fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),

              // Edit Details Button
              IconButton(
                icon: const Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: AppColorsDark.primary,
                ),
                tooltip: 'Edit Arrival & Remarks'.tr(),
                onPressed: () => _showStudentDetailEditSheet(student),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),

          // Status controls: 3 options only (Present, Late, Absent). Unmarked is default state with no selection.
          SegmentedChoice<AttendanceStatus>(
            key: Key('attendance_choice_${student.id}'),
            height: 44,
            options: [
              SegmentedOption(
                key: Key('btn_present_${student.id}'),
                value: AttendanceStatus.present,
                label: 'Present',
                icon: Icons.check_circle_rounded,
                selectedColor: AppColorsDark.success,
              ),
              SegmentedOption(
                key: Key('btn_late_${student.id}'),
                value: AttendanceStatus.lateArrival,
                label: 'Late',
                icon: Icons.access_time_filled_rounded,
                selectedColor: AppColorsDark.warning,
                selectedTextColor: const Color(0xFF0B1220),
              ),
              SegmentedOption(
                key: Key('btn_absent_${student.id}'),
                value: AttendanceStatus.absent,
                label: 'Absent',
                icon: Icons.cancel_rounded,
                selectedColor: AppColorsDark.danger,
              ),
            ],
            selectedValue:
                status == AttendanceStatus.unmarked ? null : status,
            onSelected: (newStatus) =>
                _updateStudentStatus(student.id, newStatus),
          ),
        ],
      ),
    );
  }

  /// 4 & 9. Sticky Bottom Action Bar with [Mark all present] [Save (n)]
  Widget _buildStickyBottomActionBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppColorsDark.surface,
        border: Border(top: BorderSide(color: AppColorsDark.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x3D000000),
            blurRadius: 12,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Quick Action 1: Mark All Present
            Expanded(
              flex: 5,
              child: AppSecondaryButton(
                text: 'Mark all present',
                icon: const Icon(Icons.done_all_rounded, size: 16),
                onPressed: _handleMarkAllPresent,
              ),
            ),
            if (_unsavedStudentIds.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.s8),
              InkWell(
                onTap: _handleResetUnsaved,
                borderRadius: AppRadius.buttonRadius,
                child: Container(
                  width: 48,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColorsDark.surfaceElevated,
                    borderRadius: AppRadius.buttonRadius,
                    border: Border.all(color: AppColorsDark.border),
                  ),
                  child: const Icon(
                    Icons.undo_rounded,
                    color: AppColorsDark.danger,
                    size: 20,
                  ),
                ),
              ),
            ],
            const SizedBox(width: AppSpacing.s8),

            // Quick Action 2: Save Attendance
            Expanded(
              flex: 5,
              child: AppPrimaryButton(
                text: _unsavedStudentIds.isNotEmpty
                    ? 'Save (${_unsavedStudentIds.length})'
                    : 'Save',
                icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                onPressed: _unsavedStudentIds.isNotEmpty
                    ? _handleSaveAttendance
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
