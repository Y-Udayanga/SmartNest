class ChildObservationModel {
  final String id;
  final String studentId;
  final String studentName;
  final String studentAvatar;
  final DateTime date;
  final String domain;
  final String observationNotes;
  final String aiSuggestedSummary;
  final bool isParentVisible;
  final List<String> tags;
  final String learningMilestone;
  final String teacherRecommendation;

  const ChildObservationModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.studentAvatar,
    required this.date,
    required this.domain,
    required this.observationNotes,
    required this.aiSuggestedSummary,
    this.isParentVisible = false,
    this.tags = const [],
    this.learningMilestone = 'Age-appropriate developmental progress',
    this.teacherRecommendation = 'Continue positive reinforcement in small group play.',
  });

  ChildObservationModel copyWith({
    String? id,
    String? studentId,
    String? studentName,
    String? studentAvatar,
    DateTime? date,
    String? domain,
    String? observationNotes,
    String? aiSuggestedSummary,
    bool? isParentVisible,
    List<String>? tags,
    String? learningMilestone,
    String? teacherRecommendation,
  }) {
    return ChildObservationModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentAvatar: studentAvatar ?? this.studentAvatar,
      date: date ?? this.date,
      domain: domain ?? this.domain,
      observationNotes: observationNotes ?? this.observationNotes,
      aiSuggestedSummary: aiSuggestedSummary ?? this.aiSuggestedSummary,
      isParentVisible: isParentVisible ?? this.isParentVisible,
      tags: tags ?? this.tags,
      learningMilestone: learningMilestone ?? this.learningMilestone,
      teacherRecommendation: teacherRecommendation ?? this.teacherRecommendation,
    );
  }
}
