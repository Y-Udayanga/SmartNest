// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/announcement/data/models/announcement_model.dart';

/// Access to server-side directory data needed to scope announcement access.
abstract class AnnouncementDirectoryPort {
  /// Resolves assigned classroom IDs for a staff member by verified Auth UID.
  Future<List<String>> getStaffAssignedClassrooms(String staffAuthUid);

  /// Resolves enrolled classroom IDs for all children linked to a parent Auth UID.
  Future<List<String>> getParentLinkedStudentClassrooms(String parentUid);
}

/// Abstract storage port for persisted announcements.
abstract class AnnouncementStorePort {
  /// Fetches an announcement by ID.
  Future<AnnouncementModel?> getAnnouncement(String id);

  /// Writes an announcement record.
  Future<void> saveAnnouncement(AnnouncementModel announcement);

  /// Atomically updates publication state, timestamp, and optional publisher UID.
  Future<AnnouncementModel> updatePublicationStatus({
    required String id,
    required AnnouncementState state,
    required DateTime updatedAt,
    DateTime? publishedAt,
    String? publisherId,
  });

  /// Lists announcements matching nurseryId and optional status filter.
  Future<List<AnnouncementModel>> listByNursery({
    required String nurseryId,
    AnnouncementState? state,
  });

  /// Real-time stream of announcements matching nurseryId and optional status.
  Stream<List<AnnouncementModel>> watchByNursery({
    required String nurseryId,
    AnnouncementState? state,
  });
}

/// Transport port for sending announcement commands (publish, archive, create)
/// to the secure server callable.
abstract class AnnouncementCommandTransport {
  Future<AnnouncementModel> createDraft(AnnouncementModel draft);

  Future<AnnouncementModel> publishAnnouncement({
    required String announcementId,
    Map<String, dynamic>? clientOverrides,
  });

  Future<AnnouncementModel> archiveAnnouncement({
    required String announcementId,
  });
}
