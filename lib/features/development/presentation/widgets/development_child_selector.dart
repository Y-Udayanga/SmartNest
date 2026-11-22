import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../data/models/child_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Interactive modal sheet to switch between child profiles with smooth animations.
class DevelopmentChildSelectorSheet extends StatelessWidget {
  final List<ChildModel> children;
  final String selectedChildId;
  final ValueChanged<String> onChildSelected;

  const DevelopmentChildSelectorSheet({
    super.key,
    required this.children,
    required this.selectedChildId,
    required this.onChildSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required List<ChildModel> children,
    required String selectedChildId,
    required ValueChanged<String> onChildSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DevelopmentChildSelectorSheet(
        children: children,
        selectedChildId: selectedChildId,
        onChildSelected: onChildSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1E273449),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: context.palette.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Child Profile',
                          style: AppTextStyles.sectionHeading(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'View learning progress & milestones',
                          style: AppTextStyles.caption(
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.mintTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${children.length} Children',
                      style: AppTextStyles.caption(
                        color: SmartNestPalette.active.accentFor(
                          AppColors.mintGreenDark,
                        ),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Children List
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: children.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final child = children[index];
                  final isSelected = child.id == selectedChildId;

                  return InkWell(
                    key: Key('child_option_${child.id}'),
                    onTap: () {
                      onChildSelected(child.id);
                      Navigator.pop(context);
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? context.palette.skyTint
                            : context.palette.background.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.skyBlueDark
                              : context.palette.border,
                          width: isSelected ? 1.8 : 1.0,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppColors.primarySkyBlue.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          ChildAvatar(emoji: child.avatarEmoji, radius: 24),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        child.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.cardTitle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '(${child.age} yrs)',
                                      style: AppTextStyles.caption(
                                        color: context.palette.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${child.className} • Teacher: ${child.teacherName}',
                                  style: AppTextStyles.caption(
                                    color: context.palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: SmartNestPalette.active.accentFor(
                                  AppColors.skyBlueDark,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 14,
                              ),
                            )
                          else
                            Icon(
                              Icons.chevron_right_rounded,
                              color: context.palette.textMuted,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
