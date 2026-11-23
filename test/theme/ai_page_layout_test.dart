import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_studio_screen.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smartnest/core/config/dashboard_data_policy.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/core/theme/smart_nest_palette.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_result.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/ai/domain/parent_ai_context.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/session/ai_activity_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_story_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_parent_coach_session.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_assistant_home_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_parent_coach_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_activity_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_story_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_results_screen.dart';
import 'package:smartnest/features/ai/presentation/widgets/parent_ai_assistant_section.dart';
import 'package:smartnest/features/ai/presentation/widgets/ai_error_state.dart';

void main() {
  setUpAll(() async {
    // Use proportional metrics instead of the test runner's Ahem glyphs.
    final config = jsonDecode(
      await File('.dart_tool/package_config.json').readAsString(),
    ) as Map<String, dynamic>;
    final packages = config['packages'] as List<dynamic>;
    final flutter = packages.cast<Map<String, dynamic>>().firstWhere(
      (package) => package['name'] == 'flutter',
    );
    final root = Uri.parse(flutter['rootUri'] as String);
    final directory = root.replace(
      pathSegments: [...root.pathSegments.where((part) => part.isNotEmpty), ''],
    );
    final font = directory.resolve(
      '../../bin/cache/artifacts/material_fonts/roboto-regular.ttf',
    );
    final bytes = await File.fromUri(font).readAsBytes();
    for (final family in ['Nunito', 'Poppins', 'Inter']) {
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      for (final weight in [400, 500, 600, 700, 800]) {
        final loader = FontLoader([family, weight].join('_'))
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
      }
    }
  });

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    DashboardDataPolicy.enableFixtures();
    AiAccountSession.instance.useDemonstration();
    AIController.instance.reset();
    AIResultRepository.instance.resetSession();
    AIActivitySession.instance.reset();
    AIStorySession.instance.reset();
    AIParentCoachSession.instance.reset();
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    AIResultRepository.instance.addResult(
      AIResult(
        id: 'layout-saved',
        requestId: 'layout-request',
        type: AIFeatureType.storyGeneration,
        title: 'A garden story to read together',
        content: 'A friendly story for a quiet evening.',
        sections: const [],
        createdAt: DateTime(2026, 11, 23),
        mockStatus: AIMockStatus.generated,
        isSaved: true,
        ownerUserId: AiAccountSession.instance.account!.id,
        promptSnapshot: 'A garden story',
      ),
    );
  });
  tearDown(() {
    DashboardDataPolicy.disableFixtures();
    SmartNestPalette.sync(SmartNestPalette.light);
  });
  for (final dark in [false, true]) {
    for (final viewport in [(390.0, 1.0), (320.0, 1.4), (900.0, 1.0)]) {
      testWidgets(['AI pages fit', viewport, dark].join(' '), (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.binding.setSurfaceSize(Size(viewport.$1, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        SmartNestPalette.sync(
          dark ? SmartNestPalette.dark : SmartNestPalette.light,
        );
        for (final page in <Widget>[
          const AIAssistantHomeScreen(),
          const AIStudioScreen(feature: AIFeatureType.parentCoaching),
          const AIStudioScreen(feature: AIFeatureType.activityGeneration),
          const AIStudioScreen(feature: AIFeatureType.storyGeneration),
          const AIParentCoachScreen(),
          const AIActivityGeneratorScreen(),
          const AIStoryGeneratorScreen(),
          const AIResultsScreen(initialSavedOnly: true),
          const Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: ParentAiAssistantSection(
                  learning: ParentAiContext(
                    ageBand: '4–5 years',
                    interest: 'Stories',
                  ),
                  liveGeneration: false,
                ),
              ),
            ),
          ),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(viewport.$2)),
                child: child!,
              ),
              home: page,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: page.runtimeType.toString(),
          );
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -2400),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: page.runtimeType.toString(),
          );
          if (page is AIResultsScreen) {
            expect(
              find.text('A garden story to read together'),
              findsOneWidget,
            );
          }
          await tester.pumpWidget(const SizedBox.shrink());
        }
      });
    }
  }
  testWidgets('dark error card keeps text readable', (tester) async {
    SmartNestPalette.sync(SmartNestPalette.dark);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(body: AIErrorState(message: 'Please try again.')),
      ),
    );
    final label = find.text('Please try again.');
    final text = tester.widget<Text>(label);
    final card = tester
        .widgetList<Container>(
          find.ancestor(of: label, matching: find.byType(Container)),
        )
        .firstWhere((widget) => widget.decoration is BoxDecoration);
    final fill = (card.decoration! as BoxDecoration).color!;
    final a = text.style!.color!.computeLuminance(),
        b = fill.computeLuminance();
    expect((a + 0.05) / (b + 0.05), greaterThanOrEqualTo(4.5));
  });
  testWidgets('parent content stays above the floating AI chat button', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(390, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SmartNestPalette.sync(SmartNestPalette.dark);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const ParentMainScaffold(initialIndex: 1),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    final content = tester.getRect(find.byType(IndexedStack).first);
    final button = tester.getRect(find.byType(FloatingActionButton).first);
    expect(content.bottom, lessThanOrEqualTo(button.top));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
