import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';
import '../../data/parent_module_environment.dart';
import '../session/parent_child_selection.dart';
import '../screens/child_attendance_history_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class TodaySnapshotCard extends StatelessWidget {
  final ChildModel child;
  final VoidCallback onChildChanged;
  final bool useLiveSummaries;
  final AttendanceRecord? liveAttendance;

  const TodaySnapshotCard({
    super.key,
    required this.child,
    required this.onChildChanged,
    this.useLiveSummaries = false,
    this.liveAttendance,
  });

  @override
  Widget build(BuildContext context) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    final demoChild = ParentChildSelection.isDemoCatalogChild(child.id);
    final live = useLiveSummaries;
    final record = liveAttendance;
    final attendanceRate = !live && demoChild && demo != null
        ? demo.attendanceRatePercentage.toStringAsFixed(0)
        : null;
    final bannerTitle = !live
        ? (demoChild ? 'Present Today' : 'Attendance')
        : (record == null ? 'Attendance' : record.statusLabel);
    final bannerDetail = !live
        ? (demoChild && demo != null
              ? demo.currentAttendanceStatus
              : 'Opens when the nursery publishes today\'s record.')
        : (record == null
              ? 'Not recorded today'
              : (record.checkInTime == null || record.checkInTime!.isEmpty
                    ? 'No check-in time recorded'
                    : 'Checked in at ${record.checkInTime}'));
    final temperature = record?.morningTemperatureCelsius;
    final bannerTemperature = !live
        ? (demoChild ? '36.6 °C Normal' : 'Nursery record')
        : (temperature == null
              ? 'Not recorded'
              : '${temperature.toStringAsFixed(1)} °C');

    return CustomCard(
      padding: const EdgeInsets.all(20),
      gradient: context.palette.isDark
          ? null
          : const LinearGradient(
              colors: [Color(0xFFE9F4FF), Color(0xFFF3FFF7), Color(0xFFFFF9F2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
      borderColor: context.palette.isDark
          ? context.palette.border
          : AppColors.primarySkyBlue.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Child Identity Row with switch button
          Row(
            children: [
              ChildAvatar(
                emoji: child.avatarEmoji,
                radius: 28,
                isPresent: live
                    ? record != null &&
                          (record.status == AttendanceStatus.present ||
                              record.status == AttendanceStatus.lateArrival)
                    : true,
                onTap: () {
                  ParentChildSelection.openSwitcher(
                    context,
                    onChanged: onChildChanged,
                  );
                },
              ),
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
                            style: AppTextStyles.cardTitle(
                              color: context.palette.textPrimary,
                            ).copyWith(fontSize: 19),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () {
                            ParentChildSelection.openSwitcher(
                              context,
                              onChanged: onChildChanged,
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Switch'.tr(context),
                                  style: AppTextStyles.dashboardLabel(
                                    color: AppColors.skyBlueDark,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 14,
                                  color: AppColors.skyBlueDark,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ('${child.age} yrs • ${child.className} • Teacher: ${child.teacherName}').tr(context),
                      style: AppTextStyles.caption(color: context.palette.textSecondary)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      child.nurseryName.tr(context),
                      style: AppTextStyles.caption(
                        color: context.palette.textMuted,
                      ).copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Attendance Status Banner
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showAttendanceDetailsModal(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: SmartNestPalette.active.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.secondaryMintGreen,
                  width: 1.2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x08273449),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration:  BoxDecoration(
                      color: SmartNestPalette.active.mintTint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.how_to_reg_rounded,
                      color: AppColors.mintGreenDark,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              bannerTitle.tr(context),
                              key: const Key('parent_attendance_banner_title'),
                              style: AppTextStyles.dashboardLabel(
                                color: AppColors.mintGreenDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.mintGreenDark,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              bannerTemperature.tr(context),
                              style: AppTextStyles.dataLabel(
                                color: SmartNestPalette.active.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          bannerDetail.tr(context),
                          key: const Key('parent_attendance_banner_detail'),
                          style: AppTextStyles.caption(
                            color: SmartNestPalette.active.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                   Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: SmartNestPalette.active.textMuted,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 3 Metric Pills
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.sentiment_very_satisfied_rounded,
                  iconColor: AppColors.yellowDark,
                  iconBg: AppColors.softYellow.withValues(alpha: 0.4),
                  label: "Today's Mood",
                  value: live ? '—' : (demoChild ? 'Cheerful ☀️' : '—'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.calendar_month_rounded,
                  iconColor: AppColors.skyBlueDark,
                  iconBg: AppColors.primarySkyBlue.withValues(alpha: 0.4),
                  label: 'Attendance',
                  value: live
                      ? (record?.statusLabel ?? '—')
                      : (attendanceRate == null
                            ? '—'
                            : '$attendanceRate% Rate'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChildAttendanceHistoryScreen(
                          showAppBarBackButton: true,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.water_drop_rounded,
                  iconColor: AppColors.skyBlueDark,
                  iconBg: SmartNestPalette.active.skyTint,
                  label: 'Hydration',
                  value: live ? '—' : (demoChild ? '710 ml' : '—'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: SmartNestPalette.active.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SmartNestPalette.active.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06273449),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, size: 16, color: iconColor),
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.tr(),
                  style: AppTextStyles.caption(
                    color: SmartNestPalette.active.textSecondary,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value.tr(),
                  style: AppTextStyles.dataLabel(
                    color: SmartNestPalette.active.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAttendanceDetailsModal(BuildContext context) {
    final demoChild =
        !useLiveSummaries && ParentChildSelection.isDemoCatalogChild(child.id);
    final record = liveAttendance;
    final temperature = record?.morningTemperatureCelsius;
    final status = !useLiveSummaries
        ? (demoChild ? 'Present (On Time)' : 'Not published')
        : (record?.statusLabel ?? 'Not recorded');
    final checkIn = !useLiveSummaries
        ? (demoChild ? '08:15 AM' : 'Not published')
        : (record?.checkInTime?.trim().isNotEmpty == true
              ? record!.checkInTime!
              : 'Not recorded');
    final temperatureText = !useLiveSummaries
        ? (demoChild ? '36.6 °C (Normal)' : 'Not published')
        : (temperature == null
              ? 'Not recorded'
              : '${temperature.toStringAsFixed(1)} °C');
    final checkedInBy = !useLiveSummaries
        ? (demoChild ? 'Mrs. Perera (Mother)' : child.parentName)
        : (record?.checkedInBy ?? 'Not recorded');
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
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
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  color: AppColors.success,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Text(
                  "Today's Check-in Verification",
                  style: AppTextStyles.cardTitle(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _infoRow('Student', child.name),
            _infoRow('Status', status),
            _infoRow('Check-in Time', checkIn),
            _infoRow('Morning Temperature', temperatureText),
            _infoRow('Checked In By', checkedInBy),
            _infoRow('Receiving Teacher', child.teacherName),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close Verification'),
              ),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.caption()),
          Text(value, style: AppTextStyles.dashboardLabel(fontSize: 13)),
        ],
      ),
    );
  }
}
