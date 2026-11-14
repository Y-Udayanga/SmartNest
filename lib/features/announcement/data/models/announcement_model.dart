// SPDX-License-Identifier: MIT

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum AnnouncementCategory {
  general,
  events,
  holidays,
  classroomUpdates,
  reminders,
  importantNotices;

  static AnnouncementCategory parse(dynamic value) {
    if (value is AnnouncementCategory) return value;
    final text = value?.toString().trim() ?? '';
    return AnnouncementCategory.values.firstWhere(
      (c) => c.name.toLowerCase() == text.toLowerCase(),
      orElse: () => AnnouncementCategory.general,
    );
  }
}

enum AnnouncementAudience {
  allParents,
  allTeachers,
  classroomParents,
  classroomTeachers,
  everyone;

  static AnnouncementAudience parse(dynamic value) {
    if (value is AnnouncementAudience) return value;
    final text = value?.toString().trim() ?? '';
    return AnnouncementAudience.values.firstWhere(
      (a) => a.name.toLowerCase() == text.toLowerCase(),
      orElse: () => AnnouncementAudience.everyone,
    );
  }
}

enum AnnouncementState {
  draft,
  published,
  archived;

  static AnnouncementState parse(dynamic value) {
    if (value is AnnouncementState) return value;
    final text = value?.toString().trim() ?? '';
    return AnnouncementState.values.firstWhere(
      (s) => s.name.toLowerCase() == text.toLowerCase(),
      orElse: () => AnnouncementState.draft,
    );
  }
}

enum AnnouncementImportance {
  normal,
  important;

  static AnnouncementImportance parse(dynamic value) {
    if (value is AnnouncementImportance) return value;
    final text = value?.toString().trim() ?? '';
    return AnnouncementImportance.values.firstWhere(
      (i) => i.name.toLowerCase() == text.toLowerCase(),
      orElse: () => AnnouncementImportance.normal,
    );
  }
}

class AnnouncementModel extends Equatable {
  final String id;
  final String nurseryId;
  final String title;
  final String description;
  final AnnouncementCategory category;
  final AnnouncementAudience audience;
  final String? classroomId; // single classroom ID for UI compatibility
  final List<String> classroomIds; // classroom audience list per v1 schema
  final AnnouncementState state;
  final AnnouncementImportance importance;
  final DateTime publicationDate;
  final DateTime? publishedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? imageUrl;
  final String publisherId;
  final String authorUid;

  AnnouncementModel({
    required this.id,
    this.nurseryId = 'nursery_default',
    required this.title,
    required this.description,
    required this.category,
    required this.audience,
    this.classroomId,
    List<String>? classroomIds,
    required this.state,
    required this.importance,
    required this.publicationDate,
    DateTime? publishedAt,
    DateTime? createdAt,
    this.updatedAt,
    this.imageUrl,
    String? publisherId,
    String? authorUid,
  }) : classroomIds = List.unmodifiable(
         classroomIds ??
             (classroomId != null && classroomId.isNotEmpty
                 ? [classroomId]
                 : const <String>[]),
       ),
       publishedAt =
           publishedAt ??
           (state == AnnouncementState.published ? publicationDate : null),
       createdAt = createdAt ?? publicationDate,
       publisherId = publisherId ?? (authorUid ?? 'admin1'),
       authorUid = authorUid ?? (publisherId ?? 'admin1');

  String get publicationStatus => state.name;

  AnnouncementModel copyWith({
    String? id,
    String? nurseryId,
    String? title,
    String? description,
    AnnouncementCategory? category,
    AnnouncementAudience? audience,
    String? classroomId,
    List<String>? classroomIds,
    AnnouncementState? state,
    AnnouncementImportance? importance,
    DateTime? publicationDate,
    DateTime? publishedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? imageUrl,
    String? publisherId,
    String? authorUid,
  }) {
    return AnnouncementModel(
      id: id ?? this.id,
      nurseryId: nurseryId ?? this.nurseryId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      audience: audience ?? this.audience,
      classroomId: classroomId ?? this.classroomId,
      classroomIds: classroomIds ?? this.classroomIds,
      state: state ?? this.state,
      importance: importance ?? this.importance,
      publicationDate: publicationDate ?? this.publicationDate,
      publishedAt: publishedAt ?? this.publishedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      imageUrl: imageUrl ?? this.imageUrl,
      publisherId: publisherId ?? this.publisherId,
      authorUid: authorUid ?? this.authorUid,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nurseryId': nurseryId,
      'title': title,
      'description': description,
      'category': category.name,
      'audience': audience.name,
      'classroomId': classroomId,
      'classroomIds': classroomIds,
      'publicationStatus': publicationStatus,
      'state': state.name,
      'importance': importance.name,
      'publicationDate': publicationDate.toIso8601String(),
      'publishedAt': publishedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'imageUrl': imageUrl,
      'publisherId': publisherId,
      'authorUid': authorUid,
    };
  }

  factory AnnouncementModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final docId = id ?? (map['id'] as String? ?? '');
    final nurseryId = map['nurseryId'] as String? ?? 'nursery_default';
    final title = map['title'] as String? ?? '';
    final description =
        map['description'] as String? ?? (map['content'] as String? ?? '');

    final category = AnnouncementCategory.parse(map['category']);
    final audience = AnnouncementAudience.parse(map['audience']);

    final rawClassroomIds = map['classroomIds'];
    List<String> parsedClassroomIds = [];
    if (rawClassroomIds is List) {
      parsedClassroomIds = rawClassroomIds
          .map((e) => e.toString())
          .where((s) => s.isNotEmpty)
          .toList();
    } else if (map['classroomId'] is String &&
        (map['classroomId'] as String).isNotEmpty) {
      parsedClassroomIds = [map['classroomId'] as String];
    }

    final String? classroomId =
        (map['classroomId'] as String?) ??
        (parsedClassroomIds.isNotEmpty ? parsedClassroomIds.first : null);

    final statusRaw = map['publicationStatus'] ?? map['status'] ?? map['state'];
    final state = AnnouncementState.parse(statusRaw);
    final importance = AnnouncementImportance.parse(map['importance']);

    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null) return fallback;
      if (value is DateTime) return value;
      if (value is Timestamp) return value.toDate();
      if (value is String) {
        return DateTime.tryParse(value) ?? fallback;
      }
      return fallback;
    }

    final now = DateTime.now();
    final publicationDate = parseDate(
      map['publicationDate'] ?? map['publishedAt'] ?? map['createdAt'],
      now,
    );
    final publishedAt = map['publishedAt'] != null
        ? parseDate(map['publishedAt'], publicationDate)
        : (state == AnnouncementState.published ? publicationDate : null);
    final createdAt = parseDate(map['createdAt'], publicationDate);
    final updatedAt = map['updatedAt'] != null
        ? parseDate(map['updatedAt'], now)
        : null;

    final publisherId =
        map['publisherId'] as String? ??
        (map['authorUid'] as String? ?? 'admin1');
    final authorUid =
        map['authorUid'] as String? ??
        (map['publisherId'] as String? ?? 'admin1');

    return AnnouncementModel(
      id: docId,
      nurseryId: nurseryId,
      title: title,
      description: description,
      category: category,
      audience: audience,
      classroomId: classroomId,
      classroomIds: parsedClassroomIds,
      state: state,
      importance: importance,
      publicationDate: publicationDate,
      publishedAt: publishedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      imageUrl: map['imageUrl'] as String?,
      publisherId: publisherId,
      authorUid: authorUid,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) =>
      AnnouncementModel.fromMap(json);

  @override
  List<Object?> get props => [
    id,
    nurseryId,
    title,
    description,
    category,
    audience,
    classroomId,
    classroomIds,
    state,
    importance,
    publicationDate,
    publishedAt,
    createdAt,
    updatedAt,
    imageUrl,
    publisherId,
    authorUid,
  ];
}
