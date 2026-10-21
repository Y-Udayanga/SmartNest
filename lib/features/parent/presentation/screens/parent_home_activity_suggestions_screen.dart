import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/mock/mock_parent_data.dart';

class ParentHomeActivitySuggestionsScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const ParentHomeActivitySuggestionsScreen({
    super.key,
    this.showAppBarBackButton = true,
  });

  @override
  State<ParentHomeActivitySuggestionsScreen> createState() =>
      _ParentHomeActivitySuggestionsScreenState();
}

class _ParentHomeActivitySuggestionsScreenState
    extends State<ParentHomeActivitySuggestionsScreen> {
  final Set<String> _completedIds = {};

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final activities = repo.homeActivities;

    return Scaffold(
      appBar: AppBar(
        title: Text('Home Activities', style: AppTextStyles.cardTitle().copyWith(fontSize: 20)),
        centerTitle: true,
        leading: widget.showAppBarBackButton
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomCard(
                padding: const EdgeInsets.all(20),
                gradient: const LinearGradient(
                  colors: [AppColors.lavenderLight, AppColors.skyBlueLight],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AiBadge(label: 'SmartNest AI Home Learning (Simulated)'),
                    const SizedBox(height: 12),
                    Text(
                      'Preschool-Aligned Home Play',
                      style: AppTextStyles.cardTitle().copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Fun, simple 15-20 min micro-activities to reinforce what Amaya explores in preschool.',
                      style: AppTextStyles.caption(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Recommended for This Week', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              ...activities.map((act) {
                final isDone = _completedIds.contains(act.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: CustomCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusPill(
                              label: act.category,
                              backgroundColor: AppColors.peachLight,
                              textColor: AppColors.peachDark,
                            ),
                            const Spacer(),
                            StatusPill(
                              label: act.timeToComplete,
                              backgroundColor: AppColors.backgroundCream,
                              textColor: AppColors.textSecondary,
                              icon: Icons.timer_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(act.title, style: AppTextStyles.cardTitle()),
                        const SizedBox(height: 6),
                        Text(act.description, style: AppTextStyles.body(color: AppColors.textSecondary)),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.mintGreenLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.secondaryMintGreen),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.star_rounded, color: AppColors.mintGreenDark, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Developmental Benefit: ${act.developmentalBenefit}',
                                  style: AppTextStyles.caption(color: AppColors.primaryText),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    if (isDone) {
                                      _completedIds.remove(act.id);
                                    } else {
                                      _completedIds.add(act.id);
                                    }
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      backgroundColor: AppColors.primaryText,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      content: Text(
                                        isDone
                                            ? 'Marked as uncompleted'
                                            : 'Celebrations! Activity logged as completed 🎉',
                                        style: AppTextStyles.caption(color: Colors.white),
                                      ),
                                    ),
                                  );
                                },
                                icon: Icon(
                                  isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                  color: isDone ? AppColors.success : AppColors.skyBlueDark,
                                  size: 18,
                                ),
                                label: Text(
                                  isDone ? 'Completed' : 'Mark Completed',
                                  style: AppTextStyles.button(
                                    color: isDone ? AppColors.success : AppColors.skyBlueDark,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: isDone ? AppColors.success : AppColors.skyBlueDark,
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
