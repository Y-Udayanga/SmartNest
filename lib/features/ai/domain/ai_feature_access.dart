import '../../auth/data/models/user_role.dart';
import '../data/models/ai_feature_type.dart';

/// Role rules for the demo assistant.
///
/// Parents and teachers see the tools listed for their signed-in role.
/// Administrator accounts are not given those tools from this module.
class AIFeatureAccess {
  static const List<AIFeatureType> parentFeatures = [
    AIFeatureType.activityGeneration,
    AIFeatureType.storyGeneration,
    AIFeatureType.parentCoaching,
  ];

  static const List<AIFeatureType> teacherFeatures = [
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
        return const [AIFeatureType.adminInsights];
      case null:
        return const [];
    }
  }

  static bool allows(UserRole? role, AIFeatureType feature) {
    return forRole(role).contains(feature);
  }
}
