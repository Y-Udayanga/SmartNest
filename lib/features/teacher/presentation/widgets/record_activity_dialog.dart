import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/child_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class RecordActivityDialog extends StatefulWidget {
  final ChildModel student;

  const RecordActivityDialog({
    super.key,
    required this.student,
  });

  static void show(BuildContext context, ChildModel student) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RecordActivityDialog(student: student),
    );
  }

  @override
  State<RecordActivityDialog> createState() => _RecordActivityDialogState();
}

class _RecordActivityDialogState extends State<RecordActivityDialog> {
  final repo = MockTeacherRepository.instance;
  String _selectedActivity = 'Art & Painting';
  String _selectedMood = 'Happy';
  String _selectedEngagement = 'Full Participation';
  final _notesController = TextEditingController();

  final List<String> _activities = [
    'Art & Painting',
    'Morning Circle',
    'Phonics Discovery',
    'Outdoor Play',
    'Snack & Nutrition',
    'Story Time',
    'Sensory Sandbox',
  ];

  final List<Map<String, String>> _moods = [
    {'label': 'Happy', 'emoji': '😊'},
    {'label': 'Calm', 'emoji': '😌'},
    {'label': 'Excited', 'emoji': '🤩'},
    {'label': 'Cooperative', 'emoji': '🤝'},
    {'label': 'Tired', 'emoji': '🥱'},
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;

    return Container(
      decoration:  BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header with Student Avatar
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.palette.peachTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(s.avatarEmoji, style: const TextStyle(fontSize: 26)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Record Activity Participation'.tr(),
                        style: TeacherTextStyles.sectionHeading(fontSize: 17),
                      ),
                      Text(
                        '${s.name} • ${s.studentDisplayId}',
                        style: TeacherTextStyles.caption(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),
             Divider(height: 1, color: context.palette.border),
            const SizedBox(height: 16),

            // Select Activity
            Text('Classroom Activity', style: TeacherTextStyles.formLabel()),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: context.palette.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.palette.border),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedActivity,
                  isExpanded: true,
                  items: _activities.map((act) {
                    return DropdownMenuItem(
                      value: act,
                      child: Text(act, style: TeacherTextStyles.bodyText()),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedActivity = val);
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Select Mood
            Text('Observed Mood & Demeanor', style: TeacherTextStyles.formLabel()),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _moods.map((m) {
                final isSel = _selectedMood == m['label'];
                return ChoiceChip(
                  label: Text('${m['emoji']} ${m['label']}'),
                  selected: isSel,
                  onSelected: (_) => setState(() => _selectedMood = m['label']!),
                  selectedColor: context.palette.peachTint,
                  labelStyle: TeacherTextStyles.caption(
                    color: isSel ? AppColors.peachDark : context.palette.textPrimary,
                    fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: isSel ? AppColors.peachDark : context.palette.border,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Select Engagement
            Text('Engagement Level', style: TeacherTextStyles.formLabel()),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                'Full Participation',
                'Cooperative & Focused',
                'Developing Curiosity',
                'Needed Gentle Encouragement',
              ].map((eng) {
                final isSel = _selectedEngagement == eng;
                return ChoiceChip(
                  label: Text(eng),
                  selected: isSel,
                  onSelected: (_) => setState(() => _selectedEngagement = eng),
                  selectedColor: context.palette.skyTint,
                  labelStyle: TeacherTextStyles.caption(
                    color: isSel ? AppColors.skyBlueDark : context.palette.textPrimary,
                    fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: isSel ? AppColors.skyBlueDark : context.palette.border,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Teacher Note
            Text('Participation Notes', style: TeacherTextStyles.formLabel()),
            const SizedBox(height: 6),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'e.g. Demonstrated great focus with watercolors and shared brushes kindly.',
                filled: true,
                fillColor: context.palette.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:  BorderSide(color: context.palette.border),
                ),
              ),
            ),

            const SizedBox(height: 22),

            // Save Action
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  repo.recordActivityParticipation(
                    s.id,
                    title: _selectedActivity,
                    mood: _selectedMood,
                    notes: _notesController.text.trim().isNotEmpty
                        ? _notesController.text.trim()
                        : 'Engaged cooperatively during $_selectedActivity.',
                  );

                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Logged "$_selectedActivity" for ${s.name}.',
                        style: TeacherTextStyles.caption(color: Colors.white),
                      ),
                      backgroundColor: AppColors.mintGreenDark,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text('Save Activity Log', style: TeacherTextStyles.button()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.skyBlueDark,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
