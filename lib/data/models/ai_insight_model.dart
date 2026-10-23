class AiInsightModel {
  final String id;
  final String childId;
  final String title;
  final String observation;
  final String recommendation;
  final String developmentalDomain; // Speech & Language, Social Emotional, Motor Skills, Curiosity
  final String simulationDisclaimer;
  final bool isFavorited;
  final String iconEmoji;

  const AiInsightModel({
    required this.id,
    required this.childId,
    required this.title,
    required this.observation,
    required this.recommendation,
    required this.developmentalDomain,
    this.simulationDisclaimer = 'SmartNest AI Assistant (Demonstration Simulation)',
    this.isFavorited = false,
    required this.iconEmoji,
  });

  AiInsightModel copyWith({bool? isFavorited}) {
    return AiInsightModel(
      id: id,
      childId: childId,
      title: title,
      observation: observation,
      recommendation: recommendation,
      developmentalDomain: developmentalDomain,
      simulationDisclaimer: simulationDisclaimer,
      isFavorited: isFavorited ?? this.isFavorited,
      iconEmoji: iconEmoji,
    );
  }
}

class HomeActivitySuggestion {
  final String id;
  final String title;
  final String description;
  final String ageRange;
  final String category; // Creativity, Language, Mathematics, Motor Skills, Nature, Music, Social Skills
  final String duration;
  final String difficulty;
  final List<String> materials;
  final List<String> instructions;
  final List<String> learningObjectives;
  final String safetyNotes;
  final String parentGuidance;
  final String? imageReference;
  final String illustrationEmoji;
  final String recommendationReason;
  final String relatedClassroomSkill;
  final bool isFavorite;
  final bool isCompleted;
  final String? targetChildId;

  const HomeActivitySuggestion({
    required this.id,
    required this.title,
    required this.description,
    this.ageRange = '3 - 5 yrs',
    required this.category,
    required this.duration,
    this.difficulty = 'Easy',
    required this.materials,
    this.instructions = const [],
    this.learningObjectives = const [],
    this.safetyNotes = 'Adult supervision is recommended. Ensure non-toxic, age-appropriate items.',
    this.parentGuidance = 'Follow your child’s natural curiosity, praise participation, and keep sessions playful.',
    this.imageReference,
    this.illustrationEmoji = '🎨',
    this.recommendationReason = 'Suggested based on recent classroom skills and interests.',
    this.relatedClassroomSkill = 'Sensory Exploration & Focus',
    this.isFavorite = false,
    this.isCompleted = false,
    this.targetChildId,
  });

  // Backward-compatibility getters
  String get timeToComplete => duration;
  List<String> get materialsNeeded => materials;
  String get developmentalBenefit =>
      learningObjectives.isNotEmpty ? learningObjectives.join(' • ') : description;

  HomeActivitySuggestion copyWith({
    bool? isFavorite,
    bool? isCompleted,
  }) {
    return HomeActivitySuggestion(
      id: id,
      title: title,
      description: description,
      ageRange: ageRange,
      category: category,
      duration: duration,
      difficulty: difficulty,
      materials: materials,
      instructions: instructions,
      learningObjectives: learningObjectives,
      safetyNotes: safetyNotes,
      parentGuidance: parentGuidance,
      imageReference: imageReference,
      illustrationEmoji: illustrationEmoji,
      recommendationReason: recommendationReason,
      relatedClassroomSkill: relatedClassroomSkill,
      isFavorite: isFavorite ?? this.isFavorite,
      isCompleted: isCompleted ?? this.isCompleted,
      targetChildId: targetChildId,
    );
  }
}
