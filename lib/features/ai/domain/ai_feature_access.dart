import '../../auth/data/models/user_role.dart';
import '../data/models/ai_feature_type.dart';

/// Role rules for the live assistant.
///
/// Parents and teachers see the tools listed for their signed-in role.
/// Administrators receive nursery insights and conversational assistance.
class AIFeatureAccess {
  static const List<AIFeatureType> parentFeatures = [
    AIFeatureType.assistantChat,
    AIFeatureType.activityGeneration,
    AIFeatureType.storyGeneration,
    AIFeatureType.parentCoaching,
  ];

  static const List<AIFeatureType> teacherFeatures = [
    AIFeatureType.assistantChat,
    AIFeatureType.teacherCopilot,
    AIFeatureType.activityGeneration,
    AIFeatureType.storyGeneration,
  ];

  static List<AIFeatureType> forRole(UserRole? role) {
    switch (role) {
      case UserRole.parent:
        return parentFeatures;
      case UserRole.teacher:
        return teacherFeatures;
      case UserRole.admin:
        return const [AIFeatureType.adminInsights, AIFeatureType.assistantChat];
      case null:
        return const [];
    }
  }

  static bool allows(UserRole? role, AIFeatureType feature) {
    return forRole(role).contains(feature);
  }
}
