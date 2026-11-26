import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/child_model.dart';
import '../widgets/record_activity_dialog.dart';
import 'teacher_attendance_marking_screen.dart';
import 'teacher_observations_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class TeacherStudentDetailScreen extends StatefulWidget {
  final ChildModel student;

  const TeacherStudentDetailScreen({
    super.key,
    required this.student,
  });

  @override
  State<TeacherStudentDetailScreen> createState() =>
      _TeacherStudentDetailScreenState();
}

class _TeacherStudentDetailScreenState
    extends State<TeacherStudentDetailScreen> {
  final repo = MockTeacherRepository.instance;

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

  void _showChildSummaryDialog() {
    final s = widget.student;
    final att = repo.getStudentAttendance(s.id);
    final obs = repo.getObservationsForStudent(s.id);

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: context.palette.card,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: context.palette.skyTint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(s.avatarEmoji, style: const TextStyle(fontSize: 26)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Child Holistic Summary',
                              style: TeacherTextStyles.sectionHeading(fontSize: 17),
                            ),
                            Text(
                              '${s.name} • ${s.className}',
                              style: TeacherTextStyles.caption(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                   Divider(height: 1, color: context.palette.border),
                  const SizedBox(height: 14),
                  Text(
                    'Developmental Highlights',
                    style: TeacherTextStyles.cardTitle(fontSize: 14.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${s.name} shows enthusiastic engagement during cooperative morning routines and tactile arts. Hand-eye motor coordination is tracking well with early writing milestones.',
                    style: TeacherTextStyles.bodyText(fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.palette.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Column(
                      children: [
                        _buildSummaryStatRow('Today Attendance', att?.statusLabel ?? 'Unmarked'),
                        const SizedBox(height: 6),
                        _buildSummaryStatRow('Active Observations', '${obs.length} Logged'),
                        const SizedBox(height: 6),
                        _buildSummaryStatRow('Curriculum Progress', 'On Track (Phase 1)'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.skyBlueDark,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Close Summary', style: TeacherTextStyles.button(fontSize: 13.5)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryStatRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TeacherTextStyles.caption(fontWeight: FontWeight.w500)),
        Text(
          value,
          style: TeacherTextStyles.caption(
            fontWeight: FontWeight.w700,
            color: context.palette.textPrimary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final att = repo.getStudentAttendance(s.id);
    final observations = repo.getObservationsForStudent(s.id);
    final recentActivities = repo.getRecentActivitiesForStudent(s.id);
    final hasAllergy = s.allergies.isNotEmpty && !s.allergies.contains('None');

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Student Profile',
          style: TeacherTextStyles.cardTitle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.skyBlueDark),
            tooltip: 'Share Student Summary',
            onPressed: _showChildSummaryDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Profile Header Card
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFE8F4FD), // Soft sky blue
                      Color(0xFFFFF9F2), // Warm cream
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.primarySkyBlue.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0C273449),
                      blurRadius: 16,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    // Avatar
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: context.palette.card,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.primarySkyBlue,
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0C273449),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(s.avatarEmoji, style: const TextStyle(fontSize: 38)),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  s.name,
                                  style: TeacherTextStyles.sectionHeading(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: AppColors.skyBlueDark,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'ID: ${s.studentDisplayId}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Age: ${s.age} Years • DOB: ${s.birthDate}',
                            style: TeacherTextStyles.caption(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Student Quick Actions Row
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'STUDENT QUICK ACTIONS',
                  style: TeacherTextStyles.caption(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textSecondary,
                  ).copyWith(letterSpacing: 0.8),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.palette.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x06273449),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildQuickActionBtn(
                        icon: Icons.how_to_reg_rounded,
                        label: 'Attendance',
                        color: AppColors.mintGreenDark,
                        bgColor: context.palette.mintTint,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TeacherAttendanceMarkingScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    Expanded(
                      child: _buildQuickActionBtn(
                        icon: Icons.rate_review_rounded,
                        label: 'Observation',
                        color: AppColors.lavenderDark,
                        bgColor: context.palette.lavenderTint,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TeacherObservationsScreen(initialStudent: s),
                            ),
                          );
                        },
                      ),
                    ),
                    Expanded(
                      child: _buildQuickActionBtn(
                        icon: Icons.add_task_rounded,
                        label: 'Record Act.',
                        color: AppColors.peachDark,
                        bgColor: context.palette.peachTint,
                        onTap: () => RecordActivityDialog.show(context, s),
                      ),
                    ),
                    Expanded(
                      child: _buildQuickActionBtn(
                        icon: Icons.assessment_rounded,
                        label: 'Summary',
                        color: AppColors.skyBlueDark,
                        bgColor: context.palette.skyTint,
                        onTap: _showChildSummaryDialog,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. Classroom & Guardian Info Card
              Container(
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.palette.border),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Classroom & Family Info',
                      style: TeacherTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    _buildDetailInfoTile(
                      icon: Icons.school_rounded,
                      label: 'Assigned Class',
                      value: '${s.className} (${s.nurseryName})',
                    ),
                     Divider(height: 16, color: context.palette.border),
                    _buildDetailInfoTile(
                      icon: Icons.family_restroom_rounded,
                      label: 'Parent / Guardian',
                      value: s.parentName,
                    ),
                     Divider(height: 16, color: context.palette.border),
                    _buildDetailInfoTile(
                      icon: Icons.phone_rounded,
                      label: 'Emergency Contact',
                      value: s.emergencyContact,
                      trailingAction: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Calling ${s.parentName} (${s.emergencyContact})...'),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                    ),
                     Divider(height: 16, color: context.palette.border),
                    _buildDetailInfoTile(
                      icon: Icons.bloodtype_rounded,
                      label: 'Blood Group',
                      value: s.bloodGroup,
                    ),
                  ],
                ),
              ),

              // 4. Medical / Allergy Alert Box (if declared)
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: hasAllergy ? const Color(0xFFFFF1F2) : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: hasAllergy ? const Color(0xFFFECDD3) : const Color(0xFFBBF7D0),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      hasAllergy ? Icons.warning_amber_rounded : Icons.health_and_safety_rounded,
                      color: hasAllergy ? AppColors.error : AppColors.success,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasAllergy ? 'Dietary / Allergy Precaution' : 'Health & Dietary Clearance',
                            style: TeacherTextStyles.cardTitle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: hasAllergy ? AppColors.error : const Color(0xFF166534),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hasAllergy ? s.allergies.join(', ') : 'No medical allergies declared by guardians.',
                            style: TeacherTextStyles.caption(
                              fontSize: 12,
                              color: hasAllergy ? const Color(0xFF9F1239) : const Color(0xFF15803D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 5. Recent Attendance Summary
              Container(
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.palette.border),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Recent Attendance Summary',
                            style: TeacherTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (att != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: att.statusBgColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: att.statusBorderColor),
                            ),
                            child: Row(
                              children: [
                                Icon(att.statusIcon, size: 12, color: att.statusColor),
                                const SizedBox(width: 4),
                                Text(
                                  att.statusLabel,
                                  style: TeacherTextStyles.caption(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: att.statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildAttendanceMetric('Monthly Rate', '95.2%', AppColors.mintGreenDark),
                        const SizedBox(width: 10),
                        _buildAttendanceMetric('Present', '21 Days', context.palette.textPrimary),
                        const SizedBox(width: 10),
                        _buildAttendanceMetric(
                          'Temperature',
                          att?.morningTemperatureCelsius != null ? '${att!.morningTemperatureCelsius}°C' : '36.5°C',
                          AppColors.skyBlueDark,
                        ),
                      ],
                    ),
                    if (att?.checkInTime != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Check-in Time: ${att!.checkInTime} • Staff: ${att.checkedInBy ?? "Ms. Nethmi"}',
                        style: TeacherTextStyles.caption(fontSize: 11.5, color: context.palette.textSecondary),
                      ),
                    ],
                    if (att?.teacherNote != null && att!.teacherNote!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Teacher Note: "${att.teacherNote}"',
                        style: TeacherTextStyles.caption(
                          fontSize: 11.5,
                          color: context.palette.textPrimary,
                        ).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 6. Recent Classroom Activities Summary
              Container(
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.palette.border),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Recent Activities Summary',
                            style: TeacherTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => RecordActivityDialog.show(context, s),
                          child: Text(
                            '+ Log Activity',
                            style: TeacherTextStyles.caption(
                              color: AppColors.skyBlueDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...recentActivities.map((act) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: context.palette.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.palette.border.withValues(alpha: 0.7)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(act.illustrationEmoji, style: const TextStyle(fontSize: 20)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            act.title,
                                            style: TeacherTextStyles.cardTitle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          act.time,
                                          style: TeacherTextStyles.caption(
                                            fontSize: 11,
                                            color: context.palette.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      act.description,
                                      style: TeacherTextStyles.caption(fontSize: 11.5, height: 1.3),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 4,
                                      children: act.skillsPracticed.map((skill) {
                                        return Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: context.palette.card,
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: context.palette.border),
                                          ),
                                          child: Text(
                                            skill,
                                            style: TeacherTextStyles.caption(fontSize: 10, color: AppColors.skyBlueDark),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 7. Recent Observations Card
              Container(
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.palette.border),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Teacher Observations',
                            style: TeacherTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TeacherObservationsScreen(initialStudent: s),
                              ),
                            );
                          },
                          child: Text(
                            '+ New Observation',
                            style: TeacherTextStyles.caption(
                              color: AppColors.lavenderDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (observations.isEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Center(
                          child: Text(
                            'No observations logged yet for this month.',
                            style: TeacherTextStyles.caption(color: context.palette.textMuted),
                          ),
                        ),
                      ),
                    ] else ...[
                      ...observations.map((obs) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF5FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.lavender.withValues(alpha: 0.6)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: context.palette.card,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      obs.domain,
                                      style: TeacherTextStyles.caption(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.lavenderDark,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    DateFormat('MMM d').format(obs.date),
                                    style: TeacherTextStyles.caption(fontSize: 11, color: context.palette.textMuted),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                obs.observationNotes,
                                style: TeacherTextStyles.bodyText(fontSize: 12.5, height: 1.35),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.auto_awesome, size: 12, color: AppColors.lavenderDark),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      obs.aiSuggestedSummary,
                                      style: TeacherTextStyles.caption(
                                        fontSize: 11,
                                        color: AppColors.lavenderDark,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TeacherTextStyles.caption(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.palette.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailInfoTile({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? trailingAction,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: context.palette.textSecondary),
        const SizedBox(width: 10),
        SizedBox(
          width: 125,
          child: Text(label, style: TeacherTextStyles.caption(fontWeight: FontWeight.w500)),
        ),
        Expanded(
          child: Text(
            value,
            style: TeacherTextStyles.caption(
              fontWeight: FontWeight.w600,
              color: context.palette.textPrimary,
            ),
          ),
        ),
        if (trailingAction != null)
          InkWell(
            onTap: trailingAction,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.call_outlined, size: 14, color: AppColors.skyBlueDark),
            ),
          ),
      ],
    );
  }

  Widget _buildAttendanceMetric(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.palette.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TeacherTextStyles.statistics(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(title, style: TeacherTextStyles.caption(fontSize: 11, color: context.palette.textSecondary)),
          ],
        ),
      ),
    );
  }
}
