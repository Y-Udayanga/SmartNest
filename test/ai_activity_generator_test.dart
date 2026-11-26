import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/mock_ai_service.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_activity_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/session/ai_activity_session.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  setUp(() async {
    AiAccountSession.instance.useDemonstration();
    AIController.instance.debugUseService(MockAIService.instance);
    AIResultRepository.instance.resetSession();
    AIActivitySession.instance.reset();
    AIController.instance.reset();
    MockAIService.instance.delay = Duration.zero;
    await MockAuthRepository.instance.logout();
  });

  Future<void> pumpGenerator(WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(900, 2800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: AIActivityGeneratorScreen()),
    );
    await tester.pump();
  }

  testWidgets('parent sees the activity form and home defaults', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpGenerator(tester);

    expect(find.text('AI Activity Generator'), findsWidgets);
    expect(find.text('Turn little ideas into big adventures!'), findsOneWidget);
    expect(find.text('Demonstration'), findsWidgets);
    expect(find.text('Creativity'), findsWidgets);
    expect(find.text('Sensory Exploration'), findsOneWidget);
    expect(find.text('Generate My Activity'), findsOneWidget);
    expect(AIActivitySession.instance.location, 'Home');
    expect(AIActivitySession.instance.ageBand, '4–5 years');
    expect(
      AIActivitySession.instance.materials,
      containsAll(['Paper', 'Crayons']),
    );
  });

  testWidgets('clearing materials blocks generation', (tester) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpGenerator(tester);

    await tester.tap(find.byKey(const ValueKey('activity-material-Paper')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('activity-material-Crayons')));
    await tester.pump();
    await _tapGenerate(tester);
    await tester.pump();

    expect(find.textContaining('Choose materials'), findsOneWidget);
    expect(AIResultRepository.instance.results, isEmpty);
  });

  testWidgets('selectors change the demo activity and results can be saved', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpGenerator(tester);

    await tester.tap(find.byKey(const ValueKey('activity-age-2–3 years')));
    await tester.pump();
    await _tapGenerate(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Two-Color Scarf Hunt'), findsWidgets);
    expect(find.text('AI Results & Recommendations'), findsWidgets);
    expect(AIResultRepository.instance.results, hasLength(1));

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const Key('activity-preview')), findsOneWidget);
    expect(find.text('10–15 minutes'), findsWidgets);

    final id = AIResultRepository.instance.results.single.id;
    await tester.tap(find.byKey(Key('activity-save-$id')));
    await tester.pump();
    expect(AIResultRepository.instance.find(id)!.isSaved, isTrue);

    await tester.tap(find.byKey(Key('activity-refine-simpler-$id')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Simpler Creativity Play'), findsWidgets);
    expect(AIResultRepository.instance.results, hasLength(2));
  });

  testWidgets('outdoor nature is a different plan from the home default', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpGenerator(tester);

    await tester.tap(find.byKey(const ValueKey('activity-category-Nature')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('activity-location-Outdoors')));
    await tester.pump();
    await _tapGenerate(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Garden Look and Listen'), findsWidgets);
    expect(find.text('Rainbow Treasure Hunt'), findsNothing);
  });

  testWidgets('a teacher can open an unsaved lesson draft', (tester) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    await pumpGenerator(tester);

    expect(AIActivitySession.instance.location, 'Classroom');
    await tester.tap(find.byKey(const ValueKey('activity-location-Home')));
    await tester.pump();
    await _tapGenerate(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final id = AIResultRepository.instance.results.single.id;
    final plansBefore = MockTeacherRepository.instance.lessonPlans.length;
    await tester.ensureVisible(find.byKey(Key('activity-planner-$id')));
    await tester.tap(find.byKey(Key('activity-planner-$id')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.textContaining('Nothing is saved until you choose Save.'),
      findsOneWidget,
    );
    expect(MockTeacherRepository.instance.lessonPlans.length, plansBefore);
  });

  testWidgets('home ideas keep the demo title without adding an activity', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpGenerator(tester);

    await _tapGenerate(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final id = AIResultRepository.instance.results.single.id;
    await tester.tap(find.byKey(Key('activity-home-$id')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.textContaining('Demo idea to try: Rainbow Treasure Hunt'),
      findsOneWidget,
    );
  });

  testWidgets('an administrator cannot generate activities', (tester) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.admin,
      delay: Duration.zero,
    );
    await pumpGenerator(tester);

    expect(find.text('Parent or teacher account needed'), findsOneWidget);
    expect(find.byKey(const Key('ai-generate-button')), findsNothing);
  });
}

Future<void> _tapGenerate(WidgetTester tester) async {
  final finder = find.byKey(const Key('ai-generate-button'));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
}
