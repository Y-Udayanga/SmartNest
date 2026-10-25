import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';

/// Complete Student Attendance Marking Screen.
/// Enables nursery teachers to mark and edit attendance records for all students
/// in their assigned classroom, review dynamically calculated attendance metrics,
/// manage date navigation and history, enter late arrival and absence remarks,
/// and save records locally to the shared repository.
class TeacherAttendanceMarkingScreen extends StatefulWidget {
  final DateTime? initialDate;

  const TeacherAttendanceMarkingScreen({
    super.key,
    this.initialDate,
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

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = widget.initialDate ?? DateTime(now.year, now.month, now.day);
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
    if (mounted && _unsavedStudentIds.isEmpty) {
      _loadAttendanceForSelectedDate();
    }
  }

  void _loadAttendanceForSelectedDate() {
    final records = repo.getAttendanceForDate(_selectedDate);
    setState(() {
      _workingAttendance.clear();
      _savedAttendance.clear();
      _unsavedStudentIds.clear();

      for (final s in repo.currentStudents) {
        final existing = records[s.id];
        final record = existing ??
            AttendanceRecord(
              id: 'att_${_formatDateKey(_selectedDate)}_${s.id}',
              childId: s.id,
              classroomId: repo.selectedClassId,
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

  // Attendance dynamic summary counts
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Mark All as Present?',
            style: TeacherTextStyles.cardTitle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          content: Text(
            'This action will update $nonPresentCount student(s) to Present with standard morning check-in time (8:25 AM).',
            style: TeacherTextStyles.bodyText(fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TeacherTextStyles.caption(fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.mintGreenDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('Confirm All Present', style: TeacherTextStyles.button(fontSize: 13)),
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
            morningTemperatureCelsius: existing.morningTemperatureCelsius ?? 36.5,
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
          'Marked all students as Present. Remember to tap Save.',
          style: TeacherTextStyles.caption(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.skyBlueDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
          style: TeacherTextStyles.caption(color: Colors.white),
        ),
        backgroundColor: AppColors.textSecondary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Incomplete Register',
                  style: TeacherTextStyles.cardTitle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: Text(
            '$_unmarkedCount student(s) are currently marked as "Not Marked". Do you want to proceed and save them as Unmarked, or return to complete the register?',
            style: TeacherTextStyles.bodyText(fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Complete Register',
                style: TeacherTextStyles.caption(fontWeight: FontWeight.w700, color: AppColors.skyBlueDark),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warning,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('Save as Unmarked', style: TeacherTextStyles.button(fontSize: 13)),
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
          style: TeacherTextStyles.caption(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.mintGreenDark,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showFutureDateWarning() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Future attendance cannot be marked in advance.',
          style: TeacherTextStyles.caption(color: Colors.white),
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Discard Unsaved Edits?',
          style: TeacherTextStyles.cardTitle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'You have ${_unsavedStudentIds.length} unsaved attendance modifications that will be lost.',
          style: TeacherTextStyles.bodyText(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep Editing', style: TeacherTextStyles.caption(fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('Discard Changes', style: TeacherTextStyles.button(fontSize: 13)),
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
            colorScheme: const ColorScheme.light(
              primary: AppColors.skyBlueDark,
              onPrimary: Colors.white,
              onSurface: AppColors.primaryText,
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
    final timeController = TextEditingController(text: att?.checkInTime ?? '8:30 AM');
    final departureController = TextEditingController(text: att?.checkOutTime ?? '');
    final tempController = TextEditingController(
      text: att?.morningTemperatureCelsius != null ? att!.morningTemperatureCelsius.toString() : '36.5',
    );
    final remarkController = TextEditingController(text: att?.teacherNote ?? '');
    String selectedReason = att?.absenceReason ?? 'Mild Illness / Fever';

    final commonAbsenceReasons = [
      'Mild Illness / Fever',
      'Doctor / Clinic Appointment',
      'Family Travel / Vacation',
      'Mild Cold / Resting at Home',
      'Parent Request / Personal',
      'Unknown / Not Disclosed',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final isAbsent = modalStatus == AttendanceStatus.absent;
            final isLate = modalStatus == AttendanceStatus.lateArrival;

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(modalCtx).size.height * 0.85,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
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
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Student Header
                    Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: AppColors.skyBlueLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.skyBlueDark.withValues(alpha: 0.2)),
                          ),
                          child: Center(
                            child: Text(student.avatarEmoji, style: const TextStyle(fontSize: 26)),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(student.name, style: TeacherTextStyles.cardTitle(fontSize: 16, fontWeight: FontWeight.w700)),
                              Text('${student.studentDisplayId} • ${student.className}', style: TeacherTextStyles.caption(fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    const SizedBox(height: 14),

                    // Status Selector
                    Text('Select Status', style: TeacherTextStyles.formLabel(fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildModalStatusChip('✓ Present', AttendanceStatus.present, modalStatus, (s) {
                          setModalState(() {
                            modalStatus = s;
                            if (timeController.text.isEmpty) timeController.text = '8:25 AM';
                          });
                        }),
                        _buildModalStatusChip('⏱ Late Arrival', AttendanceStatus.lateArrival, modalStatus, (s) {
                          setModalState(() {
                            modalStatus = s;
                            if (timeController.text == '8:25 AM') timeController.text = '9:15 AM';
                          });
                        }),
                        _buildModalStatusChip('✕ Absent', AttendanceStatus.absent, modalStatus, (s) => setModalState(() => modalStatus = s)),
                        _buildModalStatusChip('? Unmarked', AttendanceStatus.unmarked, modalStatus, (s) => setModalState(() => modalStatus = s)),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Arrival & Departure Time (if Present or Late)
                    if (!isAbsent) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Arrival Time', style: TeacherTextStyles.formLabel(fontSize: 12)),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: timeController,
                                  style: TeacherTextStyles.bodyText(fontSize: 13),
                                  decoration: InputDecoration(
                                    hintText: 'e.g. 8:30 AM',
                                    filled: true,
                                    fillColor: AppColors.backgroundCream,
                                    prefixIcon: const Icon(Icons.access_time_rounded, size: 18, color: AppColors.skyBlueDark),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Departure (Optional)', style: TeacherTextStyles.formLabel(fontSize: 12)),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: departureController,
                                  style: TeacherTextStyles.bodyText(fontSize: 13),
                                  decoration: InputDecoration(
                                    hintText: 'e.g. 1:00 PM',
                                    filled: true,
                                    fillColor: AppColors.backgroundCream,
                                    prefixIcon: const Icon(Icons.logout_rounded, size: 18, color: AppColors.textMuted),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Temperature Field
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Morning Temperature (°C)', style: TeacherTextStyles.formLabel(fontSize: 12)),
                          const SizedBox(height: 6),
                          TextField(
                            controller: tempController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: TeacherTextStyles.bodyText(fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'e.g. 36.5',
                              filled: true,
                              fillColor: AppColors.backgroundCream,
                              prefixIcon: const Icon(Icons.thermostat_rounded, size: 18, color: AppColors.peachDark),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Absence Reason Selection (if Absent)
                    if (isAbsent) ...[
                      Text('Absence Reason', style: TeacherTextStyles.formLabel(fontSize: 13)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundCream,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: commonAbsenceReasons.contains(selectedReason) ? selectedReason : commonAbsenceReasons.first,
                            isExpanded: true,
                            items: commonAbsenceReasons.map((r) {
                              return DropdownMenuItem(value: r, child: Text(r, style: TeacherTextStyles.bodyText(fontSize: 13)));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setModalState(() => selectedReason = val);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Teacher Remarks
                    Text('Teacher Remarks / Notes', style: TeacherTextStyles.formLabel(fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: remarkController,
                      maxLines: 2,
                      style: TeacherTextStyles.bodyText(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: isLate
                            ? 'e.g. Traffic delay on High Level Road. Parent informed early.'
                            : isAbsent
                                ? 'e.g. Mom reported mild cough. Resting today.'
                                : 'e.g. Entered nursery cheerfully carrying drawing kit.',
                        filled: true,
                        fillColor: AppColors.backgroundCream,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final temp = double.tryParse(tempController.text.trim());
                          final updated = att!.copyWith(
                            status: modalStatus,
                            checkInTime: !isAbsent ? timeController.text.trim() : null,
                            checkOutTime: !isAbsent && departureController.text.trim().isNotEmpty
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
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.skyBlueDark,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text('Update Child Record', style: TeacherTextStyles.button(fontSize: 14)),
                      ),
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

  Widget _buildModalStatusChip(
    String label,
    AttendanceStatus status,
    AttendanceStatus currentSelected,
    ValueChanged<AttendanceStatus> onSelect,
  ) {
    final isSelected = status == currentSelected;
    Color color;
    switch (status) {
      case AttendanceStatus.present:
        color = AppColors.mintGreenDark;
        break;
      case AttendanceStatus.lateArrival:
        color = const Color(0xFFE65100);
        break;
      case AttendanceStatus.absent:
        color = AppColors.error;
        break;
      case AttendanceStatus.unmarked:
      default:
        color = AppColors.textSecondary;
        break;
    }

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelect(status),
      selectedColor: color.withValues(alpha: 0.15),
      labelStyle: TeacherTextStyles.caption(
        color: isSelected ? color : AppColors.primaryText,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(
        color: isSelected ? color : AppColors.cardBorder,
        width: isSelected ? 1.5 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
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
        backgroundColor: AppColors.backgroundCream,
        appBar: AppBar(
          title: Text(
            'Mark Attendance',
            style: TeacherTextStyles.cardTitle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0,
          actions: [
            // Save Button in AppBar
            TextButton.icon(
              onPressed: _unsavedStudentIds.isNotEmpty ? _handleSaveAttendance : null,
              icon: const Icon(Icons.save_rounded, size: 18),
              label: Text('Save', style: TeacherTextStyles.button(fontSize: 13, color: _unsavedStudentIds.isNotEmpty ? AppColors.skyBlueDark : AppColors.textMuted)),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              // 1. Header Banner & Date Selector
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    _buildAttendanceHeader(currentClass),
                    const SizedBox(height: 10),
                    _buildDateSelectorStrip(),
                  ],
                ),
              ),

              const Divider(height: 1, color: AppColors.cardBorder),

              // 2. Attendance Summary Metrics Strip
              _buildAttendanceSummaryMetrics(),

              // 3. Search Bar & Filter Chips
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: TeacherTextStyles.bodyText(fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'Search student by name or ID...',
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 16, color: AppColors.textMuted),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                        filled: true,
                        fillColor: AppColors.backgroundCream,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Filter chips row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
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
                  ],
                ),
              ),

              const Divider(height: 1, color: AppColors.cardBorder),

              // 4. Student Attendance List
              Expanded(
                child: filteredStudents.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEFF6FF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(Icons.person_search_rounded, size: 32, color: AppColors.skyBlueDark),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text('No Students Found', style: TeacherTextStyles.sectionHeading(fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'No students match "$_searchQuery".'
                                    : 'No students under the "$_activeFilter" filter.',
                                style: TeacherTextStyles.caption(),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                        itemCount: filteredStudents.length,
                        itemBuilder: (ctx, index) {
                          final student = filteredStudents[index];
                          return _buildStudentAttendanceCard(student);
                        },
                      ),
              ),
            ],
          ),
        ),

        // 5. Sticky Bottom Action Area
        bottomSheet: _buildStickyBottomActionBar(),
      ),
    );
  }

  /// 1. Attendance Header Banner with Classroom, Date & Teacher info
  Widget _buildAttendanceHeader(dynamic currentClass) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEBF5FB),
            Color(0xFFF3E8FF),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Class: ${currentClass.name}',
                        style: TeacherTextStyles.caption(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.skyBlueDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Teacher: ${repo.teacher.name}',
                        style: TeacherTextStyles.caption(fontSize: 11.5, color: AppColors.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormat('EEEE, MMMM d, y').format(_selectedDate),
                  style: TeacherTextStyles.sectionHeading(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  _isToday
                      ? 'Live Daily Register • ${repo.totalStudentsCount} Students'
                      : 'Historical Register Record',
                  style: TeacherTextStyles.caption(
                    fontSize: 11.5,
                    color: _isToday ? AppColors.mintGreenDark : AppColors.textSecondary,
                    fontWeight: _isToday ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          // Friendly calendar illustration icon
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.skyBlueDark.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Center(
              child: Text('📅', style: TextStyle(fontSize: 26)),
            ),
          ),
        ],
      ),
    );
  }

  /// 2. Date Selector with Previous, Next, Calendar Picker & Today
  Widget _buildDateSelectorStrip() {
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final isAtToday = _selectedDate.isAtSameMomentAs(todayMidnight) || _selectedDate.isAfter(todayMidnight);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Previous Date Button
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, color: AppColors.primaryText),
            tooltip: 'Previous Day',
            visualDensity: VisualDensity.compact,
            onPressed: () => _changeDate(_selectedDate.subtract(const Duration(days: 1))),
          ),

          // Date Display & Picker trigger
          InkWell(
            onTap: _openDatePicker,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 15, color: AppColors.skyBlueDark),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat('MMM d, y').format(_selectedDate),
                    style: TeacherTextStyles.cardTitle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  if (_isToday) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.mintGreenLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'TODAY',
                        style: TeacherTextStyles.caption(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.mintGreenDark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Next Date Button (Disabled if currently at today to prevent future editing)
          IconButton(
            icon: Icon(
              Icons.chevron_right_rounded,
              color: isAtToday ? AppColors.textMuted : AppColors.primaryText,
            ),
            tooltip: isAtToday ? 'Cannot mark future dates' : 'Next Day',
            visualDensity: VisualDensity.compact,
            onPressed: isAtToday ? null : () => _changeDate(_selectedDate.add(const Duration(days: 1))),
          ),
        ],
      ),
    );
  }

  /// 3. Attendance Summary Cards & Progress Indicator
  Widget _buildAttendanceSummaryMetrics() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          // Dynamic metric cards
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'Total',
                  '$_totalCount',
                  const Color(0xFFF0F7FF),
                  AppColors.skyBlueDark,
                  Icons.groups_rounded,
                  () => setState(() => _activeFilter = 'All'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  'Present',
                  '$_presentCount',
                  const Color(0xFFECFDF5),
                  AppColors.mintGreenDark,
                  Icons.check_circle_rounded,
                  () => setState(() => _activeFilter = 'Present'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  'Late',
                  '$_lateCount',
                  const Color(0xFFFFFBEB),
                  const Color(0xFFE65100),
                  Icons.access_time_rounded,
                  () => setState(() => _activeFilter = 'Late'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  'Absent',
                  '$_absentCount',
                  const Color(0xFFFEF2F2),
                  AppColors.error,
                  Icons.cancel_rounded,
                  () => setState(() => _activeFilter = 'Absent'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  'Unmarked',
                  '$_unmarkedCount',
                  const Color(0xFFF3F4F6),
                  AppColors.textSecondary,
                  Icons.help_outline_rounded,
                  () => setState(() => _activeFilter = 'Unmarked'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _totalCount > 0 ? (_totalCount - _unmarkedCount) / _totalCount : 0,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.mintGreenDark),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${_totalCount - _unmarkedCount} of $_totalCount Marked (${_attendancePercentage.toStringAsFixed(0)}% Present)',
                  style: TeacherTextStyles.caption(fontSize: 11, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_unsavedStudentIds.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  '● ${_unsavedStudentIds.length} Unsaved Changes',
                  style: TeacherTextStyles.caption(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFFD97706)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(
    String label,
    String value,
    Color bgColor,
    Color textColor,
    IconData icon,
    VoidCallback onTap,
  ) {
    final isSelected = _activeFilter == label || (_activeFilter == 'All' && label == 'Total');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? textColor : Colors.transparent,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: textColor),
            const SizedBox(height: 2),
            Text(
              value,
              style: TeacherTextStyles.sectionHeading(fontSize: 15, fontWeight: FontWeight.w800, color: textColor),
            ),
            Text(
              label,
              style: TeacherTextStyles.caption(fontSize: 9.5, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int count) {
    final isSelected = _activeFilter == label;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text('$label ($count)'),
        selected: isSelected,
        onSelected: (_) => setState(() => _activeFilter = label),
        selectedColor: AppColors.skyBlueLight,
        backgroundColor: AppColors.backgroundCream,
        labelStyle: TeacherTextStyles.caption(
          fontSize: 11.5,
          color: isSelected ? AppColors.skyBlueDark : AppColors.textSecondary,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
        side: BorderSide(color: isSelected ? AppColors.skyBlueDark : AppColors.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// 4. Individual Student Attendance Card with Accessible Segmented Status Controls
  Widget _buildStudentAttendanceCard(ChildModel student) {
    final att = _workingAttendance[student.id];
    final status = att?.status ?? AttendanceStatus.unmarked;
    final isUnsaved = _unsavedStudentIds.contains(student.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isUnsaved
              ? const Color(0xFFFDE68A)
              : (status == AttendanceStatus.absent ? const Color(0xFFFFCDD2) : AppColors.cardBorder),
          width: isUnsaved ? 1.5 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                // Profile Avatar with Soft Circle
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.backgroundCream,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Center(
                    child: Text(student.avatarEmoji, style: const TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),

                // Name & ID
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              student.name,
                              style: TeacherTextStyles.cardTitle(fontSize: 14.5, fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isUnsaved)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: Text(
                                'Unsaved',
                                style: TeacherTextStyles.caption(fontSize: 9.5, fontWeight: FontWeight.w700, color: const Color(0xFFD97706)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(student.studentDisplayId, style: TeacherTextStyles.caption(fontSize: 11, fontWeight: FontWeight.w600)),
                          Text(' • Age ${student.age}', style: TeacherTextStyles.caption(fontSize: 11)),
                          if (att?.checkInTime != null) ...[
                            Text(' • ${att!.checkInTime}', style: TeacherTextStyles.caption(fontSize: 11, color: AppColors.mintGreenDark)),
                          ],
                        ],
                      ),
                      if (att?.absenceReason != null && att!.absenceReason!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Reason: ${att.absenceReason}',
                          style: TeacherTextStyles.caption(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.w500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),

                // Edit Details Button
                IconButton(
                  icon: const Icon(Icons.tune_rounded, size: 18, color: AppColors.skyBlueDark),
                  tooltip: 'Edit Arrival & Remarks',
                  onPressed: () => _showStudentDetailEditSheet(student),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: 8),

            // Accessible Segmented Status Controls (Not relying on color alone: Icon + Label)
            Row(
              children: [
                Expanded(
                  child: _buildAccessibleStatusButton(
                    key: Key('btn_present_${student.id}'),
                    label: 'Present',
                    icon: Icons.check_circle_outline_rounded,
                    selectedIcon: Icons.check_circle_rounded,
                    isSelected: status == AttendanceStatus.present,
                    activeColor: AppColors.mintGreenDark,
                    activeBgColor: const Color(0xFFECFDF5),
                    onTap: () => _updateStudentStatus(student.id, AttendanceStatus.present),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildAccessibleStatusButton(
                    key: Key('btn_late_${student.id}'),
                    label: 'Late',
                    icon: Icons.schedule_rounded,
                    selectedIcon: Icons.access_time_filled_rounded,
                    isSelected: status == AttendanceStatus.lateArrival,
                    activeColor: const Color(0xFFE65100),
                    activeBgColor: const Color(0xFFFFFBEB),
                    onTap: () => _updateStudentStatus(student.id, AttendanceStatus.lateArrival),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildAccessibleStatusButton(
                    key: Key('btn_absent_${student.id}'),
                    label: 'Absent',
                    icon: Icons.cancel_outlined,
                    selectedIcon: Icons.cancel_rounded,
                    isSelected: status == AttendanceStatus.absent,
                    activeColor: AppColors.error,
                    activeBgColor: const Color(0xFFFEF2F2),
                    onTap: () => _updateStudentStatus(student.id, AttendanceStatus.absent),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildAccessibleStatusButton(
                    key: Key('btn_unmarked_${student.id}'),
                    label: 'Unmarked',
                    icon: Icons.help_outline_rounded,
                    selectedIcon: Icons.help_rounded,
                    isSelected: status == AttendanceStatus.unmarked,
                    activeColor: AppColors.textSecondary,
                    activeBgColor: const Color(0xFFF1F5F9),
                    onTap: () => _updateStudentStatus(student.id, AttendanceStatus.unmarked),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessibleStatusButton({
    Key? key,
    required String label,
    required IconData icon,
    required IconData selectedIcon,
    required bool isSelected,
    required Color activeColor,
    required Color activeBgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? activeBgColor : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? activeColor : const Color(0xFFE2E8F0),
            width: isSelected ? 1.6 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Icon(
              isSelected ? selectedIcon : icon,
              size: 15,
              color: isSelected ? activeColor : AppColors.textSecondary,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TeacherTextStyles.caption(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  /// 5. Sticky Bottom Action Bar with Mark All, Reset & Save Attendance
  Widget _buildStickyBottomActionBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.cardBorder)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Quick Action 1: Mark All Present
          OutlinedButton.icon(
            onPressed: _handleMarkAllPresent,
            icon: const Icon(Icons.done_all_rounded, size: 16),
            label: Text('Mark All Present', style: TeacherTextStyles.caption(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.mintGreenDark)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.mintGreenDark),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            ),
          ),
          const SizedBox(width: 8),

          // Quick Action 2: Reset Unsaved
          if (_unsavedStudentIds.isNotEmpty) ...[
            IconButton(
              icon: const Icon(Icons.undo_rounded, color: AppColors.error),
              tooltip: 'Reset Unsaved Changes',
              onPressed: _handleResetUnsaved,
            ),
            const SizedBox(width: 4),
          ],

          // Quick Action 3: Save Attendance
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _handleSaveAttendance,
              icon: const Icon(Icons.cloud_upload_outlined, size: 18),
              label: Text(
                _unsavedStudentIds.isNotEmpty ? 'Save (${_unsavedStudentIds.length})' : 'Save Register',
                style: TeacherTextStyles.button(fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.skyBlueDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
