import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import 'smartnest_ai_mascot.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AIWelcomeHeader extends StatelessWidget {
  final String greeting;
  final String subtitle;
  final String avatarEmoji;
  final VoidCallback? onAvatarTap;

  const AIWelcomeHeader({
    super.key,
    required this.greeting,
    this.subtitle = 'Your little helper for big learning moments!',
    required this.avatarEmoji,
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFDCC7FF),
            Color(0xFFA8D8FF),
            Color(0xFFFFF9F2),
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14273449),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            const Positioned(top: 12, right: 78, child: _Star(size: 14)),
            const Positioned(top: 36, left: 18, child: _Star(size: 10)),
            const Positioned(bottom: 16, right: 24, child: _Star(size: 12)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SmartNestAIMascot(
                    size: MediaQuery.sizeOf(context).width < 400 ? 52 : 74,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 16,
                              color: context.palette.lavender,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'SmartNest AI'.tr(),
                              style: AppTextStyles.dashboardLabel(
                                color: context.palette.lavender,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Semantics(
                          header: true,
                          child: Text(
                            greeting,
                            style: AppTextStyles.cardTitle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: AppTextStyles.body(
                            fontSize: 13.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _AvatarButton(emoji: avatarEmoji, onTap: onAvatarTap),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Star extends StatelessWidget {
  final double size;

  const _Star({required this.size});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Icon(
        Icons.star_rounded,
        size: size,
        color: const Color(0xFFFFE7A2),
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  final String emoji;
  final VoidCallback? onTap;

  const _AvatarButton({required this.emoji, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Your profile',
      child: Material(
        color: context.palette.card,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
        ),
      ),
    );
  }
}
