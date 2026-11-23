import 'package:flutter/material.dart';

import 'onboarding_screen.dart';

export 'onboarding_screen.dart';

/// Backward-compatible wrapper forwarding to OnboardingScreen.
class OnboardingPlaceholderScreen extends StatelessWidget {
  final bool enableContinuousAnimation;

  const OnboardingPlaceholderScreen({
    super.key,
    this.enableContinuousAnimation = true,
  });

  @override
  Widget build(BuildContext context) {
    return OnboardingScreen(
      enableContinuousAnimation: enableContinuousAnimation,
    );
  }
}
