import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/services/firebase_service.dart';
import 'core/theme/app_theme.dart';
import 'features/ai/data/services/firebase_ai_account_binder.dart';
import 'features/auth/presentation/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase backend and the signed-in AI session.
  await FirebaseService.initialize();
  await FirebaseAiAccountBinder.attach();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const SmartNestApp());
}

class SmartNestApp extends StatelessWidget {
  final Widget? home;

  const SmartNestApp({super.key, this.home});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartNest Preschool',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: home ?? const SplashScreen(),
    );
  }
}
