import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_result_record.dart';
import 'package:smartnest/features/ai/data/services/ai_service.dart';

void main() {
  const tail = 'UNIQUE-TAIL-77';

  test('the prompt summary drops private text and stays short', () {
    final summary = AiResultRecord.summarizePrompt(
      'Mail parent@example.com about a developmental delay and IQ 120. '
      'Plan a counting game for circle time with large cups. $tail',
    );

    expect(summary.length, lessThanOrEqualTo(80));
    expect(summary, isNot(contains('parent@example.com')));
    expect(summary, isNot(contains('developmental delay')));
    expect(RegExp(r'\bIQ\b', caseSensitive: false).hasMatch(summary), isFalse);
    expect(summary, isNot(contains(tail)));
    expect(
      AiResultRecord.outputIsStorable(
        'This child has a developmental delay and IQ 120.',
      ),
      isFalse,
    );
    expect(
      AiResultRecord.outputIsStorable('Count three large cups together.'),
      isTrue,
    );
  });

  test('result commands do not carry owner, role, or prompt text', () async {
    final deleteBody = AiResultRecord.deleteDraft('ai_res_testdraft1');
    final approveBody = AiResultRecord.approvePublish('ai_res_testdraft1');
    final cancelBody = AiResultRecord.cancel('ai_req_fixed-cancel');

    expect(AiResultRecord.isClosed(deleteBody, {'resultId'}), isTrue);
    expect(AiResultRecord.isClosed(approveBody, {'resultId'}), isTrue);
    expect(AiResultRecord.isClosed(cancelBody, {'requestId'}), isTrue);
    expect(deleteBody.keys, isNot(contains('ownerUid')));
    expect(approveBody.keys, isNot(contains('role')));
    expect(cancelBody.keys, isNot(contains('prompt')));

    const gateway = UnavailableAiResultGateway();
    expect(gateway.isReady, isFalse);
    await expectLater(
      gateway.deleteDraft('ai_res_testdraft1'),
      throwsA(isA<AIServiceException>()),
    );
  });
}
