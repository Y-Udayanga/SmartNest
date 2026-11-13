import '../../../data/mock/mock_parent_data.dart';
import '../../auth/data/models/user_role.dart';
import '../../auth/data/repositories/mock_auth_repository.dart';
import '../data/models/ai_feature_type.dart';

/// Reads the signed-in mock user for greeting and non-identifying options.
///
/// Age band is a broad range used to keep activities suitable. Child names,
/// health details, and contact data are not placed on AI requests.
class AIAudienceContext {
  static UserRole? get role => MockAuthRepository.instance.currentUser?.role;

  static String? get userId => MockAuthRepository.instance.currentUser?.id;

  static String get displayName {
    final name = MockAuthRepository.instance.currentUser?.fullName.trim();
    if (name == null || name.isEmpty) return 'there';
    return name.split(' ').first;
  }

  static String get avatarEmoji {
    final emoji = MockAuthRepository.instance.currentUser?.avatarEmoji;
    if (emoji == null || emoji.isEmpty) return '👤';
    return emoji;
  }

  /// Broad age band for the linked child, or a preschool default.
  static String defaultAgeBand() {
    final user = MockAuthRepository.instance.currentUser;
    if (user == null ||
        user.role != UserRole.parent ||
        user.linkedChildren.isEmpty) {
      return '3–5 years';
    }
    final childId = user.linkedChildren.first;
    final matches = MockParentRepository.instance.children.where(
      (child) => child.id == childId,
    );
    if (matches.isEmpty) return '3–5 years';
    final age = matches.first.age;
    if (age <= 2) return '2–3 years';
    if (age >= 5) return '4–6 years';
    return '3–5 years';
  }

  static Map<String, String> defaultParameters(AIFeatureType feature) {
    final ageBand = defaultAgeBand();
    switch (feature) {
      case AIFeatureType.activityGeneration:
        return {'ageBand': ageBand, 'setting': 'Indoor'};
      case AIFeatureType.storyGeneration:
        return {'ageBand': ageBand, 'mood': 'Calm'};
      case AIFeatureType.parentCoaching:
        return {'ageBand': ageBand, 'moment': 'Home play'};
      case AIFeatureType.teacherCopilot:
        return {'ageBand': ageBand, 'group': 'Circle time'};
    }
  }
}
