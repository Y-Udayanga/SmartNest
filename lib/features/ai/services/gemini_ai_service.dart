import 'dart:developer' as developer;
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../../core/config/gemini_config.dart';
import '../data/models/ai_feature_type.dart';
import '../data/models/ai_request.dart';
import '../data/models/ai_result.dart';
import '../data/services/ai_service.dart';

/// Service powering the SmartNest AI Layer using the Google Gemini API.
///
/// Features supported:
/// 1. Lesson Planning (Preschool curriculum, duration, age groups, developmental goals)
/// 2. Daily Child Summaries (Warm parent updates, meal, nap, and activity summaries)
/// 3. Activity Generation (Sensory, motor skills, creative play)
/// 4. Robust Model Fallback Mechanism (cycles down supported models if primary encounters errors/rate-limits)
/// 5. Implements [AIService] interface for seamless drop-in integration with SmartNest UI.
class GeminiAiService implements AIService {
  final String _apiKey;
  final String _modelName;
  final List<String> _fallbackChain;

  GeminiAiService({
    String? apiKey,
    String? modelName,
    List<String>? fallbackChain,
  })  : _apiKey = apiKey ?? GeminiConfig.apiKey,
        _modelName = modelName ?? GeminiConfig.defaultModel,
        _fallbackChain = fallbackChain ?? GeminiConfig.fallbackChain;

  /// Whether an active Gemini API key is configured.
  bool get isConfigured => _apiKey.isNotEmpty && _apiKey != 'YOUR_GEMINI_API_KEY_HERE';

  /// Primary model identifier
  String get primaryModel => _modelName;

  /// Full fallback chain sequence
  List<String> get fallbackChain => List.unmodifiable(_fallbackChain);

  /// Executes content generation with automatic model fallback recovery.
  /// If the selected model encounters rate limits, 404s, or temporary downtime,
  /// it sequentially tries the remaining models in [_fallbackChain].
  Future<String> _generateWithFallback(String prompt) async {
    if (!isConfigured) {
      throw const AIServiceException(
        'Gemini API key is not configured. Please supply your API key in .env, '
        'lib/core/config/gemini_config.dart, or via --dart-define=GEMINI_API_KEY=YOUR_KEY.',
      );
    }

    // Sequence: Primary model first, followed by the rest of the fallback chain
    final modelsToTry = [
      _modelName,
      ..._fallbackChain.where((m) => m != _modelName),
    ];

    Object? lastError;

    for (final candidateModel in modelsToTry) {
      try {
        final model = GenerativeModel(
          model: candidateModel,
          apiKey: _apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            maxOutputTokens: 1024,
          ),
        );

        final response = await model.generateContent([Content.text(prompt)]);
        if (response.text != null && response.text!.trim().isNotEmpty) {
          return response.text!;
        }
      } catch (e) {
        lastError = e;
        developer.log(
          'Model "$candidateModel" failed with error: $e. Falling back to next available model in chain...',
          name: 'GeminiAiService',
        );
        // Continue loop to try next model in fallback list
      }
    }

    throw AIServiceException(
      'All Gemini models in fallback chain failed. Last error: $lastError',
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Lesson Planning Generation
  // ---------------------------------------------------------------------------

  /// Generates a comprehensive, pedagogical lesson plan for nursery / preschool.
  Future<String> generateLessonPlan({
    required String topic,
    required String ageGroup,
    required String duration,
    List<String> learningGoals = const [],
    String? specialNotes,
  }) async {
    final prompt = '''
You are an expert Early Childhood Educator and Preschool Curriculum Architect at SmartNest.
Generate a structured, engaging, and age-appropriate lesson plan:

- Topic / Theme: $topic
- Age Group: $ageGroup
- Duration: $duration
- Learning Objectives / Goals: ${learningGoals.isEmpty ? 'Social-emotional development, sensory exploration, and motor skills' : learningGoals.join(', ')}
${specialNotes != null ? '- Notes: $specialNotes' : ''}

Please format the response with the following sections clearly marked:
1. Lesson Overview & Objectives
2. Required Materials & Preparation
3. Circle Time & Introduction (10 mins)
4. Hands-on Sensory / Learning Activity
5. Movement & Music Break
6. Wrap-up & Reflection
7. Teacher Tips for Inclusion & Safety
''';

    return await _generateWithFallback(prompt);
  }

  // ---------------------------------------------------------------------------
  // 2. Daily Child Summaries for Parents
  // ---------------------------------------------------------------------------

  /// Generates an empathetic, engaging daily summary narrative for parents.
  Future<String> generateDailySummary({
    required String childName,
    required List<String> activities,
    required String mood,
    String? meals,
    String? naps,
    String? highlights,
  }) async {
    final prompt = '''
You are a warm, loving nursery teacher at SmartNest writing a daily update for $childName's parents.
Craft an uplifting, personal, and informative daily report based on:

- Child: $childName
- Overall Mood: $mood
- Activities done today: ${activities.join(', ')}
${meals != null ? '- Meals & Nutrition: $meals' : ''}
${naps != null ? '- Rest & Nap Time: $naps' : ''}
${highlights != null ? '- Special Moments: $highlights' : ''}

Tone: Warm, encouraging, reassuring, and professional.
Include:
- A warm greeting
- Key developmental wins of the day
- Social interactions & highlights
- A sweet sign-off
''';

    return await _generateWithFallback(prompt);
  }

  // ---------------------------------------------------------------------------
  // 3. Activity Generation
  // ---------------------------------------------------------------------------

  /// Generates preschool activity suggestions tailored to developmental domains.
  Future<String> generateActivitySuggestions({
    required String developmentalArea,
    required String ageGroup,
    String? materialsAvailable,
    String? environment, // 'Indoor', 'Outdoor', 'Classroom'
  }) async {
    final prompt = '''
You are an innovative preschool activity designer at SmartNest.
Create 3 fun, safe, hands-on learning activities for preschoolers:

- Developmental Area: $developmentalArea
- Age Group: $ageGroup
- Materials Available: ${materialsAvailable ?? 'Everyday classroom items, paper, crayons, sensory blocks'}
- Environment: ${environment ?? 'Indoor Classroom'}

For each activity, provide:
1. Activity Title & Catchy Emoji
2. Step-by-Step Instructions
3. Key Developmental Benefit
4. Safety & Clean-up Tip
''';

    return await _generateWithFallback(prompt);
  }

  // ---------------------------------------------------------------------------
  // 4. AIService implementation for SmartNest UI
  // ---------------------------------------------------------------------------

  @override
  Future<AIResult> generate(AIRequest request) async {
    if (!isConfigured) {
      throw const AIServiceException(
        'Gemini API Key is not set. Please provide a GEMINI_API_KEY in .env or gemini_config.dart to generate live AI results.',
      );
    }

    try {
      final prompt = '''
You are the SmartNest AI Preschool Copilot.
User Request Type: ${request.type.title}
Prompt: ${request.prompt}
Parameters: ${request.parameters}

Please provide an organized response with clear headings and bullet points suitable for preschool teachers and parents.
''';

      final text = await _generateWithFallback(prompt);
      final sections = _parseSections(text);

      return AIResult(
        id: 'gemini_${DateTime.now().millisecondsSinceEpoch}',
        requestId: request.id,
        type: request.type,
        title: '${request.type.title} (Gemini AI)',
        content: text,
        sections: sections,
        createdAt: DateTime.now(),
        mockStatus: AIMockStatus.generated,
        isSaved: false,
        ownerUserId: request.ownerUserId,
        promptSnapshot: request.prompt,
        parameters: request.parameters,
      );
    } catch (e) {
      throw AIServiceException('Gemini AI generation failed: $e');
    }
  }

  List<AIResultSection> _parseSections(String text) {
    final lines = text.split('\n');
    final List<AIResultSection> sections = [];
    String currentHeading = 'Overview';
    final List<String> currentBullets = [];
    final StringBuffer currentBody = StringBuffer();

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('##') || trimmed.startsWith('**') && trimmed.endsWith('**') && trimmed.length < 50) {
        if (currentBody.isNotEmpty || currentBullets.isNotEmpty) {
          sections.add(AIResultSection(
            heading: currentHeading,
            body: currentBody.toString().trim(),
            bullets: List.unmodifiable(currentBullets),
          ));
          currentBody.clear();
          currentBullets.clear();
        }
        currentHeading = trimmed.replaceAll('#', '').replaceAll('*', '').trim();
      } else if (trimmed.startsWith('- ') || trimmed.startsWith('* ') || RegExp(r'^\d+\. ').hasMatch(trimmed)) {
        currentBullets.add(trimmed.replaceFirst(RegExp(r'^[-*]\s+|\d+\.\s+'), ''));
      } else if (trimmed.isNotEmpty) {
        currentBody.writeln(trimmed);
      }
    }

    if (currentBody.isNotEmpty || currentBullets.isNotEmpty) {
      sections.add(AIResultSection(
        heading: currentHeading,
        body: currentBody.toString().trim(),
        bullets: List.unmodifiable(currentBullets),
      ));
    }

    return sections;
  }
}
