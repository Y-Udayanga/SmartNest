import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/models/user_role.dart';
import '../../data/models/conversation_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Conversation card item for the Message Inbox (Requirement 1 & 13):
/// - Friendly contact avatar
/// - Contact name & role
/// - Associated child pill
/// - Last message preview with bolding when unread
/// - Last message time
/// - Animated unread badge derived from message state
/// - Conversation status indicator
class ConversationCard extends StatelessWidget {
  final ConversationModel conversation;
  final UserRole viewerRole;
  final VoidCallback onTap;
  final VoidCallback onToggleRead;

  const ConversationCard({
    super.key,
    required this.conversation,
    required this.viewerRole,
    required this.onTap,
    required this.onToggleRead,
  });

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dt.year, dt.month, dt.day);

    if (messageDate == today) {
      return DateFormat('h:mm a').format(dt);
    } else if (today.difference(messageDate).inDays == 1) {
      return 'Yesterday';
    } else {
      return DateFormat('MMM d').format(dt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final contactName = conversation.getContactName(viewerRole);
    final contactAvatar = conversation.getContactAvatar(viewerRole);
    final contactRole = conversation.getContactRoleLabel(viewerRole);
    final unreadCount = conversation.getUnreadCount(viewerRole);
    final hasUnread = unreadCount > 0;
    final timeStr = _formatTimestamp(conversation.lastMessageTime);

    return InkWell(
      onTap: onTap,
      onLongPress: () => _showQuickActionDialog(context, hasUnread),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: hasUnread
              ? context.palette.skyTint.withValues(alpha: 0.35)
              : context.palette.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: hasUnread ? AppColors.primarySkyBlue : context.palette.border,
            width: hasUnread ? 1.4 : 1.0,
          ),
          boxShadow:  [
            BoxShadow(
              color: context.palette.shadow,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar with animated unread aura
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primarySkyBlue, AppColors.lavender],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: hasUnread ? AppColors.skyBlueDark : Colors.white,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      contactAvatar,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                // Associated child mini indicator on bottom right
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: AppColors.softYellow,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        conversation.childAvatarEmoji,
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 14),

            // Content Column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Contact Name & Timestamp
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          contactName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle(
                            fontSize: 14.5,
                            fontWeight: hasUnread
                                ? FontWeight.w800
                                : FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        timeStr,
                        style: AppTextStyles.caption(
                          fontSize: 11,
                          color: hasUnread
                              ? AppColors.skyBlueDark
                              : context.palette.textMuted,
                          fontWeight: hasUnread
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 3),

                  // Middle Row: Associated Child & Classroom Tag
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: context.palette.mintTint,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.mintGreenDark.withValues(
                              alpha: 0.2,
                            ),
                            width: 0.6,
                          ),
                        ),
                        child: Text(
                          'Child: ${conversation.childName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mintGreenDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          contactRole,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption(
                            fontSize: 11,
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // Bottom Row: Message Preview & Unread Badge
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.lastMessagePreview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body(
                            fontSize: 12.5,
                            color: hasUnread
                                ? context.palette.textPrimary
                                : context.palette.textSecondary,
                            fontWeight: hasUnread
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.skyBlueDark,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.skyBlueDark.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            '$unreadCount',
                            key: Key('unread_badge_${conversation.id}'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickActionDialog(BuildContext context, bool hasUnread) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration:  BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                hasUnread
                    ? Icons.mark_email_read_rounded
                    : Icons.mark_email_unread_rounded,
                color: AppColors.skyBlueDark,
              ),
              title: Text(
                hasUnread ? 'Mark Conversation as Read' : 'Mark as Unread',
                style: AppTextStyles.dashboardLabel(),
              ),
              onTap: () {
                Navigator.pop(ctx);
                onToggleRead();
              },
            ),
          ],
        ),
      ),
    );
  }
}
