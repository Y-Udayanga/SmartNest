import '../../../data/mock/mock_parent_data.dart';
import '../../auth/data/models/user_role.dart';
import '../../auth/data/repositories/mock_auth_repository.dart';
import '../data/models/ai_feature_type.dart';
import 'ai_account_session.dart';

/// Greeting and age-band defaults for the signed-in account.
///
/// Age band is a broad range. Child names, health details, and contact data
/// are not placed on AI requests. Linked child records are read only while a
/// demonstration test has opted in.
class AIAudienceContext {
  static UserRole? get role => AiAccountSession.instance.role;

  static String? get userId => AiAccountSession.instance.userId;

  static String get displayName => AiAccountSession.instance.displayName;

  static String get avatarEmoji => AiAccountSession.instance.avatarEmoji;

  /// Broad age band. Demonstration tests may use a linked child's age group.
  static String defaultAgeBand() {
    final account = AiAccountSession.instance.account;
    if (account == null || account.role != UserRole.parent) {
      return '3–5 years';
    }
    if (!AiAccountSession.instance.isDemonstration) return '3–5 years';
    final user = MockAuthRepository.instance.currentUser;
    if (user == null || user.linkedChildren.isEmpty) return '3–5 years';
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
      case AIFeatureType.assistantChat:
      case AIFeatureType.adminInsights:
        return {'ageBand': '3–5 years'};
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
