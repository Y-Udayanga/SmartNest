import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/appearance_controls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// The illustrated shell used only by sign-in and registration.
class AuthStoryScaffold extends StatefulWidget {
  const AuthStoryScaffold({
    super.key,
    required this.child,
    this.registration = false,
    this.enableContinuousAnimation = true,
    this.leading,
  });

  final Widget child;
  final bool registration;
  final bool enableContinuousAnimation;
  final Widget? leading;

  @override
  State<AuthStoryScaffold> createState() => _AuthStoryScaffoldState();
}

class _AuthStoryScaffoldState extends State<AuthStoryScaffold>
    with SingleTickerProviderStateMixin {
  late final _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );

  bool get _animate =>
      widget.enableContinuousAnimation &&
      !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(AuthStoryScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    if (_animate && !_float.isAnimating) {
      _float.repeat(reverse: true);
    } else if (!_animate) {
      _float.stop();
      _float.value = 0;
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  Color get _accent =>
      widget.registration ? const Color(0xFF258574) : const Color(0xFF286CAA);

  Widget _card(bool wide) => TweenAnimationBuilder<double>(
    tween: Tween(begin: _animate ? 0 : 1, end: 1),
    duration: _animate ? const Duration(milliseconds: 650) : Duration.zero,
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 22 * (1 - value)),
        child: child,
      ),
    ),
    child: Container(
      key: Key(widget.registration ? 'register_form_card' : 'login_form_card'),
      width: double.infinity,
      padding: EdgeInsets.all(wide ? 30 : 20),
      decoration: BoxDecoration(
        color: context.palette.card.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: context.palette.isDark ? context.palette.border : Colors.white,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.10),
            blurRadius: 44,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: widget.child,
    ),
  );

  Widget _scene(bool wide) => ClipRRect(
    borderRadius: BorderRadius.circular(wide ? 34 : 26),
    child: Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _float,
            child: Image.asset(
              widget.registration
                  ? 'assets/auth/register_garden.png'
                  : 'assets/auth/login_treehouse.png',
              key: Key(
                widget.registration
                    ? 'register_background_image'
                    : 'login_background_image',
              ),
              fit: BoxFit.cover,
              alignment: Alignment.centerLeft,
              filterQuality: FilterQuality.medium,
            ),
            builder: (_, child) => Transform.scale(
              scale: 1.02 + _float.value * 0.015,
              child: child,
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFFFFDF5).withValues(alpha: wide ? 0.94 : 0.28),
                Colors.transparent,
              ],
              stops: const [0, 0.65],
            ),
          ),
        ),
        Positioned(
          top: wide ? 28 : 14,
          left: wide ? 28 : 14,
          right: 14,
          child: Row(
            children: [
              if (widget.leading != null) ...[
                Material(
                  color: context.palette.card.withValues(alpha: 0.92),
                  shape: const CircleBorder(),
                  child: widget.leading,
                ),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(5, 5, 16, 5),
                    decoration: BoxDecoration(
                      color: context.palette.card.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipOval(
                          child: Image.asset(
                            'assets/branding/smartnest_app_icon.png',
                            width: 42,
                            height: 42,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'SmartNest'.tr(),
                          style: AuthTextStyles.sectionTitle(
                            fontSize: 19,
                            color: _accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Material(
                color: context.palette.card.withValues(alpha: 0.94),
                shape: const CircleBorder(),
                elevation: 1,
                child: const ThemeModeButton(),
              ),
            ],
          ),
        ),
        if (wide)
          Positioned(
            top: 112,
            left: 32,
            right: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.registration
                      ? 'A little seed.\nA wonderful future.'
                      : 'Little moments.\nBig discoveries.',
                  style:
                      AuthTextStyles.screenHeading(
                        fontSize: 38,
                        color: const Color(0xFF24463F),
                      ).copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.16,
                        letterSpacing: -1.2,
                      ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Text(
                    widget.registration
                        ? 'Join a caring community where every child can bloom.'
                        : 'A happy little place for families, teachers, and growing minds.',
                    style: AuthTextStyles.description(
                      fontSize: 15,
                      color: const Color(0xFF3E6159),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Positioned(
          bottom: wide ? 26 : 14,
          right: wide ? 26 : 14,
          child: _floatingBadge(wide),
        ),
        Positioned(
          top: wide ? 320 : 88,
          right: wide ? 34 : 26,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _float,
              builder: (_, _) => Transform.translate(
                offset: Offset(0, math.sin(_float.value * math.pi * 2) * 8),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: widget.registration
                      ? const Color(0xFFF4B44D)
                      : const Color(0xFFEFBA51),
                  size: wide ? 38 : 26,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _floatingBadge(bool wide) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _float,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: wide ? 16 : 12,
          vertical: wide ? 12 : 8,
        ),
        decoration: BoxDecoration(
          color: context.palette.card.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14345343),
              blurRadius: 16,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.registration ? Icons.spa_rounded : Icons.favorite_rounded,
              color: widget.registration ? _accent : const Color(0xFFF08A73),
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              widget.registration
                  ? 'Room to grow, together'
                  : 'Made for little wonders',
              style: AuthTextStyles.formLabel(
                fontSize: wide ? 12 : 10.5,
                color: context.palette.isDark
                    ? context.palette.textSecondary
                    : const Color(0xFF3E6159),
              ),
            ),
          ],
        ),
      ),
      builder: (_, child) => Transform.translate(
        offset: Offset(0, math.sin(_float.value * math.pi) * -6),
        child: child,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.palette.isDark
        ? context.palette.background
        : (widget.registration
            ? const Color(0xFFECF5EC)
            : const Color(0xFFF1F6FC)),
    body: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: context.palette.isDark
              ? [context.palette.background, context.palette.card]
              : (widget.registration
                  ? const [Color(0xFFF8F6EA), Color(0xFFE7F2EC)]
                  : const [Color(0xFFEEF6FC), Color(0xFFFFF6EB)]),
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 960;
            if (wide) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 6, child: _scene(true)),
                    const SizedBox(width: 28),
                    Expanded(
                      flex: 5,
                      child: Center(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: _card(true),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    children: [
                      SizedBox(
                        height: constraints.maxWidth < 360 ? 168 : 210,
                        child: _scene(false),
                      ),
                      const SizedBox(height: 14),
                      _card(false),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class AuthPageBadge extends StatelessWidget {
  const AuthPageBadge({
    super.key,
    required this.text,
    this.registration = false,
  });
  final String text;
  final bool registration;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: context.palette.isDark
            ? context.palette.card
            : (registration ? const Color(0xFFEAF5EF) : const Color(0xFFEAF3FD)),
        borderRadius: BorderRadius.circular(30),
        border: context.palette.isDark
            ? Border.all(color: context.palette.border)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            registration ? Icons.spa_rounded : Icons.waving_hand_rounded,
            size: 15,
            color: registration
                ? const Color(0xFF258574)
                : AppColors.skyBlueDark,
          ),
          const SizedBox(width: 7),
          Text(
            text,
            style: AuthTextStyles.formLabel(
              fontSize: 11.5,
              color: registration
                  ? const Color(0xFF258574)
                  : AppColors.skyBlueDark,
            ),
          ),
        ],
      ),
    ),
  );
}
