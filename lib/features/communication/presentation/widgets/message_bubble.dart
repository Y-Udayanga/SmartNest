import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/attachment_model.dart';
import '../../data/models/message_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Interactive message bubble component adhering to Requirements 5, 10, 13:
/// - Rounded asymmetric chat bubbles
/// - Distinct colors & alignments for sent vs. received
/// - Explicit simulated delivery indicators
/// - Rich demonstration attachment rendering
/// - Local actions: Copy message, Delete demo message with confirmation
class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isSentByMe;
  final VoidCallback? onDelete;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isSentByMe,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final timeFormatted = DateFormat('h:mm a').format(message.timestamp);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: isSentByMe
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          // Optional sender label for group / received context
          if (!isSentByMe) ...[
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 3),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    message.senderName,
                    style: AppTextStyles.caption(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      color: context.palette.textSecondary,
                    ),
                  ),
                  if (message.isSimulatedReply) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.peachTint,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.peachDark.withValues(alpha: 0.3),
                          width: 0.6,
                        ),
                      ),
                      child: Text(
                        'Demo Reply',
                        style: AppTextStyles.caption(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: context.palette.peach,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Bubble Container with Gestures
          GestureDetector(
            onLongPress: () => _showMessageActionSheet(context),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isSentByMe
                    ? context.palette.skyTint
                    : context.palette.card,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: isSentByMe
                      ? const Radius.circular(18)
                      : const Radius.circular(4),
                  bottomRight: isSentByMe
                      ? const Radius.circular(4)
                      : const Radius.circular(18),
                ),
                border: Border.all(
                  color: isSentByMe
                      ? AppColors.skyBlueDark.withValues(alpha: 0.25)
                      : context.palette.border,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.palette.shadow,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: isSentByMe
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  // Attachment Preview if present (Requirement 7)
                  if (message.attachment != null) ...[
                    _buildAttachmentPreview(context, message.attachment!),
                    if (message.content.isNotEmpty) const SizedBox(height: 8),
                  ],

                  // Text content
                  if (message.content.isNotEmpty) ...[
                    Text(
                      message.content,
                      style: AppTextStyles.body(
                        fontSize: 13.5,
                        color: context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],

                  // Metadata row: timestamp & mock delivery indicator
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        timeFormatted,
                        style: AppTextStyles.caption(
                          fontSize: 10.5,
                          color: isSentByMe
                              ? context.palette.textSecondary
                              : context.palette.textMuted,
                        ),
                      ),
                      if (isSentByMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          message.status.icon,
                          size: 13,
                          color: context.palette.accentFor(
                            message.status.iconColor,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Simulated',
                          style: AppTextStyles.caption(
                            fontSize: 9,
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentPreview(
    BuildContext context,
    AttachmentMetadata attachment,
  ) {
    return InkWell(
      onTap: () => _showAttachmentDialog(context, attachment),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.palette.card.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: attachment.type.color.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: context.palette.surfaceFor(
                  attachment.type.backgroundColor,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  attachment.thumbnailEmoji,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attachment.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '${attachment.type.label} • ${attachment.fileSizeFormatted}',
                        style: AppTextStyles.caption(
                          fontSize: 10.5,
                          color: context.palette.textMuted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(Demo)'.tr(),
                        style: AppTextStyles.caption(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: context.palette.accentFor(
                            attachment.type.color,
                          ),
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
  }

  void _showAttachmentDialog(
    BuildContext context,
    AttachmentMetadata attachment,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Text(
              attachment.thumbnailEmoji,
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                attachment.title,
                style: AppTextStyles.cardTitle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.palette.surfaceFor(
                  attachment.type.backgroundColor,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: attachment.type.color.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    attachment.thumbnailEmoji,
                    style: const TextStyle(fontSize: 48),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    attachment.fileName,
                    style: AppTextStyles.dashboardLabel(fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Size: ${attachment.fileSizeFormatted} • Format: ${attachment.mimeType}',
                    style: AppTextStyles.caption(fontSize: 11),
                  ),
                ],
              ),
            ),
            if (attachment.description != null) ...[
              const SizedBox(height: 12),
              Text(
                'Demonstration Description:',
                style: AppTextStyles.caption(
                  fontWeight: FontWeight.bold,
                  color: context.palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                attachment.description!,
                style: AppTextStyles.body(fontSize: 12.5),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'ℹ️ This is a bundled classroom demonstration attachment. No external files are downloaded.',
              style: AppTextStyles.caption(
                fontSize: 11,
                color: context.palette.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Close'.tr()),
          ),
        ],
      ),
    );
  }

  void _showMessageActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.copy_rounded, color: context.palette.sky),
              title: Text(
                'Copy Message Text',
                style: AppTextStyles.dashboardLabel(),
              ),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.content));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Message copied to clipboard'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            if (message.isLocallyCreated && onDelete != null) ...[
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
                title: Text(
                  'Delete Message (Demo Only)',
                  style: AppTextStyles.dashboardLabel(color: AppColors.error),
                ),
                subtitle: Text(
                  'Removes message locally from this demo session only',
                  style: AppTextStyles.caption(fontSize: 11),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDelete(context);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Message?'),
        content: const Text(
          'This will delete the message from your local demo state. Messages are not transmitted or deleted across real devices.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'.tr()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(ctx);
              onDelete?.call();
            },
            child: const Text(
              'Delete Locally',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
