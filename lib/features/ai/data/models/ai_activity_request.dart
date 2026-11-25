import 'ai_feature_type.dart';
import 'ai_request.dart';

/// Form values for a demo activity.
///
/// [toRequest] uses the shared [AIRequest] shape. Preferences are optional.
/// A blank preference becomes a prompt built only from the selected options.
class AIActivityRequest {
  final String ageBand;
  final String category;
  final String location;
  final String duration;
  final List<String> materials;
  final String children;
  final String preferences;
  final String audience;
  final String refinement;

  const AIActivityRequest({
    required this.ageBand,
    required this.category,
    required this.location,
    required this.duration,
    required this.materials,
    required this.children,
    this.preferences = '',
    required this.audience,
    this.refinement = '',
  });

  String get prompt {
    final typed = preferences.trim();
    if (typed.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').length >= 3) {
      return typed;
    }
    final stuff =
        materials.isEmpty || materials.contains('No Special Materials')
        ? 'no extra materials'
        : materials.join(', ');
    return 'Suggest a $category activity for $ageBand at $location lasting $duration for $children. Materials: $stuff.';
  }

  Map<String, String> get parameters {
    final names = materials.toList()..sort();
    return {
      'ageBand': ageBand,
      'category': category,
      'location': location,
      'setting': location == 'Outdoors' ? 'Outdoor' : 'Indoor',
      'duration': duration,
      'materials': names.isEmpty ? 'No Special Materials' : names.join(', '),
      'children': children,
      'audience': audience,
      if (refinement.isNotEmpty) 'refinement': refinement,
    };
  }

  AIRequest toRequest({required String ownerUserId}) {
    return AIRequest.create(
      type: AIFeatureType.activityGeneration,
      prompt: prompt,
      ownerUserId: ownerUserId,
      parameters: parameters,
    );
  }
}
