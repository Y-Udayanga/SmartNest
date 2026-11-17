import 'package:flutter/material.dart';

import 'core/services/firebase_service.dart';
import 'core/services/dashboard_data_session.dart';
import 'core/services/locale_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/smart_nest_palette.dart';
import 'core/theme/smart_nest_system_overlay.dart';
import 'core/theme/theme_controller.dart';
import 'features/ai/data/services/firebase_ai_account_binder.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'features/auth/data/repositories/auth_repository.dart';
import 'features/auth/data/repositories/firebase_auth_repository.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocaleService.instance.init();

  // Initialize Firebase backend
  await FirebaseService.initialize();
  if (FirebaseService.isInitialized) {
    AuthRepositoryProvider.setInstance(FirebaseAuthRepository.instance);
    AuthRepositoryProvider.useFirebase = true;
    DashboardDataSession(AuthRepositoryProvider.instance).start();
  }
  await FirebaseAiAccountBinder.attach();
  ThemeController.instance.start();
  SmartNestSystemOverlay.apply(
    WidgetsBinding.instance.platformDispatcher.platformBrightness,
  );
  runApp(
    SmartNestApp(
      home: FirebaseService.isInitialized
          ? null
          : const Scaffold(
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Unable to connect to authentication. Please restart the app and try again.',
                    ),
                  ),
                ),
              ),
            ),
    ),
  );
}

class SmartNestApp extends StatelessWidget {
  final Widget? home;

  const SmartNestApp({super.key, this.home});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LocaleService.instance.localeNotifier,
      builder: (context, currentLocale, _) {
        return AnimatedBuilder(
          animation: ThemeController.instance,
          builder: (context, _) {
        return MaterialApp(
          title: 'SmartNest Preschool',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeController.instance.themeMode,
          locale: currentLocale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) {
            final palette = context.palette;
            SmartNestPalette.sync(palette);
            SmartNestSystemOverlay.apply(Theme.of(context).brightness);
            return child ?? const SizedBox.shrink();
          },
          home: home ?? const SplashScreen(),
        );
      },
    );
  },
);
  }
}
