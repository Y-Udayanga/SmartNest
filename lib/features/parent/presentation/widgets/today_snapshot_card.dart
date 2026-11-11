import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../session/parent_child_selection.dart';
import '../screens/child_attendance_history_screen.dart';

class TodaySnapshotCard extends StatelessWidget {
  final ChildModel child;
  final VoidCallback onChildChanged;

  const TodaySnapshotCard({
    super.key,
    required this.child,
    required this.onChildChanged,
  });

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final demoChild = ParentChildSelection.isDemoCatalogChild(child.id);
    final attendanceRate = demoChild
        ? repo.attendanceRatePercentage.toStringAsFixed(0)
        : null;

    return CustomCard(
      padding: const EdgeInsets.all(20),
      gradient: const LinearGradient(
        colors: [Color(0xFFE9F4FF), Color(0xFFF3FFF7), Color(0xFFFFF9F2)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: AppColors.primarySkyBlue.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Child Identity Row with switch button
          Row(
            children: [
              ChildAvatar(
                emoji: child.avatarEmoji,
                radius: 28,
                isPresent: true,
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
                              color: AppColors.primaryText,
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
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Switch',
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
                      '${child.age} yrs • ${child.className} • Teacher: ${child.teacherName}',
                      style: AppTextStyles.caption(color: AppColors.primaryText)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      child.nurseryName,
                      style: AppTextStyles.caption(
                        color: AppColors.textSecondary,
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
                color: Colors.white,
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
                    decoration: const BoxDecoration(
                      color: AppColors.mintGreenLight,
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
                              demoChild ? 'Present Today' : 'Attendance',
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
                              demoChild ? '36.6 °C Normal' : 'Nursery record',
                              style: AppTextStyles.caption(
                                color: AppColors.textSecondary,
                              ).copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                        Text(
                          demoChild ? repo.currentAttendanceStatus : 'Opens when the nursery publishes today\'s record.',
                          style: AppTextStyles.caption(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: AppColors.textMuted,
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
                  value: demoChild ? 'Cheerful ☀️' : '—',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.calendar_month_rounded,
                  iconColor: AppColors.skyBlueDark,
                  iconBg: AppColors.primarySkyBlue.withValues(alpha: 0.4),
                  label: 'Attendance',
                  value: attendanceRate == null ? '—' : '$attendanceRate% Rate',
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
                  iconBg: AppColors.skyBlueLight,
                  label: 'Hydration',
                  value: demoChild ? '710 ml' : '—',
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, size: 16, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTextStyles.caption(color: AppColors.textSecondary)
                  .copyWith(fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTextStyles.dashboardLabel(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _showAttendanceDetailsModal(BuildContext context) {
    final demoChild = ParentChildSelection.isDemoCatalogChild(child.id);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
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
                  color: AppColors.cardBorder,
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
            _infoRow(
              'Status',
              demoChild ? 'Present (On Time)' : 'Not published',
            ),
            _infoRow('Check-in Time', demoChild ? '08:15 AM' : 'Not published'),
            _infoRow(
              'Morning Temperature',
              demoChild ? '36.6 °C (Normal)' : 'Not published',
            ),
            _infoRow(
              'Checked In By',
              demoChild ? 'Mrs. Perera (Mother)' : child.parentName,
            ),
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
