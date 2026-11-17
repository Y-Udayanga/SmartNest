import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../l10n/app_localizations.dart';

class AdminBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AdminBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12273449),
            blurRadius: 18,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTap,
          type: BottomNavigationBarType.fixed,
          backgroundColor: context.palette.card,
          selectedItemColor: AppColors.skyBlueDark,
          unselectedItemColor: context.palette.textMuted,
          selectedLabelStyle: AdminTextStyles.caption(
            color: AppColors.skyBlueDark,
            fontWeight: FontWeight.w700,
            fontSize: 11.5,
          ),
          unselectedLabelStyle: AdminTextStyles.caption(
            color: context.palette.textMuted,
            fontWeight: FontWeight.w500,
            fontSize: 11.5,
          ),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.dashboard_outlined),
              activeIcon: const Icon(Icons.dashboard_rounded),
              label: l10n?.navDashboard ?? 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.groups_outlined),
              activeIcon: const Icon(Icons.groups_rounded),
              label: l10n?.students ?? 'Students',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.badge_outlined),
              activeIcon: const Icon(Icons.badge_rounded),
              label: l10n?.staff ?? 'Staff',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.meeting_room_outlined),
              activeIcon: const Icon(Icons.meeting_room_rounded),
              label: l10n?.rooms ?? 'Rooms',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.analytics_outlined),
              activeIcon: const Icon(Icons.analytics_rounded),
              label: l10n?.reports ?? 'Reports',
            ),
          ],
        ),
      ),
    );
  }
}
