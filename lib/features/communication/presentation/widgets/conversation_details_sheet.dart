import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/models/user_role.dart';
import '../../data/models/conversation_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Information sheet displaying conversation context and contact overview (Requirement 9).
/// Avoids exposing private personal contact details while providing clear classroom context.
class ConversationDetailsSheet extends StatelessWidget {
  final ConversationModel conversation;
  final UserRole viewerRole;

  const ConversationDetailsSheet({
    super.key,
    required this.conversation,
    required this.viewerRole,
  });

  static void show(
    BuildContext context, {
    required ConversationModel conversation,
    required UserRole viewerRole,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ConversationDetailsSheet(
        conversation: conversation,
        viewerRole: viewerRole,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final contactName = conversation.getContactName(viewerRole);
    final contactAvatar = conversation.getContactAvatar(viewerRole);
    final contactRole = conversation.getContactRoleLabel(viewerRole);

    return Container(
      decoration:  BoxDecoration(
        color: SmartNestPalette.active.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Profile Header
            Center(
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primarySkyBlue, AppColors.lavender],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow:  [
                        BoxShadow(
                          color: SmartNestPalette.active.shadow,
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        contactAvatar,
                        style: const TextStyle(fontSize: 34),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    contactName,
                    style: AppTextStyles.cardTitle(fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: SmartNestPalette.active.skyTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      contactRole,
                      style: AppTextStyles.caption(
                        color: AppColors.skyBlueDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
             Divider(color: SmartNestPalette.active.border, height: 1),
            const SizedBox(height: 18),

            // Metadata rows
            _buildDetailRow(
              icon: Icons.face_rounded,
              iconColor: AppColors.peachDark,
              iconBgColor: SmartNestPalette.active.peachTint,
              label: 'Associated Child',
              value:
                  '${conversation.childAvatarEmoji} ${conversation.childName}',
            ),
            const SizedBox(height: 14),
            _buildDetailRow(
              icon: Icons.room_rounded,
              iconColor: AppColors.mintGreenDark,
              iconBgColor: SmartNestPalette.active.mintTint,
              label: 'Assigned Classroom',
              value: conversation.classroomName,
            ),
            const SizedBox(height: 14),
            _buildDetailRow(
              icon: Icons.chat_bubble_outline_rounded,
              iconColor: AppColors.lavenderDark,
              iconBgColor: SmartNestPalette.active.lavenderTint,
              label: 'Conversation Purpose',
              value: conversation.contextDescription,
            ),
            const SizedBox(height: 14),
            _buildDetailRow(
              icon: Icons.verified_user_outlined,
              iconColor: AppColors.success,
              iconBgColor: SmartNestPalette.active.mintTint,
              label: 'Privacy & Safety Notice',
              value: 'Official preschool communications only. Personal contact numbers and sensitive details are withheld to safeguard nursery privacy.',
            ),

            const SizedBox(height: 24),

            // Dismiss Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side:  BorderSide(color: SmartNestPalette.active.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Close Details',
                  style: AppTextStyles.dashboardLabel(
                    color: SmartNestPalette.active.textPrimary,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SmartNestPalette.active.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SmartNestPalette.active.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.caption(
                    color: SmartNestPalette.active.textMuted,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTextStyles.body(
                    fontSize: 13,
                    color: SmartNestPalette.active.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
