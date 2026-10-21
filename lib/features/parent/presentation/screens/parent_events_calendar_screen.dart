import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/mock/mock_parent_data.dart';

class ParentEventsCalendarScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const ParentEventsCalendarScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<ParentEventsCalendarScreen> createState() => _ParentEventsCalendarScreenState();
}

class _ParentEventsCalendarScreenState extends State<ParentEventsCalendarScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final events = repo.upcomingEvents;

    return Scaffold(
      appBar: AppBar(
        title: Text('Events & Calendar', style: AppTextStyles.cardTitle().copyWith(fontSize: 20)),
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
              // Calendar strip simulation
              CustomCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('October 2026', style: AppTextStyles.cardTitle()),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left_rounded),
                              onPressed: () {},
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right_rounded),
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(7, (index) {
                        final dayDate = DateTime.now().add(Duration(days: index - 2));
                        final isSelected = dayDate.day == _selectedDate.day;
                        const dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedDate = dayDate;
                            });
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.skyBlueDark : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  dayNames[dayDate.weekday - 1],
                                  style: AppTextStyles.caption(
                                    color: isSelected ? Colors.white : AppColors.textSecondary,
                                  ).copyWith(fontSize: 11),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${dayDate.day}',
                                  style: AppTextStyles.cardTitle(
                                    color: isSelected ? Colors.white : AppColors.primaryText,
                                  ).copyWith(fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Upcoming Celebrations & Events', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              ...events.map((event) {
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
                              label: event.category,
                              backgroundColor: AppColors.skyBlueLight,
                              textColor: AppColors.skyBlueDark,
                            ),
                            const Spacer(),
                            if (event.parentRsvpStatus != null)
                              StatusPill(
                                label: event.parentRsvpStatus!,
                                backgroundColor: AppColors.mintGreenLight,
                                textColor: AppColors.mintGreenDark,
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(event.title, style: AppTextStyles.cardTitle()),
                        const SizedBox(height: 6),
                        Text(event.description, style: AppTextStyles.body(color: AppColors.textSecondary)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.access_time_rounded, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Text(event.timeString, style: AppTextStyles.caption()),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Text(event.location, style: AppTextStyles.caption()),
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
