import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';

class TeacherAttendanceMarkingScreen extends StatefulWidget {
  const TeacherAttendanceMarkingScreen({super.key});

  @override
  State<TeacherAttendanceMarkingScreen> createState() =>
      _TeacherAttendanceMarkingScreenState();
}

class _TeacherAttendanceMarkingScreenState
    extends State<TeacherAttendanceMarkingScreen> {
  final repo = MockTeacherRepository.instance;
  String _searchQuery = '';
  String _selectedFilter = 'All'; // All, Present, Late, Absent, Unmarked

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepoUpdated);
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoUpdated);
    super.dispose();
  }

  void _onRepoUpdated() {
    if (mounted) setState(() {});
  }

  List<ChildModel> _getFilteredStudents() {
    final students = repo.currentStudents;
    return students.where((s) {
      final matchesSearch = s.name.toLowerCase().contains(_searchQuery.toLowerCase());
      if (!matchesSearch) return false;

      final att = repo.getStudentAttendance(s.id);
      final status = att?.status ?? AttendanceStatus.unmarked;

      if (_selectedFilter == 'Present') return status == AttendanceStatus.present;
      if (_selectedFilter == 'Late') return status == AttendanceStatus.lateArrival;
      if (_selectedFilter == 'Absent') return status == AttendanceStatus.absent;
      if (_selectedFilter == 'Unmarked') return status == AttendanceStatus.unmarked;

      return true;
    }).toList();
  }

  void _showEditDetailsSheet(ChildModel student, AttendanceRecord? att) {
    final tempController = TextEditingController(
      text: att?.morningTemperatureCelsius?.toString() ?? '36.5',
    );
    final noteController = TextEditingController(text: att?.teacherNote ?? '');
    AttendanceStatus currentStatus = att?.status ?? AttendanceStatus.present;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                  Row(
                    children: [
                      Text(student.avatarEmoji, style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(student.name, style: TeacherTextStyles.sectionHeading(fontSize: 18)),
                            Text('Age ${student.age} • ${student.className}', style: TeacherTextStyles.caption()),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('Attendance Status', style: TeacherTextStyles.formLabel()),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _buildStatusSelectButton(
                        'Present',
                        AttendanceStatus.present,
                        currentStatus,
                        (s) => setModalState(() => currentStatus = s),
                      ),
                      _buildStatusSelectButton(
                        'Late',
                        AttendanceStatus.lateArrival,
                        currentStatus,
                        (s) => setModalState(() => currentStatus = s),
                      ),
                      _buildStatusSelectButton(
                        'Absent',
                        AttendanceStatus.absent,
                        currentStatus,
                        (s) => setModalState(() => currentStatus = s),
                      ),
                      _buildStatusSelectButton(
                        'Excused',
                        AttendanceStatus.excused,
                        currentStatus,
                        (s) => setModalState(() => currentStatus = s),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (currentStatus != AttendanceStatus.absent) ...[
                    Text('Morning Temperature (°C)', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: tempController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        hintText: 'e.g. 36.6',
                        filled: true,
                        fillColor: AppColors.backgroundCream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.cardBorder),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Text('Teacher Observation Note', style: TeacherTextStyles.formLabel()),
                  const SizedBox(height: 6),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Add note (e.g. Arrived cheerful, reported throat irritation)',
                      filled: true,
                      fillColor: AppColors.backgroundCream,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final temp = double.tryParse(tempController.text) ?? 36.5;
                        repo.updateStudentAttendance(
                          student.id,
                          currentStatus,
                          temp: temp,
                          teacherNote: noteController.text.trim(),
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Updated attendance for ${student.name}',
                              style: TeacherTextStyles.caption(color: Colors.white),
                            ),
                            backgroundColor: AppColors.primaryText,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.skyBlueDark,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('Save Attendance Record', style: TeacherTextStyles.button()),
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

  Widget _buildStatusSelectButton(
    String label,
    AttendanceStatus status,
    AttendanceStatus selected,
    ValueChanged<AttendanceStatus> onSelect,
  ) {
    final isSelected = status == selected;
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
      case AttendanceStatus.excused:
        color = const Color(0xFF0288D1);
        break;
      case AttendanceStatus.unmarked:
        color = const Color(0xFF64748B);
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('EEEE, MMMM d, y').format(DateTime.now());
    final filteredStudents = _getFilteredStudents();

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Mark Attendance Register',
          style: TeacherTextStyles.cardTitle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all_rounded, color: AppColors.skyBlueDark),
            tooltip: 'Mark All Present',
            onPressed: () {
              repo.markAllPresent();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'All unrecorded students marked present.',
                    style: TeacherTextStyles.caption(color: Colors.white),
                  ),
                  backgroundColor: AppColors.mintGreenDark,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header stats banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: Colors.white,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            repo.currentClassroom.name,
                            style: TeacherTextStyles.sectionHeading(fontSize: 16),
                          ),
                          Text(
                            formattedDate,
                            style: TeacherTextStyles.caption(fontSize: 12),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.mintGreenLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${repo.presentCount} / ${repo.totalStudentsCount} Present',
                          style: TeacherTextStyles.caption(
                            color: AppColors.mintGreenDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Search Bar
                  TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search student by name...',
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                      filled: true,
                      fillColor: AppColors.backgroundCream,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['All', 'Present', 'Late', 'Absent', 'Unmarked'].map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(filter),
                            selected: isSelected,
                            onSelected: (_) => setState(() => _selectedFilter = filter),
                            selectedColor: AppColors.skyBlueLight,
                            labelStyle: TeacherTextStyles.caption(
                              color: isSelected ? AppColors.skyBlueDark : AppColors.textSecondary,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            ),
                            side: BorderSide(
                              color: isSelected ? AppColors.skyBlueDark : AppColors.cardBorder,
                            ),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: AppColors.cardBorder),

            // Students List
            Expanded(
              child: filteredStudents.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_search_rounded, size: 48, color: AppColors.textMuted),
                          const SizedBox(height: 10),
                          Text('No students found', style: TeacherTextStyles.cardTitle()),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredStudents.length,
                      itemBuilder: (ctx, index) {
                        final student = filteredStudents[index];
                        final att = repo.getStudentAttendance(student.id);
                        final status = att?.status ?? AttendanceStatus.unmarked;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: status == AttendanceStatus.absent
                                  ? const Color(0xFFFFCDD2)
                                  : AppColors.cardBorder,
                              width: 1.1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                // Avatar
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.backgroundCream,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(student.avatarEmoji, style: const TextStyle(fontSize: 22)),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Student Info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        student.name,
                                        style: TeacherTextStyles.cardTitle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Text(
                                            'Age ${student.age}',
                                            style: TeacherTextStyles.caption(fontSize: 11.5),
                                          ),
                                          if (att?.checkInTime != null) ...[
                                            Text(' • In: ${att!.checkInTime}', style: TeacherTextStyles.caption(fontSize: 11.5)),
                                          ],
                                          if (att?.morningTemperatureCelsius != null) ...[
                                            Text(' • ${att!.morningTemperatureCelsius}°C', style: TeacherTextStyles.caption(fontSize: 11.5)),
                                          ],
                                        ],
                                      ),
                                      if (att?.absenceReason != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          'Reason: ${att!.absenceReason}',
                                          style: TeacherTextStyles.caption(
                                            fontSize: 11,
                                            color: AppColors.error,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 8),

                                // Quick Status Toggle Buttons
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildQuickActionButton(
                                      'P',
                                      status == AttendanceStatus.present,
                                      AppColors.mintGreenDark,
                                      () => repo.updateStudentAttendance(student.id, AttendanceStatus.present),
                                    ),
                                    const SizedBox(width: 5),
                                    _buildQuickActionButton(
                                      'L',
                                      status == AttendanceStatus.lateArrival,
                                      const Color(0xFFE65100),
                                      () => repo.updateStudentAttendance(student.id, AttendanceStatus.lateArrival),
                                    ),
                                    const SizedBox(width: 5),
                                    _buildQuickActionButton(
                                      'A',
                                      status == AttendanceStatus.absent,
                                      AppColors.error,
                                      () => repo.updateStudentAttendance(student.id, AttendanceStatus.absent),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.textMuted),
                                      onPressed: () => _showEditDetailsSheet(student, att),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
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
      ),
    );
  }

  Widget _buildQuickActionButton(
    String letter,
    bool isSelected,
    Color activeColor,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: isSelected ? activeColor : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? activeColor : AppColors.cardBorder,
          ),
        ),
        child: Center(
          child: Text(
            letter,
            style: TextStyle(
              color: isSelected ? Colors.white : AppColors.primaryText,
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}
