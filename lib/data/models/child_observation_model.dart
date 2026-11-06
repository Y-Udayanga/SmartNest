import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Qualitative learning observation indicators.
///
/// NOTE: These qualitative choices reflect non-medical, strengths-based
/// classroom engagement milestones, NOT clinical or standardized developmental assessments.
enum LearningObservationIndicator {
  exploring,
  practicing,
  showingConfidence,
  notObserved;

  String get label {
    switch (this) {
      case LearningObservationIndicator.exploring:
        return 'Exploring';
      case LearningObservationIndicator.practicing:
        return 'Practicing';
      case LearningObservationIndicator.showingConfidence:
        return 'Showing Confidence';
      case LearningObservationIndicator.notObserved:
        return 'Not Observed';
    }
  }

  String get description {
    switch (this) {
      case LearningObservationIndicator.exploring:
        return 'Demonstrating initial curiosity and tactile discovery.';
      case LearningObservationIndicator.practicing:
        return 'Engaging repeatedly with guidance and supportive modeling.';
      case LearningObservationIndicator.showingConfidence:
        return 'Demonstrating self-directed mastery and purposeful execution.';
      case LearningObservationIndicator.notObserved:
        return 'Not yet exhibited during this activity session.';
    }
  }

  String get emoji {
    switch (this) {
      case LearningObservationIndicator.exploring:
        return '🌱';
      case LearningObservationIndicator.practicing:
        return '🔄';
      case LearningObservationIndicator.showingConfidence:
        return '⭐';
      case LearningObservationIndicator.notObserved:
        return '⏳';
    }
  }

  IconData get icon {
    switch (this) {
      case LearningObservationIndicator.exploring:
        return Icons.eco_rounded;
      case LearningObservationIndicator.practicing:
        return Icons.cached_rounded;
      case LearningObservationIndicator.showingConfidence:
        return Icons.star_rounded;
      case LearningObservationIndicator.notObserved:
        return Icons.hourglass_empty_rounded;
    }
  }

  Color get color {
    switch (this) {
      case LearningObservationIndicator.exploring:
        return AppColors.skyBlueDark;
      case LearningObservationIndicator.practicing:
        return AppColors.lavenderDark;
      case LearningObservationIndicator.showingConfidence:
        return AppColors.mintGreenDark;
      case LearningObservationIndicator.notObserved:
        return AppColors.textMuted;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case LearningObservationIndicator.exploring:
        return AppColors.skyBlueLight;
      case LearningObservationIndicator.practicing:
        return AppColors.lavenderLight;
      case LearningObservationIndicator.showingConfidence:
        return AppColors.mintGreenLight;
      case LearningObservationIndicator.notObserved:
        return AppColors.backgroundCream;
    }
  }
}

/// Photo attachment for child observation (artwork, classroom projects, authorized photos).
class ObservationPhotoAttachment {
  final String id;
  final String title;
  final String category; // 'Child Artwork', 'Classroom Project', 'Authorized Image'
  final String emoji;
  final String description;
  final Color accentColor;

  const ObservationPhotoAttachment({
    required this.id,
    required this.title,
    required this.category,
    required this.emoji,
    required this.description,
    this.accentColor = AppColors.skyBlueDark,
  });

  static const List<ObservationPhotoAttachment> presetPhotos = [
    ObservationPhotoAttachment(
      id: 'photo_art_1',
      title: 'Autumn Leaf Painting',
      category: 'Child Artwork',
      emoji: '🎨',
      description: 'Hand-stamped primary and secondary tempera colors.',
      accentColor: AppColors.lavenderDark,
    ),
    ObservationPhotoAttachment(
      id: 'photo_proj_1',
      title: 'Wooden Block Castle',
      category: 'Classroom Project',
      emoji: '🧱',
      description: 'Collaborative architectural tower with arches and cylinders.',
      accentColor: AppColors.peachDark,
    ),
    ObservationPhotoAttachment(
      id: 'photo_auth_1',
      title: 'Stepping Stones Balance Trail',
      category: 'Authorized Activity',
      emoji: '🏃',
      description: 'Outdoor obstacle run practicing cautious balance.',
      accentColor: AppColors.mintGreenDark,
    ),
    ObservationPhotoAttachment(
      id: 'photo_art_2',
      title: 'Sandpaper Letter Tracing',
      category: 'Child Artwork',
      emoji: '🔤',
      description: 'Tactile trace card for phonics letter forms.',
      accentColor: AppColors.skyBlueDark,
    ),
    ObservationPhotoAttachment(
      id: 'photo_proj_2',
      title: 'Circle Storybook Reading',
      category: 'Classroom Project',
      emoji: '📚',
      description: 'Group circle storytime and emotional expression cards.',
      accentColor: AppColors.yellowDark,
    ),
  ];
}

/// Comprehensive child observation model for the SmartNest Teacher Module.
class ChildObservationModel {
  final String id;
  final String studentId;
  final String studentName;
  final String studentAvatar;
  final DateTime date;
  final String domain; // Primary category
  final String title;
  final String description;
  final String observationNotes;
  final String aiSuggestedSummary;
  final bool isParentVisible;
  final List<String> tags;
  final String learningMilestone;
  final String teacherRecommendation;
  final LearningObservationIndicator indicator;
  final List<String> categories;
  final String? associatedActivityId;
  final String? associatedActivityTitle;
  final List<ObservationPhotoAttachment> photos;
  final List<String> homeActivitySuggestions;
  final List<String> observedInterests;
  final bool isDraft;

  ChildObservationModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.studentAvatar,
    required this.date,
    required this.domain,
    String? title,
    String? description,
    required this.observationNotes,
    required this.aiSuggestedSummary,
    this.isParentVisible = false,
    this.tags = const [],
    this.learningMilestone = 'Age-appropriate developmental progress',
    this.teacherRecommendation = 'Continue positive reinforcement in small group play.',
    this.indicator = LearningObservationIndicator.showingConfidence,
    this.categories = const [],
    this.associatedActivityId,
    this.associatedActivityTitle,
    this.photos = const [],
    this.homeActivitySuggestions = const [],
    this.observedInterests = const [],
    this.isDraft = false,
  })  : title = title ?? domain,
        description = description ?? observationNotes;

  List<String> get effectiveCategories =>
      categories.isNotEmpty ? categories : (domain.isNotEmpty ? [domain] : const []);

  ChildObservationModel copyWith({
    String? id,
    String? studentId,
    String? studentName,
    String? studentAvatar,
    DateTime? date,
    String? domain,
    String? title,
    String? description,
    String? observationNotes,
    String? aiSuggestedSummary,
    bool? isParentVisible,
    List<String>? tags,
    String? learningMilestone,
    String? teacherRecommendation,
    LearningObservationIndicator? indicator,
    List<String>? categories,
    String? associatedActivityId,
    String? associatedActivityTitle,
    List<ObservationPhotoAttachment>? photos,
    List<String>? homeActivitySuggestions,
    List<String>? observedInterests,
    bool? isDraft,
  }) {
    return ChildObservationModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentAvatar: studentAvatar ?? this.studentAvatar,
      date: date ?? this.date,
      domain: domain ?? this.domain,
      title: title ?? this.title,
      description: description ?? this.description,
      observationNotes: observationNotes ?? this.observationNotes,
      aiSuggestedSummary: aiSuggestedSummary ?? this.aiSuggestedSummary,
      isParentVisible: isParentVisible ?? this.isParentVisible,
      tags: tags ?? this.tags,
      learningMilestone: learningMilestone ?? this.learningMilestone,
      teacherRecommendation: teacherRecommendation ?? this.teacherRecommendation,
      indicator: indicator ?? this.indicator,
      categories: categories ?? this.categories,
      associatedActivityId: associatedActivityId ?? this.associatedActivityId,
      associatedActivityTitle: associatedActivityTitle ?? this.associatedActivityTitle,
      photos: photos ?? this.photos,
      homeActivitySuggestions: homeActivitySuggestions ?? this.homeActivitySuggestions,
      observedInterests: observedInterests ?? this.observedInterests,
      isDraft: isDraft ?? this.isDraft,
    );
  }
}
