import 'package:smartnest/features/communication/presentation/widgets/message_bubble.dart';
import 'package:smartnest/features/communication/presentation/screens/conversation_inbox_screen.dart';
import 'package:smartnest/features/communication/presentation/screens/chat_detail_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_assistant_home_screen.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/parent/presentation/widgets/quick_access_grid.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smartnest/core/config/dashboard_data_policy.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/core/theme/smart_nest_palette.dart';
import 'package:smartnest/features/parent/presentation/screens/child_daily_activity_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/child_attendance_history_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/meals_nutrition_overview_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_home_activity_suggestions_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_events_calendar_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_fees_payment_screen.dart';
import 'package:smartnest/features/parent/presentation/widgets/parent_module_tile.dart';
import 'package:smartnest/features/development/data/repositories/development_repository.dart';
import 'package:smartnest/features/development/presentation/screens/child_development_dashboard_screen.dart';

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
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
  });
  tearDown(() {
    DashboardDataPolicy.disableFixtures();
    SmartNestPalette.sync(SmartNestPalette.light);
  });
  for (final dark in [false, true]) {
    testWidgets('parent pages fit phone width: dark = $dark', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = DevelopmentRepository.create();
      addTearDown(repository.dispose);
      SmartNestPalette.sync(
        dark ? SmartNestPalette.dark : SmartNestPalette.light,
      );
      final failures = <String>[];
      final previousHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        debugPrint(details.toString());
        previousHandler!(details);
      };
      addTearDown(() => FlutterError.onError = previousHandler);
      for (final page in <Widget>[
        const ConversationInboxScreen(initialRole: UserRole.parent),
        const ChatDetailScreen(
          conversationId: 'conv_amaya_nethmi',
          forcedViewerRole: UserRole.parent,
        ),
        const AIAssistantHomeScreen(),
        const ChildDailyActivityScreen(),
        const ChildAttendanceHistoryScreen(),
        const MealsNutritionOverviewScreen(),
        const ParentHomeActivitySuggestionsScreen(),
        const ParentEventsCalendarScreen(),
        const ParentFeesPaymentScreen(),
        ChildDevelopmentDashboardScreen(repository: repository),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            home: page,
          ),
        );
        await tester.pumpAndSettle();
        if (page is ChatDetailScreen) {
          for (final bubble in tester.widgetList<MessageBubble>(
            find.byType(MessageBubble),
          )) {
            if (!bubble.isSentByMe || bubble.message.content.isEmpty) {
              continue;
            }
            final label = find.descendant(
              of: find.byWidget(bubble),
              matching: find.text(bubble.message.content),
            );
            final text = tester.widget<Text>(label);
            final decoration = tester
                .widgetList<Container>(
                  find.ancestor(of: label, matching: find.byType(Container)),
                )
                .map((container) => container.decoration)
                .whereType<BoxDecoration>()
                .firstWhere((decoration) => decoration.color != null);
            final foreground = text.style!.color!.computeLuminance();
            final background = decoration.color!.computeLuminance();
            final ratio =
                (foreground > background
                    ? foreground + 0.05
                    : background + 0.05) /
                (foreground > background
                    ? background + 0.05
                    : foreground + 0.05);
            expect(ratio, greaterThanOrEqualTo(4.5));
          }
        }
        final issue1 = tester.takeException();
        if (issue1 != null) {
          failures.add([page.runtimeType, issue1].join(': '));
        }
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -1800),
        );
        await tester.pumpAndSettle();
        final issue2 = tester.takeException();
        if (issue2 != null) {
          failures.add([page.runtimeType, issue2].join(': '));
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }
      expect(failures, isEmpty);
    });
  }
  testWidgets(
    'shortcut shows full labels at large text sizes and remains tappable',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
            child: Scaffold(
              body: ParentModuleTile(
                title: 'Meals & Nutrition',
                subtitle: 'Food & Hydration',
                icon: Icons.restaurant_rounded,
                color: SmartNestPalette.light.peach,
                backgroundColor: SmartNestPalette.light.peachTint,
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.widget<Text>(find.text('Meals & Nutrition')).maxLines,
        isNull,
      );
      await tester.tap(find.text('Meals & Nutrition'));
      expect(tapped, isTrue);
    },
  );
  testWidgets(
    'quick actions keep badges separate and full titles at phone and tablet widths',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final titles = [
        'Teacher Chat',
        'Daily Activities',
        'Attendance',
        'Meals & Diet',
        'Home Play',
        'Events & Calendar',
        'Fees & Payments',
        'Child Overview',
        'AI Buddy',
      ];
      var taps = 0;
      for (final width in [320.0, 390.0, 900.0]) {
        for (final dark in [false, true]) {
          await tester.binding.setSurfaceSize(Size(width, 1000));
          SmartNestPalette.sync(
            dark ? SmartNestPalette.dark : SmartNestPalette.light,
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 1000),
                  textScaler: const TextScaler.linear(1.6),
                ),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: QuickAccessGrid(
                        items: titles
                            .map(
                              (title) => QuickAccessItem(
                                title: title,
                                badgeText: 'Messages',
                                badgeColor: SmartNestPalette.light.sky,
                                badgeTextColor: Colors.white,
                                icon: Icons.forum_outlined,
                                iconColor: SmartNestPalette.light.sky,
                                iconBgColor: SmartNestPalette.light.skyTint,
                                onTap: () => taps++,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          for (final title in titles) {
            expect(tester.widget<Text>(find.text(title)).maxLines, isNull);
          }
          expect(find.byType(Positioned), findsNothing);
          await tester.tap(find.text('Teacher Chat'));
        }
      }
      expect(taps, 6);
    },
  );
}
