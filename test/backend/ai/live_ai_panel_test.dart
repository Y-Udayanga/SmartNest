import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_request.dart';
import 'package:smartnest/features/ai/data/models/ai_result.dart';
import 'package:smartnest/features/ai/data/services/ai_service.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/widgets/live_ai_panel.dart';

class _PendingService implements AIService {
  final pending = Completer<AIResult>();
  @override
  Future<AIResult> generate(AIRequest request) => pending.future;
}

void main() {
  setUp(() {
    AiAccountSession.instance.useTrustedSession();
    AiAccountSession.instance.applyTrustedClaims(
      uid: 'live_admin',
      roleClaim: 'admin',
      nurseryClaim: 'nursery_a',
    );
  });

  Future<void> pumpPanel(WidgetTester tester, AIController controller) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LiveAiPanel(
              title: 'Nursery insights',
              type: AIFeatureType.adminInsights,
              contextKey: 'current-totals',
              prompt: () => 'Review current nursery totals',
              parameters: const {'ageBand': '3–5 years'},
              source: 'test-live',
              assistant: controller,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'renders the returned answer and model after genuine pending work',
    (tester) async {
      final service = _PendingService();
      final controller = AIController.inject(service);
      await pumpPanel(tester, controller);
      await tester.tap(find.byKey(const ValueKey('test-live-generate')));
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      service.pending.complete(
        AIResult(
          id: 'live-result',
          requestId: 'live-request',
          type: AIFeatureType.adminInsights,
          title: 'Current nursery overview',
          content:
              '## Overview\nThe supplied totals contain no student records.',
          sections: const [],
          createdAt: DateTime(2026, 11, 16),
          mockStatus: AIMockStatus.generated,
          isSaved: false,
          ownerUserId: 'live_admin',
          promptSnapshot: 'Review current nursery totals',
          fromCallable: true,
          modelUsed: 'provider-model',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('The supplied totals contain no student records.'),
        findsOneWidget,
      );
      expect(find.textContaining('provider-model'), findsOneWidget);
      expect(find.textContaining('Demo'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('provider failures remain errors without a sample answer', (
    tester,
  ) async {
    final service = _PendingService();
    await pumpPanel(tester, AIController.inject(service));
    await tester.tap(find.byKey(const ValueKey('test-live-generate')));
    await tester.pump();
    service.pending.completeError(
      const AIServiceException('The AI provider needs additional credits.'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('The AI provider needs additional credits.'),
      findsOneWidget,
    );
    expect(find.byType(LiveAiResponse), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching accounts discards a late response', (tester) async {
    final service = _PendingService();
    await pumpPanel(tester, AIController.inject(service));
    await tester.tap(find.byKey(const ValueKey('test-live-generate')));
    await tester.pump();
    AiAccountSession.instance.applyTrustedClaims(
      uid: 'other_admin',
      roleClaim: 'admin',
      nurseryClaim: 'nursery_b',
    );
    service.pending.complete(
      AIResult(
        id: 'late',
        requestId: 'late',
        type: AIFeatureType.adminInsights,
        title: 'Private old response',
        content: 'Old account information',
        sections: const [],
        createdAt: DateTime.now(),
        mockStatus: AIMockStatus.generated,
        isSaved: false,
        ownerUserId: 'live_admin',
        promptSnapshot: '',
        fromCallable: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Private old response'), findsNothing);
    expect(find.byType(LiveAiResponse), findsNothing);
  });
}
