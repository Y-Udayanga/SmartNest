import 'package:flutter/material.dart';
import '../../theme/app_dark_tokens.dart';
import 'app_card.dart';

/// Shimmer placeholder container that pulses between subtle surface tones.
class AppShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double radius;
  final ShapeBorder? shape;

  const AppShimmer({
    super.key,
    required this.width,
    required this.height,
    this.radius = AppRadius.input,
    this.shape,
  });

  const AppShimmer.circle({
    super.key,
    required double size,
  })  : width = size,
        height = size,
        radius = 999,
        shape = const CircleBorder();

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final opacity = 0.35 + (_controller.value * 0.35);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: ShapeDecoration(
            color: AppColorsDark.surfaceElevated.withValues(alpha: opacity),
            shape: widget.shape ??
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(widget.radius),
                ),
          ),
        );
      },
    );
  }
}

/// Shimmer card placeholder for list loading states.
class AppSkeletonCard extends StatelessWidget {
  final double height;
  final bool hasAvatar;

  const AppSkeletonCard({
    super.key,
    this.height = 76,
    this.hasAvatar = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: SizedBox(
        height: height - 32,
        child: Row(
          children: [
            if (hasAvatar) ...[
              const AppShimmer.circle(size: 40),
              const SizedBox(width: AppSpacing.s12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppShimmer(
                    width: double.infinity,
                    height: 14,
                    radius: AppRadius.pill,
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  AppShimmer(
                    width: 140,
                    height: 10,
                    radius: AppRadius.pill,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer list with multiple skeleton cards.
class AppSkeletonList extends StatelessWidget {
  final int count;
  final double cardHeight;
  final EdgeInsetsGeometry padding;

  const AppSkeletonList({
    super.key,
    this.count = 4,
    this.cardHeight = 76,
    this.padding = const EdgeInsets.all(AppSpacing.screenHorizontal),
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.s12),
      itemBuilder: (_, __) => AppSkeletonCard(height: cardHeight),
    );
  }
}

/// Subtle 200ms fade and slide-in motion for lists and cards appearing.
class AppFadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Curve curve;
  final Offset offset;

  const AppFadeSlideIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 200),
    this.curve = Curves.easeOutCubic,
    this.offset = const Offset(0, 0.04),
  });

  @override
  State<AppFadeSlideIn> createState() => _AppFadeSlideInState();
}

class _AppFadeSlideInState extends State<AppFadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: widget.curve,
    );
    _slideAnimation = Tween<Offset>(
      begin: widget.offset,
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: widget.curve,
    ));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: widget.child,
      ),
    );
  }
}
