import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class TeacherNoteCard extends StatefulWidget {
  final String teacherName;
  final String className;
  final String note;

  const TeacherNoteCard({
    super.key,
    required this.teacherName,
    required this.className,
    required this.note,
  });

  @override
  State<TeacherNoteCard> createState() => _TeacherNoteCardState();
}

class _TeacherNoteCardState extends State<TeacherNoteCard> {
  String? _selectedReaction;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      gradient: context.palette.isDark
          ? null
          : const LinearGradient(
              colors: [Color(0xFFFFF9EE), Color(0xFFFFF5EB), Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
      borderColor: context.palette.isDark
          ? context.palette.border
          : AppColors.accentPeach.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Teacher header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.accentPeach, AppColors.softYellow],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('👩‍🏫', style: TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.teacherName,
                          style: AppTextStyles.cardTitle(
                            color: context.palette.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.peachTint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Class Teacher'.tr(context),
                            style: AppTextStyles.badge(
                              color: AppColors.peachDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.className} • Today, 01:45 PM',
                      style: AppTextStyles.caption(color: context.palette.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Message container
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.palette.border),
            ),
            child: Text(
              widget.note.tr(context),
              style: AppTextStyles.body(color: context.palette.textPrimary)
                  .copyWith(height: 1.5),
            ),
          ),

          const SizedBox(height: 12),

          // Quick Parent Reactions
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                'Send appreciation:'.tr(context),
                style: AppTextStyles.dashboardLabel(
                  color: context.palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              _buildReactionButton('❤️', 'Loved it'.tr(context)),
              _buildReactionButton('👏', 'Thank you'.tr(context)),
              _buildReactionButton('🌸', 'Warm wishes'.tr(context)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReactionButton(String emoji, String tooltip) {
    final isSelected = _selectedReaction == emoji;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        setState(() {
          _selectedReaction = isSelected ? null : emoji;
        });
        if (!isSelected) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: context.palette.textPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              content: Text(
                'Sent $emoji appreciation reaction to ${widget.teacherName}!',
                style: AppTextStyles.caption(color: Colors.white),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? context.palette.peachTint
              : (context.palette.isDark ? context.palette.card : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.peachDark : context.palette.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(emoji, style: TextStyle(fontSize: isSelected ? 17 : 15)),
      ),
    );
  }
}
