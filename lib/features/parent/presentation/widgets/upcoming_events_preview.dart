import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/models/event_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class UpcomingEventsPreview extends StatelessWidget {
  final List<PreschoolEvent> events;
  final VoidCallback onViewCalendar;

  const UpcomingEventsPreview({
    super.key,
    required this.events,
    required this.onViewCalendar,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: events.take(2).map((event) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CustomCard(
            padding: const EdgeInsets.all(16),
            onTap: () => _showEventDetailsModal(context, event),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date square
                Container(
                  width: 50,
                  height: 56,
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.skyTint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primarySkyBlue.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('MMM').format(event.dateTime).toUpperCase(),
                        style: AppTextStyles.dashboardLabel(
                          color: AppColors.skyBlueDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${event.dateTime.day}',
                        style: AppTextStyles.dataLabel(
                          color: SmartNestPalette.active.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                // Event information
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              event.title,
                              style: AppTextStyles.cardTitle(
                                color: SmartNestPalette.active.textPrimary,
                              ).copyWith(fontSize: 15),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (event.parentRsvpStatus != null) ...[
                            const SizedBox(width: 6),
                            StatusPill(
                              label:
                                  event.parentRsvpStatus!.contains('Attending')
                                  ? 'Attending'
                                  : 'RSVP',
                              backgroundColor:
                                  event.parentRsvpStatus!.contains('Attending')
                                  ? SmartNestPalette.active.mintTint
                                  : SmartNestPalette.active.peachTint,
                              textColor:
                                  event.parentRsvpStatus!.contains('Attending')
                                  ? AppColors.mintGreenDark
                                  : AppColors.peachDark,
                              fontSize: 10,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                           Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: SmartNestPalette.active.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              event.timeString,
                              style: AppTextStyles.caption(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                           Icon(
                            Icons.place_outlined,
                            size: 13,
                            color: SmartNestPalette.active.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              event.location,
                              style: AppTextStyles.caption(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showEventDetailsModal(BuildContext context, PreschoolEvent event) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration:  BoxDecoration(
          color: SmartNestPalette.active.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              event.title,
              style: AppTextStyles.cardTitle().copyWith(fontSize: 19),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                StatusPill(
                  label: event.category,
                  backgroundColor: SmartNestPalette.active.skyTint,
                  textColor: AppColors.skyBlueDark,
                ),
                const SizedBox(width: 8),
                if (event.parentRsvpStatus != null)
                  StatusPill(
                    label: event.parentRsvpStatus!,
                    backgroundColor: SmartNestPalette.active.mintTint,
                    textColor: AppColors.mintGreenDark,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(event.description, style: AppTextStyles.body()),
            const SizedBox(height: 16),
            _infoRow('When', event.timeString),
            _infoRow('Location', event.location),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      side:  BorderSide(color: SmartNestPalette.active.border),
                    ),
                    child: Text(
                      'Close',
                      style: AppTextStyles.button(color: SmartNestPalette.active.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: SmartNestPalette.active.textPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          content: Text(
                            'Event added to family reminders!',
                            style: AppTextStyles.caption(color: Colors.white),
                          ),
                        ),
                      );
                    },
                    child: Text('Add Reminder'.tr()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: AppTextStyles.caption().copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body(color: SmartNestPalette.active.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
