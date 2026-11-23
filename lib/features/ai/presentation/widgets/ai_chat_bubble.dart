import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'smartnest_ai_mascot.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AIChatBubble extends StatelessWidget {
  final String text;
  final bool fromUser;
  final bool pending;
  final String? senderLabel;
  final String? timestamp;
  final String? avatarEmoji;
  final bool showMascot;

  const AIChatBubble({
    super.key,
    required this.text,
    required this.fromUser,
    this.pending = false,
    this.senderLabel,
    this.timestamp,
    this.avatarEmoji,
    this.showMascot = false,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final align = fromUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubble = Semantics(
      label: fromUser ? 'You said: $text' : 'SmartNest AI: $text',
      child: Column(
        crossAxisAlignment: align,
        children: [
          if (senderLabel != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                senderLabel!,
                style: AppTextStyles.caption(fontWeight: FontWeight.w700),
              ),
            ),
          Container(
            constraints: BoxConstraints(maxWidth: width * 0.78),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: fromUser ? context.palette.skyTint : context.palette.card,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(fromUser ? 20 : 6),
                bottomRight: Radius.circular(fromUser ? 6 : 20),
              ),
              border: Border.all(
                color: fromUser
                    ? AppColors.skyBlueDark.withValues(alpha: 0.18)
                    : AppColors.lavenderDark.withValues(alpha: 0.22),
              ),
            ),
            child: Text(
              pending ? 'Writing a reply…' : text,
              style: AppTextStyles.body(
                fontSize: 15,
                height: 1.45,
                color: context.palette.textPrimary,
              ),
            ),
          ),
          if (timestamp != null && !pending) ...[
            const SizedBox(height: 4),
            Text(
              timestamp!,
              style: AppTextStyles.caption(
                fontSize: 11,
                height: 1.3,
                color: context.palette.textMuted,
              ),
            ),
          ],
        ],
      ),
    );

    final avatar = showMascot
        ? const SmartNestAIMascot(size: 36, animate: false)
        : _EmojiAvatar(emoji: avatarEmoji ?? '👩‍🏫');

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1 : 0, end: 1),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(fromUser ? (1 - value) * 12 : (1 - value) * -12, 0),
            child: child,
          ),
        );
      },
      child: Row(
        mainAxisAlignment: fromUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!fromUser) ...[avatar, const SizedBox(width: 8)],
          Flexible(child: bubble),
          if (fromUser) ...[const SizedBox(width: 8), avatar],
        ],
      ),
    );
  }
}

class _EmojiAvatar extends StatelessWidget {
  final String emoji;

  const _EmojiAvatar({required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration:  BoxDecoration(
        color: context.palette.card,
        shape: BoxShape.circle,
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 18)),
    );
  }
}
