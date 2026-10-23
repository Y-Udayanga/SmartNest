import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'activity_model.dart';

/// Participation status for an individual student in a classroom activity.
enum StudentParticipationStatus {
  participated,
  partiallyParticipated,
  didNotParticipate,
  notRecorded;

  String get label {
    switch (this) {
      case StudentParticipationStatus.participated:
        return 'Participated';
      case StudentParticipationStatus.partiallyParticipated:
        return 'Partially Participated';
      case StudentParticipationStatus.didNotParticipate:
        return 'Did Not Participate';
      case StudentParticipationStatus.notRecorded:
        return 'Not Recorded';
    }
  }

  String get shortLabel {
    switch (this) {
      case StudentParticipationStatus.participated:
        return 'Participated';
      case StudentParticipationStatus.partiallyParticipated:
        return 'Partial';
      case StudentParticipationStatus.didNotParticipate:
        return 'Did Not Join';
      case StudentParticipationStatus.notRecorded:
        return 'Not Marked';
    }
  }

  IconData get icon {
    switch (this) {
      case StudentParticipationStatus.participated:
        return Icons.check_circle_rounded;
      case StudentParticipationStatus.partiallyParticipated:
        return Icons.timelapse_rounded;
      case StudentParticipationStatus.didNotParticipate:
        return Icons.cancel_rounded;
      case StudentParticipationStatus.notRecorded:
        return Icons.remove_circle_outline_rounded;
    }
  }

  Color get color {
    switch (this) {
      case StudentParticipationStatus.participated:
        return AppColors.mintGreenDark;
      case StudentParticipationStatus.partiallyParticipated:
        return AppColors.skyBlueDark;
      case StudentParticipationStatus.didNotParticipate:
        return AppColors.peachDark;
      case StudentParticipationStatus.notRecorded:
        return AppColors.textMuted;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case StudentParticipationStatus.participated:
        return AppColors.mintGreenLight;
      case StudentParticipationStatus.partiallyParticipated:
        return AppColors.skyBlueLight;
      case StudentParticipationStatus.didNotParticipate:
        return AppColors.peachLight;
      case StudentParticipationStatus.notRecorded:
        return AppColors.backgroundCream;
    }
  }
}

/// Represents individual student participation record in an activity.
class StudentParticipationEntry {
  final String studentId;
  final String studentName;
  final StudentParticipationStatus status;
  final String? notes;
  final bool wasAbsentToday;

  const StudentParticipationEntry({
    required this.studentId,
    required this.studentName,
    this.status = StudentParticipationStatus.notRecorded,
    this.notes,
    this.wasAbsentToday = false,
  });

  StudentParticipationEntry copyWith({
    String? studentId,
    String? studentName,
    StudentParticipationStatus? status,
    String? notes,
    bool? wasAbsentToday,
  }) {
    return StudentParticipationEntry(
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      wasAbsentToday: wasAbsentToday ?? this.wasAbsentToday,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'studentName': studentName,
      'status': status.name,
      'notes': notes,
      'wasAbsentToday': wasAbsentToday,
    };
  }

  factory StudentParticipationEntry.fromMap(Map<String, dynamic> map) {
    return StudentParticipationEntry(
      studentId: map['studentId'] as String,
      studentName: map['studentName'] as String,
      status: StudentParticipationStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => StudentParticipationStatus.notRecorded,
      ),
      notes: map['notes'] as String?,
      wasAbsentToday: map['wasAbsentToday'] as bool? ?? false,
    );
  }
}

/// Photo attached to an activity.
class ActivityPhotoAttachment {
  final String id;
  final String title;
  final String category;
  final String emoji;
  final String description;
  final Color accentColor;

  const ActivityPhotoAttachment({
    required this.id,
    required this.title,
    required this.category,
    required this.emoji,
    required this.description,
    this.accentColor = AppColors.peachDark,
  });
}

/// Available preset photos that teachers can attach to their activity records.
class PresetActivityPhotos {
  static const List<ActivityPhotoAttachment> availablePhotos = [
    ActivityPhotoAttachment(
      id: 'photo_art',
      title: 'Finger Painting & Color Mixing',
      category: 'Creative Arts',
      emoji: '🎨',
      description: 'Hands-on sensory finger painting on canvas rolls.',
      accentColor: AppColors.peachDark,
    ),
    ActivityPhotoAttachment(
      id: 'photo_nature',
      title: 'Garden Nature Trail Walk',
      category: 'Outdoor Play',
      emoji: '🌳',
      description: 'Examining leaves, flower petals, and ladybugs.',
      accentColor: AppColors.mintGreenDark,
    ),
    ActivityPhotoAttachment(
      id: 'photo_circle',
      title: 'Morning Circle & Rhythm Shakers',
      category: 'Music',
      emoji: '🎵',
      description: 'Clapping rhythm and playing colorful egg shakers.',
      accentColor: AppColors.skyBlueDark,
    ),
    ActivityPhotoAttachment(
      id: 'photo_story',
      title: 'Puppet Theater Storytelling',
      category: 'Storytelling',
      emoji: '📚',
      description: 'Listening attentively to plush story character puppets.',
      accentColor: AppColors.yellowDark,
    ),
    ActivityPhotoAttachment(
      id: 'photo_blocks',
      title: 'Wooden Block Castle Architecture',
      category: 'Learning',
      emoji: '🧩',
      description: 'Collaborative spatial sorting and arch balancing.',
      accentColor: AppColors.lavenderDark,
    ),
    ActivityPhotoAttachment(
      id: 'photo_play',
      title: 'Balance Stepping Stones',
      category: 'Physical Activity',
      emoji: '🏃',
      description: 'Practicing agility, balance steps, and low beams.',
      accentColor: AppColors.peachDark,
    ),
  ];
}

/// Quick activity template for auto-populating fields.
class ActivityTemplateDefinition {
  final String templateName;
  final String emoji;
  final String title;
  final String category;
  final String startTime;
  final String endTime;
  final String description;
  final List<String> learningObjectives;
  final String materialsUsed;
  final String teacherNotes;

  const ActivityTemplateDefinition({
    required this.templateName,
    required this.emoji,
    required this.title,
    required this.category,
    required this.startTime,
    required this.endTime,
    required this.description,
    required this.learningObjectives,
    required this.materialsUsed,
    required this.teacherNotes,
  });

  static const List<ActivityTemplateDefinition> allTemplates = [
    ActivityTemplateDefinition(
      templateName: 'Morning Circle',
      emoji: '☀️',
      title: 'Morning Circle & Weather Discovery',
      category: 'Social Skills',
      startTime: '08:45 AM',
      endTime: '09:15 AM',
      description:
          'Greeting song, daily calendar check, weather chart observation, and classroom sharing circle.',
      learningObjectives: ['Communication', 'Social Interaction'],
      materialsUsed: 'Weather wheel, feelings cards, circle mat',
      teacherNotes:
          'Children enthusiastically greeted one another and identified morning sunshine.',
    ),
    ActivityTemplateDefinition(
      templateName: 'Alphabet Recognition',
      emoji: '🔤',
      title: 'Alphabet Phonics & Letter Tracing',
      category: 'Learning',
      startTime: '09:30 AM',
      endTime: '10:15 AM',
      description:
          'Interactive phonics song, sandpaper letter tactile tracing, and phonetic object treasure hunt.',
      learningObjectives: ['Communication', 'Fine Motor Skills', 'Problem-Solving'],
      materialsUsed: 'Sandpaper letters, tactile sand trays, alphabet animal cards',
      teacherNotes:
          'Focused on letters B, M, and S. Children traced shapes with enthusiastic pincer grip.',
    ),
    ActivityTemplateDefinition(
      templateName: 'Color Sorting',
      emoji: '🔴',
      title: 'Sensory Color Sorting & Matching',
      category: 'Learning',
      startTime: '10:30 AM',
      endTime: '11:00 AM',
      description:
          'Sorting bright pom-poms, wooden beads, and rings into matching primary color bowls with wooden tongs.',
      learningObjectives: ['Problem-Solving', 'Fine Motor Skills'],
      materialsUsed: 'Color sorting bowls, soft pom-poms, wooden tweezers',
      teacherNotes:
          'Reinforced primary color identification. Fine motor grip showed great dexterity.',
    ),
    ActivityTemplateDefinition(
      templateName: 'Storytelling',
      emoji: '📖',
      title: 'Interactive Storytelling: The Little Caterpillar',
      category: 'Storytelling',
      startTime: '11:15 AM',
      endTime: '11:45 AM',
      description:
          'Dramatic read-aloud with plush character puppets, fruit sequencing props, and group recall questions.',
      learningObjectives: ['Communication', 'Creativity', 'Social Interaction'],
      materialsUsed: 'Big picture storybook, plush puppet set, fruit props',
      teacherNotes:
          'Encouraged predictive questioning and lively mimicry of story character sounds.',
    ),
    ActivityTemplateDefinition(
      templateName: 'Creative Painting',
      emoji: '🎨',
      title: 'Finger Painting & Texture Discovery',
      category: 'Creative Arts',
      startTime: '01:30 PM',
      endTime: '02:15 PM',
      description:
          'Exploration of non-toxic washable finger paints, textured sea sponges, and brush strokes on large kraft paper.',
      learningObjectives: ['Creativity', 'Fine Motor Skills'],
      materialsUsed: 'Washable tempera paint, easel rolls, textured sponges, smocks',
      teacherNotes:
          'Children delighted in mixing yellow and red to discover vibrant orange hues.',
    ),
    ActivityTemplateDefinition(
      templateName: 'Outdoor Exploration',
      emoji: '🌿',
      title: 'Nature Walk & Garden Leaf Scavenger',
      category: 'Outdoor Play',
      startTime: '02:45 PM',
      endTime: '03:30 PM',
      description:
          'Sensory nature trail through nursery garden inspecting fallen leaves, discovering flower petals, and stepping stones.',
      learningObjectives: ['Gross Motor Skills', 'Problem-Solving', 'Social Interaction'],
      materialsUsed: 'Magnifying glasses, collection buckets, nature scavenger cards',
      teacherNotes:
          'Supervised gentle outdoor exploration with focus on observing seasonal textures.',
    ),
  ];
}

/// Model representing a full classroom daily activity session recorded by a teacher.
class ClassroomActivityRecord {
  final String id;
  final String classroomId;
  final String classroomName;
  final String title;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String category;
  final String description;
  final List<String> learningObjectives;
  final String? materialsUsed;
  final String? teacherNotes;
  final List<ActivityPhotoAttachment> photos;
  final Map<String, StudentParticipationEntry> studentParticipations;
  final bool isPublished;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ClassroomActivityRecord({
    required this.id,
    required this.classroomId,
    required this.classroomName,
    required this.title,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.category,
    required this.description,
    this.learningObjectives = const [],
    this.materialsUsed,
    this.teacherNotes,
    this.photos = const [],
    this.studentParticipations = const {},
    this.isPublished = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Duration in minutes calculated from startTime and endTime.
  int get durationMinutes {
    try {
      final start = _parseTimeString(startTime);
      final end = _parseTimeString(endTime);
      if (start != null && end != null) {
        final diff = end.difference(start).inMinutes;
        return diff > 0 ? diff : 30;
      }
    } catch (_) {}
    return 45;
  }

  String get durationDisplay => '$durationMinutes mins';

  int get participatedCount => studentParticipations.values
      .where((s) => s.status == StudentParticipationStatus.participated)
      .length;

  int get partialCount => studentParticipations.values
      .where((s) => s.status == StudentParticipationStatus.partiallyParticipated)
      .length;

  int get didNotParticipateCount => studentParticipations.values
      .where((s) => s.status == StudentParticipationStatus.didNotParticipate)
      .length;

  int get notRecordedCount => studentParticipations.values
      .where((s) => s.status == StudentParticipationStatus.notRecorded)
      .length;

  int get totalTrackedStudents => studentParticipations.length;

  ClassroomActivityRecord copyWith({
    String? id,
    String? classroomId,
    String? classroomName,
    String? title,
    DateTime? date,
    String? startTime,
    String? endTime,
    String? category,
    String? description,
    List<String>? learningObjectives,
    String? materialsUsed,
    String? teacherNotes,
    List<ActivityPhotoAttachment>? photos,
    Map<String, StudentParticipationEntry>? studentParticipations,
    bool? isPublished,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ClassroomActivityRecord(
      id: id ?? this.id,
      classroomId: classroomId ?? this.classroomId,
      classroomName: classroomName ?? this.classroomName,
      title: title ?? this.title,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      category: category ?? this.category,
      description: description ?? this.description,
      learningObjectives: learningObjectives ?? this.learningObjectives,
      materialsUsed: materialsUsed ?? this.materialsUsed,
      teacherNotes: teacherNotes ?? this.teacherNotes,
      photos: photos ?? this.photos,
      studentParticipations: studentParticipations ?? this.studentParticipations,
      isPublished: isPublished ?? this.isPublished,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts this classroom record into a student-specific [ActivityModel]
  /// for the Parent Module.
  ActivityModel toActivityModelForStudent(String studentId, {String? defaultMood}) {
    final entry = studentParticipations[studentId];
    final participationText = entry != null
        ? entry.status.label
        : 'Active & Engaged';

    return ActivityModel(
      id: 'parent_act_${id}_$studentId',
      childId: studentId,
      date: date,
      title: title,
      category: category,
      description: description,
      time: startTime,
      startTime: startTime,
      endTime: endTime,
      durationMinutes: durationMinutes,
      teacherNotes: entry?.notes?.isNotEmpty == true
          ? entry!.notes!
          : (teacherNotes ?? 'Engaged actively in classroom learning.'),
      mood: defaultMood ?? 'Happy',
      participationStatus: participationText,
      learningObjective: learningObjectives.isNotEmpty
          ? learningObjectives.join(', ')
          : 'Early childhood development and exploratory play.',
      skillsPracticed: learningObjectives.isNotEmpty
          ? learningObjectives
          : const ['Communication', 'Curiosity'],
      learningDomains: const ['Cognitive', 'Social-Emotional'],
      tags: [category, ...learningObjectives],
      iconName: _getCategoryIconName(category),
      illustrationEmoji: _getCategoryEmoji(category),
      photoUrl: photos.isNotEmpty ? photos.first.title : null,
    );
  }

  static String _getCategoryIconName(String cat) {
    switch (cat.toLowerCase()) {
      case 'learning':
        return 'lightbulb';
      case 'creative arts':
        return 'palette';
      case 'outdoor play':
        return 'nature_people';
      case 'music':
        return 'music_note';
      case 'storytelling':
        return 'auto_stories';
      case 'physical activity':
        return 'sports_gymnastics';
      case 'social skills':
        return 'handshake';
      case 'rest':
        return 'bedtime';
      default:
        return 'star';
    }
  }

  static String _getCategoryEmoji(String cat) {
    switch (cat.toLowerCase()) {
      case 'learning':
        return '🧠';
      case 'creative arts':
        return '🎨';
      case 'outdoor play':
        return '🌳';
      case 'music':
        return '🎵';
      case 'storytelling':
        return '📚';
      case 'physical activity':
        return '🏃';
      case 'social skills':
        return '🤝';
      case 'rest':
        return '💤';
      default:
        return '🌟';
    }
  }

  static DateTime? _parseTimeString(String timeStr) {
    try {
      final trimmed = timeStr.trim().toUpperCase();
      final isPM = trimmed.contains('PM');
      final clean = trimmed.replaceAll('AM', '').replaceAll('PM', '').trim();
      final parts = clean.split(':');
      var hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      if (isPM && hour < 12) hour += 12;
      if (!isPM && hour == 12) hour = 0;
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, hour, minute);
    } catch (_) {
      return null;
    }
  }
}
