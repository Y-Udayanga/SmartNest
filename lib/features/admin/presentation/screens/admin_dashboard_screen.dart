import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/widgets/smartnest_brand_widget.dart';
import '../../data/repositories/admin_account_repository.dart';
import '../widgets/admin_scope.dart';
import 'admin_profile_screen.dart';
import '../../data/models/admin_models.dart';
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
  late final repo = AdminScope.repositoryOf(context);
  late final account = AdminScope.accountOf(context);
  int _selectedAiInsightIndex = 0;

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepoChanged);
    account.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoChanged);
    account.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  void _showNotificationSheet(BuildContext context) {
    final alerts = repo.getImportantAlerts();
    showAdminBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Administrative Notifications',
                  style: AdminTextStyles.welcomeHeading(fontSize: 18),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(color: AppColors.cardBorder),
            if (alerts.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'No critical alerts at this time.',
                  style: AdminTextStyles.body(color: AppColors.textSecondary),
                ),
              )
            else
              ...alerts.map(
                (a) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: a.urgency == 'High'
                        ? const Color(0xFFFFECEB)
                        : AppColors.yellowLight,
                    child: Icon(
                      a.urgency == 'High'
                          ? Icons.warning_rounded
                          : Icons.notifications_active_outlined,
                      color: a.urgency == 'High'
                          ? AppColors.error
                          : AppColors.yellowDark,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    a.title,
                    style: AdminTextStyles.cardTitle(fontSize: 14),
                  ),
                  subtitle: Text(
                    a.message,
                    style: AdminTextStyles.caption(fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user =
        account.identity ??
        const AdminIdentity(
          uid: '',
          fullName: 'Nursery Administrator',
          email: '',
        );
    final aiInsights = repo.getAiInsights();
    final alerts = repo.getImportantAlerts();
    final todayDate = DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now());

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. ADMIN WELCOME HEADER & NURSERY HERO BANNER
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF7ED), Colors.white],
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
                // Top row with SmartNest branding, Nursery Name & Notification Bell
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const SmartNestBrandWidget(
                            compact: true,
                            logoSize: 28,
                            showText: false,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SmartNest Preschool',
                                  style: AdminTextStyles.sectionHeading(
                                    fontSize: 16,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  todayDate,
                                  style: AdminTextStyles.caption(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _showNotificationSheet(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(
                              Icons.notifications_none_rounded,
                              color: AppColors.primaryText,
                              size: 22,
                            ),
                            if (alerts.isNotEmpty)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Greeting & Profile Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 54,
                      height: 54,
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
                        user.avatarEmoji.isNotEmpty
                            ? user.avatarEmoji
                            : '👩‍💼',
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.peachLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Good Morning, Admin!',
                              style: AdminTextStyles.badge(
                                color: AppColors.peachDark,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Welcome, ${user.fullName}',
                            style: AdminTextStyles.welcomeHeading(fontSize: 19),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Nursery Administration & Core Management Hub',
                            style: AdminTextStyles.caption(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.cardBorder),
                const SizedBox(height: 12),

                // Profile action & Return to Login action
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('admin_view_profile_button'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.peachDark,
                          side: const BorderSide(
                            color: AppColors.peachDark,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                        ),
                        onPressed: () {
                          AdminScope.push(context, const AdminProfileScreen());
                        },
                        icon: const Icon(
                          Icons.person_outline_rounded,
                          size: 17,
                        ),
                        label: Text(
                          'View Profile',
                          style: AdminTextStyles.button(
                            color: AppColors.peachDark,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton.icon(
                        key: const Key('dashboard_logout_button'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                        ),
                        onPressed: () => AdminScope.signOut(context),
                        icon: const Icon(Icons.logout_rounded, size: 17),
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

          const SizedBox(height: 22),

          // 2. NURSERY OVERVIEW CARDS (6 animated summary cards)
          AdminSectionHeader(
            title: 'Nursery Overview',
            subtitle:
                'Real-time indicators across classrooms, staff, and finances',
          ),
          const SizedBox(height: 8),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.15,
            children: [
              DashboardSummaryCard(
                title: 'Total Students',
                value: '${repo.totalStudentsCount}',
                subtitle:
                    '${repo.activeStudentsCount} Active • ${repo.newEnrollmentsThisMonth} New',
                badgeText: 'Active',
                badgeColor: AppColors.mintGreenDark,
                icon: Icons.groups_rounded,
                iconColor: AppColors.skyBlueDark,
                accentBackground: AppColors.skyBlueLight,
                onTap: () => widget.onNavigateTab?.call(1),
              ),
              DashboardSummaryCard(
                title: 'Active Teachers & Staff',
                value: '${repo.activeStaffCount}',
                subtitle: repo.activeStaffCount == 0 ? 'No staff recorded' : 'Ratio ${repo.staffToChildRatio}',
                badgeText: 'Staff',
                badgeColor: AppColors.mintGreenDark,
                icon: Icons.badge_rounded,
                iconColor: AppColors.mintGreenDark,
                accentBackground: AppColors.mintGreenLight,
                onTap: () => widget.onNavigateTab?.call(2),
              ),
              DashboardSummaryCard(
                title: 'Active Classrooms',
                value: '${repo.activeClassroomsCount}',
                subtitle: '${repo.totalClassroomsCount} Total Rooms',
                badgeText: 'Rooms',
                badgeColor: AppColors.peachDark,
                icon: Icons.meeting_room_rounded,
                iconColor: AppColors.peachDark,
                accentBackground: AppColors.peachLight,
                onTap: () => widget.onNavigateTab?.call(3),
              ),
              DashboardSummaryCard(
                title: 'Pending Fees',
                value:
                    'Rs. ${(repo.totalOutstandingAmount / 1000).toStringAsFixed(0)}k',
                subtitle: '${repo.overdueInvoicesCount} Overdue Invoices',
                badgeText: repo.overdueInvoicesCount > 0 ? 'Action' : 'Normal',
                badgeColor: repo.overdueInvoicesCount > 0
                    ? AppColors.error
                    : AppColors.yellowDark,
                icon: Icons.pending_actions_rounded,
                iconColor: AppColors.yellowDark,
                accentBackground: AppColors.yellowLight,
                onTap: () {
                  AdminScope.push(
                    context,
                    const FeeManagementScreen(showBackButton: true),
                  );
                },
              ),
              DashboardSummaryCard(
                title: 'Collected Fees',
                value:
                    'Rs. ${(repo.totalCollectedAmount / 1000).toStringAsFixed(0)}k',
                subtitle: repo.totalBilledAmount == 0 ? 'No invoices recorded' :
                    '${repo.collectionRatePercentage.toStringAsFixed(0)}% Collection Rate',
                badgeText: 'Finance',
                badgeColor: AppColors.mintGreenDark,
                icon: Icons.payments_rounded,
                iconColor: AppColors.mintGreenDark,
                accentBackground: AppColors.mintGreenLight,
                onTap: () {
                  AdminScope.push(
                    context,
                    const FeeManagementScreen(showBackButton: true),
                  );
                },
              ),
              DashboardSummaryCard(
                title: 'Available Places',
                value: '${repo.availableClassroomPlaces}',
                subtitle: 'Out of ${repo.totalCapacity} Total Seats',
                badgeText: 'Seats Open',
                badgeColor: AppColors.lavenderDark,
                icon: Icons.event_seat_rounded,
                iconColor: AppColors.lavenderDark,
                accentBackground: AppColors.lavenderLight,
                onTap: () => widget.onNavigateTab?.call(3),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // 3. IMPORTANT ADMINISTRATIVE ALERTS
          if (alerts.isNotEmpty) ...[
            AdminSectionHeader(
              title: 'Important Alerts',
              subtitle: 'Operational notifications requiring administrative attention',
            ),
            const SizedBox(height: 8),
            ...alerts.map((a) {
              final isHigh = a.urgency == 'High';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isHigh
                      ? const Color(0xFFFFF5F4)
                      : AppColors.yellowLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isHigh
                        ? AppColors.error.withValues(alpha: 0.3)
                        : AppColors.yellowDark.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isHigh
                          ? Icons.warning_amber_rounded
                          : Icons.info_outline_rounded,
                      color: isHigh ? AppColors.error : AppColors.yellowDark,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.title,
                            style: AdminTextStyles.cardTitle(
                              fontSize: 13.5,
                              color: isHigh
                                  ? AppColors.error
                                  : const Color(0xFF6B4800),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.message,
                            style: AdminTextStyles.caption(
                              fontSize: 12,
                              color: isHigh
                                  ? AppColors.error
                                  : const Color(0xFF6B4800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 16),
          ],

          // 4. SMARTNEST ADMIN INSIGHT (Simulated AI)
          if (aiInsights.isNotEmpty) ...[
            AdminSectionHeader(
              title: 'SmartNest Admin Insight',
              subtitle: 'Simulated AI predictions and planning recommendations',
              actionLabel:
                  '${_selectedAiInsightIndex + 1} of ${aiInsights.length}',
              onAction: () {
                setState(() {
                  _selectedAiInsightIndex =
                      (_selectedAiInsightIndex + 1) % aiInsights.length;
                });
              },
            ),
            const SizedBox(height: 8),
            _buildAiInsightCard(aiInsights[_selectedAiInsightIndex]),
            const SizedBox(height: 22),
          ],

          // 5. QUICK MANAGEMENT ACTIONS GRID
          AdminSectionHeader(
            title: 'Quick Management Actions',
            subtitle: 'Immediate access to core administrative functions',
          ),
          const SizedBox(height: 8),
          _buildQuickActionGrid(context),

          const SizedBox(height: 22),

          // 6. ENROLLMENT OVERVIEW (Visual Progress & Breakdown)
          AdminSectionHeader(
            title: 'Enrollment Overview',
            subtitle: 'Student admission volume and occupancy saturation',
            actionLabel: 'Directory',
            onAction: () => widget.onNavigateTab?.call(1),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMiniMetric(
                      'Total Enrolled',
                      '${repo.totalEnrolledInClassrooms}',
                      AppColors.skyBlueDark,
                    ),
                    _buildMiniMetric(
                      'New This Month',
                      '${repo.newEnrollmentsThisMonth}',
                      AppColors.mintGreenDark,
                    ),
                    _buildMiniMetric(
                      'Active Students',
                      '${repo.activeStudentsCount}',
                      AppColors.peachDark,
                    ),
                    _buildMiniMetric(
                      'Occupancy',
                      '${repo.overallOccupancyPercentage.toStringAsFixed(0)}%',
                      AppColors.yellowDark,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (repo.overallOccupancyPercentage / 100).clamp(
                      0.0,
                      1.0,
                    ),
                    backgroundColor: const Color(0xFFF0F3F7),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      repo.overallOccupancyPercentage >= 85
                          ? AppColors.yellowDark
                          : AppColors.mintGreenDark,
                    ),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${repo.totalEnrolledInClassrooms} Seats Occupied',
                        style: AdminTextStyles.caption(fontSize: 11.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${repo.availableClassroomPlaces} Places Available',
                        style: AdminTextStyles.caption(
                          fontSize: 11.5,
                          color: AppColors.mintGreenDark,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // 7. CLASSROOM CAPACITY OVERVIEW
          AdminSectionHeader(
            title: 'Classroom Capacity Overview',
            subtitle:
                'Enrolled students, assigned educators, and capacity warnings',
            actionLabel: 'Manage All',
            onAction: () => widget.onNavigateTab?.call(3),
          ),
          const SizedBox(height: 8),
          ...repo.classrooms.map((cls) {
            final enrolled = repo.getStudentCountInClassroom(cls.id);
            final ratio = cls.capacity > 0
                ? (enrolled / cls.capacity).clamp(0.0, 1.0)
                : 0.0;
            final isNearCapacity = ratio >= 0.8;
            final isFull = ratio >= 1.0;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isFull
                      ? AppColors.error.withValues(alpha: 0.4)
                      : isNearCapacity
                      ? AppColors.yellowDark.withValues(alpha: 0.3)
                      : AppColors.cardBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(cls.emoji, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cls.name,
                              style: AdminTextStyles.cardTitle(fontSize: 14.5),
                            ),
                            Text(
                              'Teacher: ${cls.leadTeacherName}',
                              style: AdminTextStyles.caption(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$enrolled / ${cls.capacity} Enrolled',
                            style: AdminTextStyles.bodyMedium(fontSize: 12.5),
                          ),
                          Text(
                            '${cls.capacity - enrolled} spaces left',
                            style: AdminTextStyles.caption(
                              fontSize: 11.5,
                              color: isNearCapacity
                                  ? AppColors.yellowDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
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
                        isFull
                            ? AppColors.error
                            : isNearCapacity
                            ? AppColors.yellowDark
                            : AppColors.mintGreenDark,
                      ),
                      minHeight: 6,
                    ),
                  ),
                  if (isNearCapacity) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 14,
                          color: isFull
                              ? AppColors.error
                              : AppColors.yellowDark,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isFull
                              ? 'Capacity Reached! No available spaces.'
                              : 'Nearly Full (${(ratio * 100).toInt()}% Occupied)',
                          style: AdminTextStyles.caption(
                            color: isFull
                                ? AppColors.error
                                : AppColors.yellowDark,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),

          const SizedBox(height: 22),

          // 8. FINANCIAL SNAPSHOT (Sri Lankan Rupees - LKR)
          AdminSectionHeader(
            title: 'Financial Snapshot (LKR)',
            subtitle:
                'Fee reconciliation, billing volume, and collected amounts',
            actionLabel: 'Fee Ledger',
            onAction: () {
              AdminScope.push(
                context,
                const FeeManagementScreen(showBackButton: true),
              );
            },
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                _buildFinanceRow(
                  'Total Invoiced Amount',
                  'Rs. ${repo.totalBilledAmount.toStringAsFixed(0)}',
                ),
                _buildFinanceRow(
                  'Total Collected Amount',
                  'Rs. ${repo.totalCollectedAmount.toStringAsFixed(0)}',
                  color: AppColors.mintGreenDark,
                ),
                _buildFinanceRow(
                  'Outstanding Balance',
                  'Rs. ${repo.totalOutstandingAmount.toStringAsFixed(0)}',
                  color: AppColors.yellowDark,
                ),
                _buildFinanceRow(
                  'Overdue Invoices',
                  '${repo.overdueInvoicesCount} Accounts Flagged',
                  color: repo.overdueInvoicesCount > 0
                      ? AppColors.error
                      : AppColors.textSecondary,
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // 9. RECENT ADMINISTRATIVE ACTIVITY FEED
          AdminSectionHeader(
            title: 'Recent Administrative Activity',
            subtitle: 'Session operations and live audit logging',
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
              separatorBuilder: (_, _) =>
                  const Divider(height: 16, color: AppColors.cardBorder),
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

  Widget _buildMiniMetric(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AdminTextStyles.kpiValue(fontSize: 18, color: color),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AdminTextStyles.caption(fontSize: 11),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AdminTextStyles.caption(fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AdminTextStyles.financialAmount(
                fontSize: 14,
                color: color ?? AppColors.primaryText,
              ),
            ),
          ),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDDE3FF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F273449),
            blurRadius: 12,
            offset: Offset(0, 3),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EBFF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: AppColors.lavenderDark,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'AI Simulated Insight',
                          style: AdminTextStyles.badge(
                            color: AppColors.lavenderDark,
                            fontSize: 11.5,
                          ),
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
                  style: AdminTextStyles.badge(
                    color: badgeColor,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(insight.title, style: AdminTextStyles.cardTitle(fontSize: 15)),
          const SizedBox(height: 4),
          Text(
            insight.summary,
            style: AdminTextStyles.body(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.lightbulb_outline,
                size: 15,
                color: AppColors.yellowDark,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  insight.recommendedAction,
                  style: AdminTextStyles.caption(
                    color: AppColors.yellowDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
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
        label: 'Register\nStudent',
        icon: Icons.person_add_alt_1_rounded,
        color: AppColors.skyBlueDark,
        bgColor: AppColors.skyBlueLight,
        onTap: () => widget.onNavigateTab?.call(1),
      ),
      _QuickActionItem(
        label: 'Add\nTeacher',
        icon: Icons.badge_rounded,
        color: AppColors.mintGreenDark,
        bgColor: AppColors.mintGreenLight,
        onTap: () => widget.onNavigateTab?.call(2),
      ),
      _QuickActionItem(
        label: 'Create\nClassroom',
        icon: Icons.meeting_room_rounded,
        color: AppColors.peachDark,
        bgColor: AppColors.peachLight,
        onTap: () => widget.onNavigateTab?.call(3),
      ),
      _QuickActionItem(
        label: 'Manage\nFees',
        icon: Icons.receipt_long_rounded,
        color: AppColors.yellowDark,
        bgColor: AppColors.yellowLight,
        onTap: () {
          AdminScope.push(
            context,
            const FeeManagementScreen(showBackButton: true),
          );
        },
      ),
      _QuickActionItem(
        label: 'View\nReports',
        icon: Icons.analytics_rounded,
        color: AppColors.lavenderDark,
        bgColor: AppColors.lavenderLight,
        onTap: () => widget.onNavigateTab?.call(4),
      ),
      _QuickActionItem(
        label: 'View All\nStudents',
        icon: Icons.groups_rounded,
        color: AppColors.skyBlueDark,
        bgColor: AppColors.skyBlueLight,
        onTap: () => widget.onNavigateTab?.call(1),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: actions.map((item) {
          return Padding(
            padding: const EdgeInsets.only(right: 10.0),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: item.onTap,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 98,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: item.bgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(item.icon, color: item.color, size: 20),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.label,
                        textAlign: TextAlign.center,
                        style: AdminTextStyles.badge(
                          color: AppColors.primaryText,
                          fontSize: 11.5,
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
