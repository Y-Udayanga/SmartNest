import 'package:flutter/material.dart';

import 'login_screen.dart';

export 'login_screen.dart';

/// Backward-compatible wrapper forwarding to LoginScreen.
class LoginPlaceholderScreen extends StatelessWidget {
  final bool enableContinuousAnimation;

  const LoginPlaceholderScreen({
    super.key,
    this.enableContinuousAnimation = true,
  });

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      enableContinuousAnimation: enableContinuousAnimation,
    );
  }
}
