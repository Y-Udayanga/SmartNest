import '../data/contracts/activity_story.dart';
import '../data/contracts/parent_guidance.dart';
import '../data/contracts/ai_callable_contract.dart';
import '../data/contracts/ai_generation_gateway.dart';
import '../data/contracts/teacher_lesson_plan.dart';
import '../data/models/ai_feature_type.dart';
import '../data/models/ai_ids.dart';
import '../data/models/ai_request.dart';
import '../data/models/ai_result.dart';
import '../data/services/ai_service.dart';

/// Live assistant adapter.
///
/// A configured [AiGenerationGateway] must call the `generateAi` Cloud Function.
/// This class does not construct a client model and does not read a compile-time
/// key. The default gateway fails closed when that function is not bound.
class GeminiAiService implements AIService {
  final AiGenerationGateway _gateway;

  GeminiAiService({AiGenerationGateway? gateway})
    : _gateway = gateway ?? const UnavailableAiGenerationGateway();

  bool get isReady => _gateway.isReady;

  @override
  Future<AIResult> generate(AIRequest request) async {
    if (request.type == AIFeatureType.parentCoaching) {
      final redirect = ParentGuidance.redirectFor(request.prompt);
      if (redirect != null) {
        return AIResult(
          id: AIIds.next('ai_res'),
          requestId: 'ai_req_redirect',
          type: request.type,
          title: 'Please talk with someone who can help',
          content: redirect.message,
          sections: redirect.sections,
          createdAt: DateTime.now(),
          mockStatus: AIMockStatus.generated,
          isSaved: false,
          ownerUserId: request.ownerUserId,
          promptSnapshot: 'Redirected question',
          parameters: const {},
          isSafetyRedirect: true,
          fromCallable: true,
        );
      }
    }

    final decision = AiCallableContract.validatePayload(
      AiCallableContract.payloadFor(request),
    );
    if (!decision.ok) {
      throw AIServiceException(decision.message);
    }

    final response = await _gateway.generate(
      AiCallableRequest(
        feature: decision.feature!.name,
        prompt: decision.prompt!,
        ageBand: decision.ageBand!,
      ),
    );
    final completed = _requireCompleted(response);
    final lesson = request.type == AIFeatureType.teacherCopilot
        ? TeacherLessonPlan.parse(completed.output!.trim(), decision.ageBand!)
        : null;
    if (lesson != null && (!lesson.ok || lesson.plan == null)) {
      throw AIServiceException(lesson.message);
    }
    final activity = request.type == AIFeatureType.activityGeneration
        ? NurseryActivity.parse(
            completed.output!.trim(),
            decision.ageBand!,
            decision.prompt!,
          )
        : null;
    if (activity != null && (!activity.ok || activity.activity == null)) {
      throw AIServiceException(activity.message);
    }
    final story = request.type == AIFeatureType.storyGeneration
        ? NurseryStory.parse(
            completed.output!.trim(),
            decision.ageBand!,
            decision.prompt!,
          )
        : null;
    if (story != null && (!story.ok || story.story == null)) {
      throw AIServiceException(story.message);
    }
    final guidance = request.type == AIFeatureType.parentCoaching
        ? ParentGuidance.parse(completed.output!.trim(), decision.ageBand!)
        : null;
    if (guidance != null && (!guidance.ok || guidance.guidance == null)) {
      throw AIServiceException(guidance.message);
    }
    return AIResult(
      id: AIIds.next('ai_res'),
      requestId: completed.requestId,
      type: request.type,
      title:
          lesson?.plan?.title ??
          activity?.activity?.title ??
          story?.story?.title ??
          guidance?.guidance?.topic ??
          request.type.title,
      content:
          lesson?.canonical ??
          activity?.activity?.objective ??
          story?.story?.text ??
          guidance?.guidance?.topic ??
          completed.output!.trim(),
      sections:
          lesson?.plan?.sections ??
          activity?.activity?.sections ??
          story?.story?.sections ??
          guidance?.guidance?.sections ??
          const [],
      createdAt: DateTime.now(),
      mockStatus: AIMockStatus.generated,
      isSaved: false,
      ownerUserId: request.ownerUserId,
      promptSnapshot: decision.prompt!,
      parameters: request.parameters,
      fromCallable: true,
    );
  }

  AiCallableResponse _requireCompleted(AiCallableResponse response) {
    if (response.generationState != AiGenerationState.completed) {
      throw const AIServiceException(
        'The assistant is not available right now. Please try again later.',
        kind: AiFailureKind.unavailable,
      );
    }
    final model = response.modelUsed?.trim();
    final output = response.output?.trim() ?? '';
    if (output.isEmpty) {
      throw const AIServiceException(
        'The assistant returned an empty response. Nothing was saved.',
        kind: AiFailureKind.empty,
      );
    }
    if (model == null || !AiCallableContract.approvedModels.contains(model)) {
      throw const AIServiceException(
        'The assistant could not use an approved model.',
      );
    }
    if (!response.requestId.startsWith('ai_req_')) {
      throw const AIServiceException(
        'The assistant response could not be read.',
      );
    }
    if (response.safetyInstructions !=
        AiCallableContract.educationalSafetyInstructions) {
      throw const AIServiceException(
        'The assistant response could not be read.',
      );
    }
    return response;
  }
}
