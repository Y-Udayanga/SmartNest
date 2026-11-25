// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum AnnouncementCategory {
  general,
  events,
  holidays,
  classroomUpdates,
  reminders,
  importantNotices,
}

enum AnnouncementAudience {
  allParents,
  allTeachers,
  classroomParents,
  classroomTeachers,
  everyone,
}

enum AnnouncementState { draft, published, archived }

enum AnnouncementImportance { normal, important }

class AnnouncementModel extends Equatable {
  final String id;
  final String title;
  final String description;
  final AnnouncementCategory category;
  final AnnouncementAudience audience;
  final String? classroomId; // optional when audience is classroom specific
  final AnnouncementState state;
  final AnnouncementImportance importance;
  final DateTime publicationDate;
  final String? imageUrl; // optional illustration
  final String publisherId; // mock admin user id

  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.audience,
    this.classroomId,
    required this.state,
    required this.importance,
    required this.publicationDate,
    this.imageUrl,
    required this.publisherId,
  });

  AnnouncementModel copyWith({
    String? title,
    String? description,
    AnnouncementCategory? category,
    AnnouncementAudience? audience,
    String? classroomId,
    AnnouncementState? state,
    AnnouncementImportance? importance,
    DateTime? publicationDate,
    String? imageUrl,
  }) {
    return AnnouncementModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      audience: audience ?? this.audience,
      classroomId: classroomId ?? this.classroomId,
      state: state ?? this.state,
      importance: importance ?? this.importance,
      publicationDate: publicationDate ?? this.publicationDate,
      imageUrl: imageUrl ?? this.imageUrl,
      publisherId: publisherId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        category,
        audience,
        classroomId,
        state,
        importance,
        publicationDate,
        imageUrl,
        publisherId,
      ];
}

