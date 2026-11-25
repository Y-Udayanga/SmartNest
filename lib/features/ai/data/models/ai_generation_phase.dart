/// Lifecycle of one generation.
///
/// Idle → Validating → Generating → Success, or Error.
/// [AiAssistantStatus] carries the user-facing outcome, including empty,
/// authentication, permission, offline, timeout, and unavailable.
enum AIGenerationPhase { idle, validating, generating, success, error }

/// States the assistant screens can explain without inventing a result.
enum AiAssistantStatus {
  idle,
  loading,
  generating,
  success,
  empty,
  unauthenticated,
  permissionDenied,
  offline,
  timeout,
  unavailable,
  error,
}
