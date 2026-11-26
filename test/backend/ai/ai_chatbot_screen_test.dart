import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_client.dart';
import 'package:smartnest/features/ai/data/services/firebase_ai_callable_client.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_chatbot_screen.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';

void main() {
  setUp(() {
    AiAccountSession.instance.useTrustedSession();
    AiAccountSession.instance.applyTrustedClaims(
      uid: 'chat_parent',
      roleClaim: 'parent',
      nurseryClaim: 'nursery_a',
    );
  });
  testWidgets(
    'chat sends the typed question to the callable and shows only the returned reply',
    (tester) async {
      final pending = Completer<Object?>();
      Map<String, Object?>? sent;
      final assistant = AIController.inject(
        GeminiAiService(
          gateway: CallableAiGenerationGateway(
            client: FirebaseAiCallableClient(
              invoke: (name, data) {
                expect(name, 'generateAi');
                sent = data;
                return pending.future;
              },
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: AIChatbotScreen(assistant: assistant)),
      );
      await tester.enterText(
        find.byKey(const Key('chatbot-input')),
        'How can I make story time engaging?',
      );
      await tester.tap(find.byKey(const Key('chatbot-send')));
      await tester.pump();
      expect(sent?['feature'], 'assistantChat');
      expect(sent?['prompt'], contains('How can I make story time engaging?'));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      pending.complete({
        'requestId': 'ai_req_chat_live',
        'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
        'modelUsed': 'gemini-2.5-flash',
        'generationState': 'completed',
        'output': '## Story time\nInvite children to choose a character and repeat its sound.',
      });
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Invite children to choose a character and repeat its sound.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Demo'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      assistant.dispose();
    },
  );
}
