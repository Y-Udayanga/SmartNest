/// Exception thrown when authentication or validation fails in MockAuthRepository.
class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}
