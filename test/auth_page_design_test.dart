import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// ignore: implementation_imports
import 'package:google_fonts/src/google_fonts_base.dart' as font_test_hooks;
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/login_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/register_screen.dart';

const _exportPreviews = bool.fromEnvironment('EXPORT_AUTH_PREVIEWS');

Future<void> _preparePreviewFonts() async {
  final path = Platform.environment['AUTH_PREVIEW_FONT'];
  if (!_exportPreviews || path == null) return;
  final bytes = ByteData.sublistView(await File(path).readAsBytes());
  final families = <String>{'Ahem', 'Poppins', 'Inter', 'Nunito'};
  for (final family in ['Poppins', 'Inter', 'Nunito']) {
    families.add('${family}_regular');
    for (final weight in [300, 400, 500, 600, 700, 800, 900]) {
      families.add('${family}_$weight');
    }
  }
  for (final family in families) {
    await (FontLoader(family)..addFont(Future.value(bytes))).load();
  }
  final icons = File('${File(path).parent.path}/MaterialIcons-Regular.otf');
  if (await icons.exists()) {
    final iconBytes = ByteData.sublistView(await icons.readAsBytes());
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(iconBytes))).load();
  }
}

Future<void> _savePreview(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  if (!_exportPreviews) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final output = File('.dart_tool/auth_previews/$name.png');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Widget _page(Widget page, GlobalKey key) => RepaintBoundary(
  key: key,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child!,
    ),
    home: page,
  ),
);

void main() {
  setUpAll(() {
    // Asset decoding runs outside the fake async clock. Keep remote font
    // requests pending instead of making network requests in widget tests.
    font_test_hooks.httpClient = MockClient(
      (_) => Completer<http.Response>().future,
    );
  });
  tearDownAll(() => font_test_hooks.httpClient.close());
  setUp(() => MockAuthRepository.instance.resetForTesting());

  for (final registration in [false, true]) {
    for (final wide in [false, true]) {
      final name =
          '${registration ? 'register' : 'login'}-${wide ? 'desktop' : 'mobile'}';
      testWidgets(
        '$name has its own art and respects reduced motion without overflow',
        (tester) async {
          await tester.binding.setSurfaceSize(
            wide ? const Size(1366, 900) : const Size(320, 760),
          );
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.runAsync(_preparePreviewFonts);
          final key = GlobalKey();
          await tester.pumpWidget(
            _page(
              registration ? const RegisterScreen() : const LoginScreen(),
              key,
            ),
          );
          await tester.runAsync(() async {
            final context = key.currentContext!;
            await precacheImage(
              AssetImage(
                registration
                    ? 'assets/auth/register_garden.png'
                    : 'assets/auth/login_treehouse.png',
              ),
              context,
            );
            await precacheImage(
              const AssetImage('assets/branding/smartnest_app_icon.png'),
              context,
            );
          });
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              Key(
                registration
                    ? 'register_background_image'
                    : 'login_background_image',
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              Key(registration ? 'register_form_card' : 'login_form_card'),
            ),
            findsOneWidget,
          );
          expect(tester.binding.hasScheduledFrame, isFalse);
          expect(tester.takeException(), isNull);
          await _savePreview(tester, key, name);
        },
      );
    }
  }

  testWidgets(
    'all four password requirements remain readable and update as the user types',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(_preparePreviewFonts);
      final key = GlobalKey();
      await tester.pumpWidget(_page(const RegisterScreen(), key));
      await tester.pumpAndSettle();
      for (final requirement in [
        'req_min_length',
        'req_letter',
        'req_number',
        'req_match',
      ]) {
        expect(find.byKey(Key(requirement)), findsOneWidget);
      }
      expect(find.text('Password Requirements'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('password_field')));
      await tester.enterText(
        find.byKey(const Key('password_field')),
        'Garden123!',
      );
      await tester.ensureVisible(
        find.byKey(const Key('confirm_password_field')),
      );
      await tester.enterText(
        find.byKey(const Key('confirm_password_field')),
        'Garden123!',
      );
      await tester.ensureVisible(find.byKey(const Key('req_match')));
      await tester.pumpAndSettle();
      expect(find.text('4 / 4 satisfied'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _savePreview(tester, key, 'register-passwords-mobile');
    },
  );
}
