import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/mock_ai_service.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_teacher_copilot_screen.dart';
import 'package:smartnest/features/ai/presentation/session/ai_copilot_session.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  setUp(() async {
    AIResultRepository.instance.resetSession();
    AICopilotSession.instance.reset();
    AIController.instance.reset();
    MockAIService.instance.delay = Duration.zero;
    await MockAuthRepository.instance.logout();
  });

  Future<void> pumpCopilot(WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(900, 2800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AITeacherCopilotScreen()));
    await tester.pump();
  }

  testWidgets('teacher sees the copilot header, chips, and classroom context', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    await pumpCopilot(tester);

    expect(find.text('AI Teacher Copilot'), findsWidgets);
    expect(find.text('Your creative classroom companion!'), findsOneWidget);
    expect(find.text('Demonstration'), findsWidgets);
    expect(find.text('Create a counting lesson'), findsOneWidget);
    expect(find.text('Little Explorers'), findsOneWidget);
    expect(find.text('Teaching context'), findsOneWidget);
  });

  testWidgets('empty send shows validation and does not create a result', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    await pumpCopilot(tester);

    await tester.ensureVisible(find.byKey(const Key('ai-send-button')));
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();

    expect(find.textContaining('Add a few words'), findsOneWidget);
    expect(AIResultRepository.instance.results, isEmpty);
  });

  testWidgets(
    'a quick prompt fills the composer and a send returns a counting plan',
    (tester) async {
      await MockAuthRepository.instance.demoLoginAsRole(
        UserRole.teacher,
        delay: Duration.zero,
      );
      await pumpCopilot(tester);

      await tester.ensureVisible(
        find.byKey(const ValueKey('copilot-chip-Create a counting lesson')),
      );
      await tester.tap(
        find.byKey(const ValueKey('copilot-chip-Create a counting lesson')),
      );
      await tester.pump();

      final field = tester.widget<TextField>(
        find.byKey(const Key('ai-composer-field')),
      );
      expect(
        field.controller!.text,
        'Suggest a fun counting activity for four-year-olds.',
      );

      await tester.tap(find.byKey(const Key('ai-send-button')));
      await tester.pump();
      await tester.pump();

      expect(find.text('Counting with Colorful Blocks'), findsOneWidget);
      expect(find.text('Age group: 3–4 years'), findsOneWidget);
      expect(
        find.textContaining('Match the blocks to number cards.'),
        findsOneWidget,
      );
      expect(AIResultRepository.instance.results, hasLength(1));
    },
  );

  testWidgets('refinement and save update the shared result', (tester) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    await pumpCopilot(tester);

    _composerFill(
      tester,
      'Suggest a fun counting activity for four-year-olds.',
    );
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();
    await tester.pump();

    final firstId = AIResultRepository.instance.results.single.id;
    await _tapKey(tester, Key('copilot-refine-simpler-$firstId'));
    await tester.pump();

    expect(find.text('Counting to Three Together'), findsOneWidget);
    expect(find.text('Make it simpler'), findsWidgets);
    expect(AIResultRepository.instance.results, hasLength(2));

    final savedId = AIResultRepository.instance.results.first.id;
    await _tapKey(tester, Key('copilot-save-$savedId'));

    expect(AIResultRepository.instance.find(savedId)!.isSaved, isTrue);

    await _tapKey(tester, Key('copilot-save-$savedId'));
    expect(AIResultRepository.instance.find(savedId)!.isSaved, isFalse);
  });

  testWidgets('use in lesson planner opens an unsaved draft', (tester) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    await pumpCopilot(tester);

    _composerFill(
      tester,
      'Suggest a fun counting activity for four-year-olds.',
    );
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();
    await tester.pump();

    final id = AIResultRepository.instance.results.single.id;
    final plansBefore = _planCount();
    await _tapKey(tester, Key('copilot-planner-$id'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.textContaining('Nothing is saved until you choose Save.'),
      findsOneWidget,
    );
    final titles = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.controller?.text);
    expect(titles, contains('Counting with Colorful Blocks'));
    expect(_planCount(), plansBefore);
  });

  testWidgets('a parent account cannot use the teacher copilot', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpCopilot(tester);

    expect(find.text('Teacher account needed'), findsOneWidget);
    expect(find.byKey(const Key('ai-send-button')), findsNothing);
  });
}

void _composerFill(WidgetTester tester, String text) {
  tester
          .widget<TextField>(find.byKey(const Key('ai-composer-field')))
          .controller!
          .text =
      text;
}

int _planCount() => MockTeacherRepository.instance.lessonPlans.length;

Future<void> _tapKey(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  final scrollable = Scrollable.maybeOf(tester.element(finder));
  final top = tester.getTopLeft(finder);
  final viewportHeight = tester.getSize(find.byType(Scaffold).first).height;
  if (scrollable != null && top.dy > viewportHeight - 80) {
    scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
    await tester.pump();
  }
  await tester.tap(finder);
  await tester.pump();
}
