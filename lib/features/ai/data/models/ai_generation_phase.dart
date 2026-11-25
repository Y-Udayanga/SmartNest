/// Lifecycle of one demo generation.
///
/// Idle → Validating → Generating → Success, or Error.
enum AIGenerationPhase { idle, validating, generating, success, error }
