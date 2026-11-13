import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_request.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';

void main() {
  Map<String, Object?> payload({
    String feature = 'teacherCopilot',
    String prompt = 'Plan a fun counting lesson for circle time',
    String ageBand = '3–4 years',
    Map<String, Object?> extra = const {},
  }) {
    return {'feature': feature, 'prompt': prompt, 'ageBand': ageBand, ...extra};
  }

  VerifiedAiCaller caller({
    UserRole? role = UserRole.teacher,
    String? nurseryId = 'nursery_a',
    String uid = 'uid_teacher',
  }) {
    return VerifiedAiCaller(uid: uid, role: role, nurseryId: nurseryId);
  }

  test('the callable matrix matches the screen access rules', () {
    expect(aiCallableAccessMatchesFeatureAccess(), isTrue);
    expect(
      AiCallableContract.approvedModels,
      isNot(contains('gemini-1.5-flash')),
    );
    expect(AiCallableContract.geminiSecretName, 'GEMINI_API_KEY');
  });

  test('rejects an oversized prompt', () {
    final decision = AiCallableContract.evaluate(
      payload(prompt: 'a' * 801),
      caller(),
    );

    expect(decision.ok, isFalse);
    expect(decision.reason, 'oversized_prompt');
    expect(decision.code, 'invalid-argument');
  });

  test('accepts a prompt at the 800 character bound for an allowed role', () {
    final decision = AiCallableContract.evaluate(
      payload(prompt: 'a' * 800),
      caller(),
    );

    expect(decision.ok, isTrue);
    expect(decision.prompt, 'a' * 800);
    expect(decision.ageBand, '3–4 years');
  });

  test('rejects unexpected fields and caller-supplied identity', () {
    const fields = [
      'role',
      'nurseryId',
      'studentId',
      'ownerUid',
      'authorUid',
      'uid',
      'apiKey',
      'childName',
      'setting',
      'requestId',
    ];

    for (final field in fields) {
      final decision = AiCallableContract.evaluate(
        payload(extra: {field: 'caller-supplied'}),
        caller(),
      );
      expect(decision.ok, isFalse, reason: field);
      expect(decision.reason, 'unexpected_field', reason: field);
      expect(decision.code, 'invalid-argument', reason: field);
    }
  });

  test('rejects unauthorized role and feature combinations', () {
    final cases = [
      (role: UserRole.parent, feature: 'teacherCopilot'),
      (role: UserRole.teacher, feature: 'parentCoaching'),
      (role: UserRole.admin, feature: 'activityGeneration'),
      (role: UserRole.admin, feature: 'teacherCopilot'),
      (role: null, feature: 'storyGeneration'),
    ];

    for (final entry in cases) {
      final decision = AiCallableContract.evaluate(
        payload(feature: entry.feature),
        caller(role: entry.role),
      );
      expect(decision.ok, isFalse, reason: entry.feature);
      expect(decision.reason, 'unauthorized_feature', reason: '${entry.role}');
      expect(decision.code, 'permission-denied');
    }
  });

  test('a body role cannot upgrade a parent to the teacher copilot', () {
    final decision = AiCallableContract.evaluate(
      payload(extra: const {'role': 'teacher'}),
      caller(role: UserRole.parent),
    );

    expect(decision.reason, 'unexpected_field');
  });

  test('unknown role claims are not coerced to parent', () {
    final parsed = VerifiedAiCaller.fromClaims(
      uid: 'uid_1',
      role: 'administrator',
      nurseryId: 'nursery_a',
    );

    expect(parsed.role, isNull);
    final decision = AiCallableContract.evaluate(
      payload(feature: 'parentCoaching'),
      parsed,
    );
    expect(decision.reason, 'unauthorized_feature');
  });

  test('requires a verified nursery claim and a signed-in uid', () {
    final missingTenant = AiCallableContract.evaluate(
      payload(feature: 'activityGeneration'),
      caller(role: UserRole.parent, nurseryId: ' '),
    );
    final signedOut = AiCallableContract.evaluate(
      payload(feature: 'activityGeneration'),
      null,
    );

    expect(missingTenant.reason, 'missing_tenant');
    expect(signedOut.reason, 'unauthenticated');
    expect(signedOut.code, 'unauthenticated');
  });

  test('rejects health details and personal names', () {
    final health = AiCallableContract.validatePayload(
      payload(prompt: 'Plan a lesson about medication safety'),
    );
    final named = AiCallableContract.validatePayload(
      payload(prompt: 'My name is Asha and I want a song'),
    );
    final mail = AiCallableContract.validatePayload(
      payload(prompt: 'Email the plan to parent@example.com today'),
    );

    expect(health.reason, 'health_data');
    expect(named.reason, 'personal_data');
    expect(mail.reason, 'personal_data');
  });

  test('normalizes hyphen age bands and trims the prompt', () {
    final decision = AiCallableContract.validatePayload(
      payload(prompt: '  Plan a counting game  ', ageBand: '3-4 years'),
    );

    expect(decision.ok, isTrue);
    expect(decision.prompt, 'Plan a counting game');
    expect(decision.ageBand, '3–4 years');
  });

  test('the live payload drops account ids and extra form fields', () {
    final request = AIRequest.create(
      type: AIFeatureType.activityGeneration,
      prompt: 'Suggest a color-learning activity',
      ownerUserId: 'user_parent_01',
      parameters: const {
        'ageBand': '3-5 years',
        'setting': 'Indoor',
        'childName': 'Amaya',
      },
    );

    final body = AiCallableContract.payloadFor(request);

    expect(body.keys.toList()..sort(), ['ageBand', 'feature', 'prompt']);
    expect(body['feature'], 'activityGeneration');
    expect(body['ageBand'], '3–5 years');
    expect(body.containsKey('ownerUserId'), isFalse);
    expect(body.containsKey('childName'), isFalse);
    expect(body.toString(), isNot(contains('Amaya')));
  });

  test('rejects an age band outside the nursery list', () {
    final decision = AiCallableContract.validatePayload(
      payload(ageBand: '1–2 years'),
    );

    expect(decision.reason, 'invalid_age_band');
  });
}
