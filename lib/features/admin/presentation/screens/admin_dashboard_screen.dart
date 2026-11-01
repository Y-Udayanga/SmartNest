import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../../auth/presentation/screens/user_profile_screen.dart';
import '../../../auth/services/role_navigation_service.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/admin_section_header.dart';
import '../widgets/dashboard_summary_card.dart';
import 'fee_management_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const AdminDashboardScreen({super.key, this.onNavigateTab});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final repo = AdminRepository.instance;
  int _selectedAiInsightIndex = 0;

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepoChanged);
    MockAuthRepository.instance.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoChanged);
    MockAuthRepository.instance.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = MockAuthRepository.instance.currentUser ?? MockAuthRepository.demoAdmin;
    final aiInsights = repo.getAiInsights();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. WELCOME & NURSERY HERO BANNER
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF6ED), Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.cardBorder),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: AppColors.peachLight,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentPeach.withValues(alpha: 0.6),
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        user.avatarEmoji.isNotEmpty ? user.avatarEmoji : '👩‍💼',
                        style: const TextStyle(fontSize: 30),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.peachLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Administrator Access',
                              style: AdminTextStyles.badge(
                                color: AppColors.peachDark,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Welcome, ${user.fullName}',
                            style: AdminTextStyles.welcomeHeading(fontSize: 20),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            repo.nursery.name,
                            style: AdminTextStyles.caption(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: AppColors.cardBorder),
                const SizedBox(height: 14),
                // Quick Admin Profile & Return to Login Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('admin_view_profile_button'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.peachDark,
                          side: const BorderSide(color: AppColors.peachDark, width: 1.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const UserProfileScreen(initialRole: UserRole.admin),
                            ),
                          );
                        },
                        icon: const Icon(Icons.person_outline_rounded, size: 18),
                        label: Text(
                          'View & Edit Profile',
                          style: AdminTextStyles.button(color: AppColors.peachDark, fontSize: 13),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () async {
                          await MockAuthRepository.instance.logout();
                          if (context.mounted) {
                            RoleNavigationService.navigateToLogin(context);
                          }
                        },
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: Text(
                          'Return to Login',
                          style: AdminTextStyles.bodyMedium(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 2. DASHBOARD KPI METRICS
          AdminSectionHeader(
            title: 'Nursery Operations Overview',
            subtitle: 'Real-time sync across classrooms, roster, and billing',
          ),
          const SizedBox(height: 8),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.05,
            children: [
              DashboardSummaryCard(
                title: 'Enrolled Students',
                value: '${repo.totalStudentsCount}',
                subtitle: '${repo.activeStudentsCount} Active • ${repo.pendingStudentsCount} Pending',
                badgeText: 'Active',
                badgeColor: AppColors.mintGreenDark,
                icon: Icons.groups_rounded,
                iconColor: AppColors.skyBlueDark,
                accentBackground: AppColors.skyBlueLight,
                onTap: () => widget.onNavigateTab?.call(1),
              ),
              DashboardSummaryCard(
                title: 'Teaching Staff',
                value: '${repo.totalStaffCount}',
                subtitle: '${repo.activeStaffCount} Active • Ratio ${repo.staffToChildRatio}',
                badgeText: 'Compliant',
                badgeColor: AppColors.mintGreenDark,
                icon: Icons.badge_rounded,
                iconColor: AppColors.mintGreenDark,
                accentBackground: AppColors.mintGreenLight,
                onTap: () => widget.onNavigateTab?.call(2),
              ),
              DashboardSummaryCard(
                title: 'Classroom Saturation',
                value: '${repo.overallOccupancyPercentage.toStringAsFixed(0)}%',
                subtitle: '${repo.totalEnrolledInClassrooms} / ${repo.totalCapacity} Total Seats',
                badgeText: '${repo.totalClassroomsCount} Rooms',
                badgeColor: AppColors.yellowDark,
                icon: Icons.meeting_room_rounded,
                iconColor: AppColors.yellowDark,
                accentBackground: AppColors.yellowLight,
                onTap: () => widget.onNavigateTab?.call(3),
              ),
              DashboardSummaryCard(
                title: 'Fee Collections',
                value: 'Rs. ${(repo.totalCollectedAmount / 1000).toStringAsFixed(0)}k',
                subtitle: '${repo.collectionRatePercentage.toStringAsFixed(0)}% • ${repo.overdueInvoicesCount} Overdue',
                badgeText: 'Finance',
                badgeColor: AppColors.lavenderDark,
                icon: Icons.payments_rounded,
                iconColor: AppColors.lavenderDark,
                accentBackground: AppColors.lavenderLight,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const FeeManagementScreen(showBackButton: true),
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 3. AI-INSPIRED DEMO INSIGHT CARD
          if (aiInsights.isNotEmpty) ...[
            AdminSectionHeader(
              title: 'AI Operational Insights',
              subtitle: 'Simulated analytics & capacity forecasts',
              actionLabel: '${_selectedAiInsightIndex + 1} of ${aiInsights.length}',
              onAction: () {
                setState(() {
                  _selectedAiInsightIndex =
                      (_selectedAiInsightIndex + 1) % aiInsights.length;
                });
              },
            ),
            const SizedBox(height: 8),
            _buildAiInsightCard(aiInsights[_selectedAiInsightIndex]),
            const SizedBox(height: 24),
          ],

          // 4. QUICK ADMINISTRATIVE ACTION GRID
          AdminSectionHeader(
            title: 'Administrative Quick Actions',
            subtitle: 'Immediate management and record registration',
          ),
          const SizedBox(height: 8),
          _buildQuickActionGrid(context),

          const SizedBox(height: 24),

          // 5. CLASSROOM CAPACITY SNAPSHOT
          AdminSectionHeader(
            title: 'Classroom Capacity Tracking',
            subtitle: 'Live seat allocations and teacher assignments',
            actionLabel: 'Manage All',
            onAction: () => widget.onNavigateTab?.call(3),
          ),
          const SizedBox(height: 8),
          ...repo.classrooms.map((cls) {
            final enrolled = repo.getStudentCountInClassroom(cls.id);
            final ratio = cls.capacity > 0 ? (enrolled / cls.capacity).clamp(0.0, 1.0) : 0.0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(cls.emoji, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          cls.name,
                          style: AdminTextStyles.cardTitle(fontSize: 15),
                        ),
                      ),
                      Text(
                        '$enrolled / ${cls.capacity} Enrolled',
                        style: AdminTextStyles.bodyMedium(fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: ratio,
                      backgroundColor: const Color(0xFFF0F3F7),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        ratio >= 0.95
                            ? AppColors.error
                            : ratio >= 0.8
                                ? AppColors.yellowDark
                                : AppColors.mintGreenDark,
                      ),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 24),

          // 6. RECENT ADMINISTRATIVE AUDIT LOG
          AdminSectionHeader(
            title: 'Recent Activity & Audit Log',
            subtitle: 'Session operations and updates',
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: repo.auditLogs.take(5).length,
              separatorBuilder: (_, _) => const Divider(height: 16, color: AppColors.cardBorder),
              itemBuilder: (ctx, i) {
                final log = repo.auditLogs[i];
                return Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.skyBlueLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.skyBlueDark,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.action,
                            style: AdminTextStyles.bodyMedium(fontSize: 13.5),
                          ),
                          Text(
                            '${log.targetType}: ${log.targetName}',
                            style: AdminTextStyles.caption(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      log.formattedTime,
                      style: AdminTextStyles.caption(fontSize: 11.5),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildAiInsightCard(AdminAiInsight insight) {
    Color badgeColor;
    if (insight.urgency == 'High') {
      badgeColor = AppColors.error;
    } else if (insight.urgency == 'Moderate') {
      badgeColor = AppColors.yellowDark;
    } else {
      badgeColor = AppColors.skyBlueDark;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDDE3FF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F273449),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EBFF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.auto_awesome, size: 14, color: AppColors.lavenderDark),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'AI Simulated Insight',
                          style: AdminTextStyles.badge(color: AppColors.lavenderDark, fontSize: 11.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  insight.urgency,
                  style: AdminTextStyles.badge(color: badgeColor, fontSize: 10.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            insight.title,
            style: AdminTextStyles.cardTitle(fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            insight.summary,
            style: AdminTextStyles.body(color: AppColors.textSecondary, fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.lightbulb_outline, size: 16, color: AppColors.yellowDark),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  insight.recommendedAction,
                  style: AdminTextStyles.caption(
                    color: AppColors.yellowDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionGrid(BuildContext context) {
    final actions = [
      _QuickActionItem(
        label: 'Student\nRegistration',
        icon: Icons.person_add_alt_1_rounded,
        color: AppColors.skyBlueDark,
        bgColor: AppColors.skyBlueLight,
        onTap: () => widget.onNavigateTab?.call(1),
      ),
      _QuickActionItem(
        label: 'Staff\nDirectory',
        icon: Icons.badge_rounded,
        color: AppColors.mintGreenDark,
        bgColor: AppColors.mintGreenLight,
        onTap: () => widget.onNavigateTab?.call(2),
      ),
      _QuickActionItem(
        label: 'Classroom\nSetup',
        icon: Icons.meeting_room_rounded,
        color: AppColors.peachDark,
        bgColor: AppColors.peachLight,
        onTap: () => widget.onNavigateTab?.call(3),
      ),
      _QuickActionItem(
        label: 'Fee\nManagement',
        icon: Icons.receipt_long_rounded,
        color: AppColors.yellowDark,
        bgColor: AppColors.yellowLight,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const FeeManagementScreen(showBackButton: true),
            ),
          );
        },
      ),
      _QuickActionItem(
        label: 'Reports &\nAnalytics',
        icon: Icons.analytics_rounded,
        color: AppColors.lavenderDark,
        bgColor: AppColors.lavenderLight,
        onTap: () => widget.onNavigateTab?.call(4),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: actions.map((item) {
          return Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: item.onTap,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 104,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.cardBorder),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: item.bgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(item.icon, color: item.color, size: 22),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.label,
                        textAlign: TextAlign.center,
                        style: AdminTextStyles.badge(
                          color: AppColors.primaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _QuickActionItem {
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });
}
