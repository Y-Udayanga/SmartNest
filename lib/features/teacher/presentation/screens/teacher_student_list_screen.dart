import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';
import 'teacher_observations_screen.dart';

class TeacherStudentListScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const TeacherStudentListScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<TeacherStudentListScreen> createState() => _TeacherStudentListScreenState();
}

class _TeacherStudentListScreenState extends State<TeacherStudentListScreen> {
  final repo = MockTeacherRepository.instance;
  String _searchQuery = '';
  String _activeFilter = 'All'; // All, Present, Absent, Allergies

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
      final matchesSearch = s.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.parentName.toLowerCase().contains(_searchQuery.toLowerCase());
      if (!matchesSearch) return false;

      final att = repo.getStudentAttendance(s.id);
      if (_activeFilter == 'Present') return att?.status == AttendanceStatus.present;
      if (_activeFilter == 'Absent') return att?.status == AttendanceStatus.absent;
      if (_activeFilter == 'Allergies') {
        return s.allergies.isNotEmpty && !s.allergies.contains('None');
      }

      return true;
    }).toList();
  }

  void _showStudentDetailModal(ChildModel student) {
    final att = repo.getStudentAttendance(student.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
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
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.skyBlueLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(student.avatarEmoji, style: const TextStyle(fontSize: 32)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(student.name, style: TeacherTextStyles.sectionHeading(fontSize: 19)),
                        Text('Age ${student.age} • ${student.className}', style: TeacherTextStyles.caption(fontSize: 13)),
                        Text('DOB: ${student.birthDate}', style: TeacherTextStyles.caption(fontSize: 11.5)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(height: 1, color: AppColors.cardBorder),
              const SizedBox(height: 14),

              // Emergency & Medical
              _buildInfoRow(Icons.family_restroom_rounded, 'Parents', student.parentName),
              const SizedBox(height: 10),
              _buildInfoRow(Icons.phone_rounded, 'Emergency Contact', student.emergencyContact),
              const SizedBox(height: 10),
              _buildInfoRow(Icons.bloodtype_rounded, 'Blood Group', student.bloodGroup),
              const SizedBox(height: 10),
              _buildInfoRow(
                Icons.warning_amber_rounded,
                'Allergies / Special Needs',
                student.allergies.join(', '),
                valueColor: student.allergies.contains('None') ? AppColors.primaryText : AppColors.error,
              ),
              const SizedBox(height: 10),
              _buildInfoRow(
                Icons.how_to_reg_rounded,
                'Today\'s Status',
                att?.statusLabel ?? 'Unmarked',
                valueColor: att?.statusColor ?? AppColors.textSecondary,
              ),

              const SizedBox(height: 22),

              // Action: Add Observation for this child
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TeacherObservationsScreen(initialStudent: student),
                      ),
                    );
                  },
                  icon: const Icon(Icons.rate_review_rounded, size: 18),
                  label: Text('Record Child Observation', style: TeacherTextStyles.button()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.skyBlueDark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          child: Text(label, style: TeacherTextStyles.caption(fontWeight: FontWeight.w500)),
        ),
        Expanded(
          child: Text(
            value,
            style: TeacherTextStyles.caption(
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.primaryText,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredStudents();

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Classroom Students',
          style: TeacherTextStyles.cardTitle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        automaticallyImplyLeading: widget.showAppBarBackButton,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header Search & Filter Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              color: Colors.white,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${repo.currentClassroom.name} (${filtered.length} Children)',
                        style: TeacherTextStyles.sectionHeading(fontSize: 15),
                      ),
                      Text(
                        repo.currentClassroom.ageGroup,
                        style: TeacherTextStyles.caption(
                          color: AppColors.skyBlueDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search by child or parent name...',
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
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['All', 'Present', 'Absent', 'Allergies'].map((f) {
                        final isSel = _activeFilter == f;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(f),
                            selected: isSel,
                            onSelected: (_) => setState(() => _activeFilter = f),
                            selectedColor: AppColors.skyBlueLight,
                            labelStyle: TeacherTextStyles.caption(
                              color: isSel ? AppColors.skyBlueDark : AppColors.textSecondary,
                              fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                            ),
                            side: BorderSide(
                              color: isSel ? AppColors.skyBlueDark : AppColors.cardBorder,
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
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filtered.length,
                itemBuilder: (ctx, index) {
                  final student = filtered[index];
                  final att = repo.getStudentAttendance(student.id);
                  final hasAllergy = student.allergies.isNotEmpty && !student.allergies.contains('None');

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.cardBorder, width: 1.1),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _showStudentDetailModal(student),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.backgroundCream,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: Text(student.avatarEmoji, style: const TextStyle(fontSize: 24)),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      student.name,
                                      style: TeacherTextStyles.cardTitle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Age ${student.age} • Blood: ${student.bloodGroup}',
                                      style: TeacherTextStyles.caption(fontSize: 12),
                                    ),
                                    if (hasAllergy) ...[
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF1F2),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '⚠️ ${student.allergies.first}',
                                          style: TeacherTextStyles.caption(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.error,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (att != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: att.statusBgColor,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: att.statusBorderColor),
                                  ),
                                  child: Text(
                                    att.statusLabel,
                                    style: TeacherTextStyles.caption(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: att.statusColor,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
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
}
