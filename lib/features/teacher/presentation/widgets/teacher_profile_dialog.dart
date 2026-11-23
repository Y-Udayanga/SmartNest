import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../../auth/presentation/screens/user_profile_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class TeacherProfileDialog extends StatelessWidget {
  const TeacherProfileDialog({super.key});

  static void show(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const TeacherProfileDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = MockTeacherRepository.instance;
    final teacher = repo.teacher;
    final authUser = MockAuthRepository.instance.currentUser;
    final isTeacherAuth = authUser != null && authUser.role == UserRole.teacher;
    final displayTitle = isTeacherAuth ? authUser.fullName : teacher.title;
    final displayAvatar = isTeacherAuth ? authUser.avatarEmoji : '👩‍🏫';
    final classroom = isTeacherAuth
        ? (authUser.assignedClassroom ?? teacher.primaryClassName)
        : teacher.primaryClassName;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: SmartNestPalette.active.card,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Avatar
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primarySkyBlue, AppColors.lavender],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(displayAvatar, style: const TextStyle(fontSize: 38)),
              ),
            ),
            const SizedBox(height: 14),

            // Name & Title
            Text(
              displayTitle,
              style: TeacherTextStyles.sectionHeading(fontSize: 20),
            ),
            const SizedBox(height: 2),
            Text(
              'Lead Teacher • $classroom',
              style: TeacherTextStyles.caption(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.skyBlueDark,
              ),
            ),
            Text(
              teacher.nurseryName,
              style: TeacherTextStyles.caption(fontSize: 12),
            ),

            const SizedBox(height: 16),
             Divider(height: 1, color: SmartNestPalette.active.border),
            const SizedBox(height: 14),

            // Bio / Info
            Text(
              teacher.bio,
              style: TeacherTextStyles.bodyText(
                fontSize: 12.5,
                color: SmartNestPalette.active.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 14),

            // Quick Stats
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: SmartNestPalette.active.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SmartNestPalette.active.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('Experience', '${teacher.yearsOfExperience} Yrs'),
                  Container(width: 1, height: 26, color: SmartNestPalette.active.border),
                  _buildStatItem('Class', teacher.primaryClassName),
                  Container(width: 1, height: 26, color: SmartNestPalette.active.border),
                  _buildStatItem('Students', '${repo.totalStudentsCount}'),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Profile View & Edit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('teacher_dialog_view_profile_button'),
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const UserProfileScreen(initialRole: UserRole.teacher),
                    ),
                  );
                },
                icon: const Icon(Icons.person_outline_rounded, size: 18),
                label: Text(
                  'View & Edit Profile',
                  style: TeacherTextStyles.button(
                    fontSize: 13.5,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.skyBlueDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Close button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Close',
                  style: TeacherTextStyles.caption(
                    fontSize: 13,
                    color: SmartNestPalette.active.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TeacherTextStyles.statistics(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: SmartNestPalette.active.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TeacherTextStyles.caption(fontSize: 11, color: SmartNestPalette.active.textSecondary),
          ),
        ],
      ),
    );
  }
}
