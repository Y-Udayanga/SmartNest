import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/child_model.dart';
import '../../data/parent_module_environment.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class ChildSwitcherSheet extends StatelessWidget {
  final String selectedChildId;
  final ValueChanged<String> onSelect;
  final List<ChildModel>? children;

  const ChildSwitcherSheet({
    super.key,
    required this.selectedChildId,
    required this.onSelect,
    this.children,
  });

  static void show(
    BuildContext context, {
    required String selectedChildId,
    required ValueChanged<String> onSelect,
    List<ChildModel>? children,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ChildSwitcherSheet(
        selectedChildId: selectedChildId,
        onSelect: onSelect,
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final children =
        this.children ??
        ParentModuleEnvironment.instance.demoCatalog?.children ??
        const <ChildModel>[];

    return Container(
      decoration:  BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Switch Child Profile',
                style: AppTextStyles.sectionHeading(),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: context.palette.skyTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${children.length} Enrolled',
                  style: AppTextStyles.badge(color: AppColors.skyBlueDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Select which child dashboard you would like to view.',
            style: AppTextStyles.caption(),
          ),
          const SizedBox(height: 18),
          ...children.map((child) {
            final isSelected = child.id == selectedChildId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  onSelect(child.id);
                  Navigator.pop(context);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (context.palette.isDark
                            ? AppColors.primarySkyBlue.withValues(alpha: 0.2)
                            : context.palette.skyTint)
                        : (context.palette.isDark
                            ? context.palette.background
                            : Colors.white),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.skyBlueDark
                          : context.palette.border,
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isSelected
                            ? AppColors.skyBlueDark.withValues(alpha: 0.12)
                            : Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isSelected
                                ? [
                                    AppColors.primarySkyBlue,
                                    AppColors.secondaryMintGreen,
                                  ]
                                : [
                                    context.palette.border.withValues(alpha: 0.5),
                                    context.palette.border,
                                  ],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            child.avatarEmoji,
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  child.name,
                                  style: AppTextStyles.cardTitle(
                                    color: isSelected
                                        ? context.palette.sky
                                        : context.palette.textPrimary,
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: context.palette.sky,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${child.className} • ${child.age} yrs • Teacher: ${child.teacherName}',
                              style: AppTextStyles.caption(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
