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
  final String timeToComplete;
  final String category;
  final String description;
  final List<String> materialsNeeded;
  final String developmentalBenefit;
  final bool isCompleted;

  const HomeActivitySuggestion({
    required this.id,
    required this.title,
    required this.timeToComplete,
    required this.category,
    required this.description,
    required this.materialsNeeded,
    required this.developmentalBenefit,
    this.isCompleted = false,
  });
}
