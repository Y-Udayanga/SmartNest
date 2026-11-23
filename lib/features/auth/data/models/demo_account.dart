import 'user_role.dart';

/// Predefined demonstration account fixture for testing and developer preview.
/// Conforms to SmartNest Prompt 3 specifications.
class DemoAccount {
  final String email;
  final String password;
  final UserRole role;
  final String label;
  final String userName;
  final String subtitle;
  final String avatarEmoji;

  const DemoAccount({
    required this.email,
    required this.password,
    required this.role,
    required this.label,
    required this.userName,
    required this.subtitle,
    required this.avatarEmoji,
  });
}
