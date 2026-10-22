import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/child_observation_model.dart';

class TeacherObservationsScreen extends StatefulWidget {
  final ChildModel? initialStudent;
  final bool showAppBarBackButton;

  const TeacherObservationsScreen({
    super.key,
    this.initialStudent,
    this.showAppBarBackButton = true,
  });

  @override
  State<TeacherObservationsScreen> createState() => _TeacherObservationsScreenState();
}

class _TeacherObservationsScreenState extends State<TeacherObservationsScreen> {
  final repo = MockTeacherRepository.instance;

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepoUpdated);
    if (widget.initialStudent != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAddObservationSheet(preselectedStudent: widget.initialStudent);
      });
    }
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoUpdated);
    super.dispose();
  }

  void _onRepoUpdated() {
    if (mounted) setState(() {});
  }

  void _showAddObservationSheet({ChildModel? preselectedStudent}) {
    final students = repo.currentStudents;
    ChildModel selectedStudent = preselectedStudent ?? students.first;
    String selectedDomain = 'Fine Motor & Creative';
    final notesController = TextEditingController();
    final aiSummaryController = TextEditingController();
    bool isParentVisible = false;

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
              child: SingleChildScrollView(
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
                    Text(
                      'Record Child Observation',
                      style: TeacherTextStyles.sectionHeading(fontSize: 18),
                    ),
                    const SizedBox(height: 14),

                    // Student Selector
                    Text('Select Child', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundCream,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<ChildModel>(
                          value: selectedStudent,
                          isExpanded: true,
                          items: students.map((s) {
                            return DropdownMenuItem<ChildModel>(
                              value: s,
                              child: Text(
                                '${s.avatarEmoji}  ${s.name} (Age ${s.age})',
                                style: TeacherTextStyles.bodyText(),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => selectedStudent = val);
                            }
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Domain Selector
                    Text('Developmental Domain', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        'Fine Motor & Creative',
                        'Language & Phonics',
                        'Gross Motor & Balance',
                        'Social-Emotional',
                        'Cognitive & Problem Solving',
                      ].map((dom) {
                        final isSel = selectedDomain == dom;
                        return ChoiceChip(
                          label: Text(dom),
                          selected: isSel,
                          onSelected: (_) => setModalState(() => selectedDomain = dom),
                          selectedColor: AppColors.lavenderLight,
                          labelStyle: TeacherTextStyles.caption(
                            color: isSel ? AppColors.lavenderDark : AppColors.primaryText,
                            fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: isSel ? AppColors.lavenderDark : AppColors.cardBorder,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 14),

                    // Observation Notes
                    Text('Observation Notes', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Describe behaviors, milestone demonstrations, or social interactions...',
                        filled: true,
                        fillColor: AppColors.backgroundCream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.cardBorder),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Simulated AI Assistant Button
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            if (notesController.text.trim().isEmpty) {
                              notesController.text =
                                  '${selectedStudent.name} demonstrated focused attention and enthusiastic peer collaboration during group learning.';
                            }
                            aiSummaryController.text =
                                'Demonstrated positive milestone progress in $selectedDomain with confident self-expression and cooperative engagement.';
                            setModalState(() {});
                          },
                          icon: const Icon(Icons.auto_awesome, size: 14, color: AppColors.lavenderDark),
                          label: Text(
                            'Generate AI Summary Draft',
                            style: TeacherTextStyles.caption(
                              color: AppColors.lavenderDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.lavenderDark),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                        ),
                      ],
                    ),

                    if (aiSummaryController.text.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('AI-Assisted Developmental Summary', style: TeacherTextStyles.formLabel(fontSize: 13)),
                      const SizedBox(height: 4),
                      TextField(
                        controller: aiSummaryController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFFF9F5FF),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.lavender),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    // Parent Visibility Toggle
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundCream,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Publish to Parent Portal',
                                style: TeacherTextStyles.cardTitle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                isParentVisible ? 'Visible on Parent Child Summary' : 'Private Teacher Observation',
                                style: TeacherTextStyles.caption(
                                  fontSize: 11.5,
                                  color: isParentVisible ? AppColors.mintGreenDark : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: isParentVisible,
                            activeThumbColor: AppColors.mintGreenDark,
                            activeTrackColor: AppColors.secondaryMintGreen,
                            onChanged: (val) => setModalState(() => isParentVisible = val),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          if (notesController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter observation notes.')),
                            );
                            return;
                          }

                          final newObs = ChildObservationModel(
                            id: 'obs_${DateTime.now().millisecondsSinceEpoch}',
                            studentId: selectedStudent.id,
                            studentName: selectedStudent.name,
                            studentAvatar: selectedStudent.avatarEmoji,
                            date: DateTime.now(),
                            domain: selectedDomain,
                            observationNotes: notesController.text.trim(),
                            aiSuggestedSummary: aiSummaryController.text.trim().isNotEmpty
                                ? aiSummaryController.text.trim()
                                : 'Demonstrated steady developmental growth in $selectedDomain.',
                            isParentVisible: isParentVisible,
                            tags: [selectedDomain.split(' ').first, 'Observation'],
                          );

                          repo.addObservation(newObs);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Observation recorded for ${selectedStudent.name}.'),
                              backgroundColor: AppColors.mintGreenDark,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.skyBlueDark,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text('Save Observation', style: TeacherTextStyles.button()),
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

  @override
  Widget build(BuildContext context) {
    final observations = repo.observations;

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Child Observations',
          style: TeacherTextStyles.cardTitle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        automaticallyImplyLeading: widget.showAppBarBackButton,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.skyBlueDark),
            tooltip: 'Record Observation',
            onPressed: () => _showAddObservationSheet(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: observations.length,
          itemBuilder: (ctx, index) {
            final obs = observations[index];
            final dateStr = DateFormat('MMM d, y • h:mm a').format(obs.date);

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder, width: 1.1),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x08273449),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Student Avatar, Name, and Visibility Pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.backgroundCream,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(obs.studentAvatar, style: const TextStyle(fontSize: 22)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(obs.studentName, style: TeacherTextStyles.cardTitle(fontSize: 15)),
                              Text(dateStr, style: TeacherTextStyles.caption(fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: obs.isParentVisible ? AppColors.mintGreenLight : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: obs.isParentVisible ? AppColors.secondaryMintGreen : const Color(0xFFCBD5E1),
                          ),
                        ),
                        child: Text(
                          obs.isParentVisible ? '👁️ Parent Visible' : '🔒 Teacher Private',
                          style: TeacherTextStyles.caption(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: obs.isParentVisible ? AppColors.mintGreenDark : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Domain Tag
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.lavenderLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      obs.domain,
                      style: TeacherTextStyles.caption(
                        color: AppColors.lavenderDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Observation Notes
                  Text(
                    obs.observationNotes,
                    style: TeacherTextStyles.bodyText(fontSize: 13.5, height: 1.4),
                  ),

                  const SizedBox(height: 10),

                  // AI Summary Card
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF8FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.lavender.withValues(alpha: 0.6)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.auto_awesome, size: 14, color: AppColors.lavenderDark),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            obs.aiSuggestedSummary,
                            style: TeacherTextStyles.caption(
                              fontSize: 12,
                              color: AppColors.lavenderDark,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddObservationSheet(),
        backgroundColor: AppColors.skyBlueDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text('New Observation', style: TeacherTextStyles.button(fontSize: 14)),
      ),
    );
  }
}
