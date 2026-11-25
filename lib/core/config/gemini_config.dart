/// Configuration and Model Definitions for Google Gemini AI in SmartNest.
///
/// This file manages:
/// 1. The Gemini API Key resolution (via compile-time --dart-define or local constant).
/// 2. Supported Gemini models with descriptions.
/// 3. The fallback sequence when a specific model encounters rate limits or errors.
library;

enum GeminiModelType {
  gemini38Flash(
    'gemini-3.8-flash',
    'Flagship flash model, advanced reasoning & lowest latency',
  ),
  gemini37Flash(
    'gemini-3.7-flash',
    'Hybrid speed & deep reasoning',
  ),
  gemini36Flash(
    'gemini-3.6-flash',
    'High-efficiency flash reasoning model',
  ),
  gemini35Flash(
    'gemini-3.5-flash',
    'Reliable high-throughput flash model',
  ),
  gemini3Flash(
    'gemini-3-flash',
    'Third-gen foundation flash model',
  ),
  gemini35FlashLite(
    'gemini-3.5-flash-lite',
    'Ultra-lightweight, extreme response speed',
  ),
  gemini31FlashLite(
    'gemini-3.1-flash-lite',
    'Next-gen compact flash model',
  ),
  gemini25FlashLite(
    'gemini-2.5-flash-lite',
    'High efficiency lightweight flash',
  );

  final String modelId;
  final String description;

  const GeminiModelType(this.modelId, this.description);

  static GeminiModelType fromModelId(String id) {
    return GeminiModelType.values.firstWhere(
      (m) => m.modelId == id,
      orElse: () => GeminiModelType.gemini38Flash,
    );
  }
}

class GeminiConfig {
  // ===========================================================================
  // 🔑 GEMINI API KEY LOCATION #1
  // ===========================================================================
  // If you do not pass `--dart-define=GEMINI_API_KEY=your_key` during build/run,
  // replace the string below with your real Gemini API key from Google AI Studio:
  // https://aistudio.google.com/app/apikey
  static const String localApiKey = 'AQ.Ab8RN6LSW_K_9886a9asbGESPbH1dT1fAr_p6nO34RuKu0s5-w';

  /// Resolves the active API key:
  /// 1. Prioritizes environment flag (`--dart-define=GEMINI_API_KEY=...`)
  /// 2. Falls back to [localApiKey] constant above.
  static String get apiKey {
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    if (envKey.isNotEmpty) {
      return envKey;
    }
    return localApiKey;
  }

  /// Flagship default model
  static const String defaultModel = 'gemini-3.8-flash';

  /// Ordered fallback chain for automatic model recovery.
  /// If the primary model fails or encounters rate-limits/unavailability,
  /// the service automatically moves down this list.
  static const List<String> fallbackChain = [
    'gemini-3.8-flash',
    'gemini-3.7-flash',
    'gemini-3.6-flash',
    'gemini-3.5-flash',
    'gemini-3-flash',
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
    'gemini-2.5-flash-lite',
    'gemini-1.5-flash', // safety net fallback
  ];
}
