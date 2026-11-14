// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/announcement/data/models/announcement_model.dart';
import 'package:smartnest/features/communication/data/sources/announcement_security_ports.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart'
    show CallerSessionSource;
import 'package:smartnest/features/communication/domain/announcement_security.dart';
import 'package:smartnest/features/communication/domain/conversation_security.dart'
    show stableSecurityId;

/// Admin-only / staff-scoped publication service that enforces role-based access,
/// tenant isolation, and prevents clients from rewriting audience fields to expand access.
class AnnouncementPublicationService implements AnnouncementCommandTransport {
  AnnouncementPublicationService({
    required this.store,
    required this.directory,
    required this.session,
  });

  final AnnouncementStorePort store;
  final AnnouncementDirectoryPort directory;
  final CallerSessionSource session;

  Future<VerifiedCaller> _requireCaller() async {
    final caller = await session.currentCaller();
    if (caller == null) {
      throw const AnnouncementAccessDenied(
        'unauthenticated',
        'A verified authentication session is required.',
      );
    }
    return caller;
  }

  @override
  Future<AnnouncementModel> createDraft(AnnouncementModel draft) async {
    final caller = await _requireCaller();

    // Prevent caller from forging tenant, author identity, or starting as published
    final sanitizedDraft = draft.copyWith(
      nurseryId: caller.nurseryId,
      authorUid: caller.uid,
      publisherId: caller.uid,
      state: AnnouncementState.draft,
      publishedAt: null,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    List<String> assignedClassrooms = const [];
    if (caller.role == 'teacher') {
      assignedClassrooms = await directory.getStaffAssignedClassrooms(
        caller.uid,
      );
    }

    AnnouncementSecurityValidator.validateCreateDraft(
      caller: caller,
      draft: sanitizedDraft,
      staffAssignedClassrooms: assignedClassrooms,
    );

    await store.saveAnnouncement(sanitizedDraft);
    return sanitizedDraft;
  }

  @override
  Future<AnnouncementModel> publishAnnouncement({
    required String announcementId,
    Map<String, dynamic>? clientOverrides,
  }) async {
    if (!stableSecurityId.hasMatch(announcementId)) {
      throw const AnnouncementAccessDenied(
        'invalid-argument',
        'Invalid announcement identifier format.',
      );
    }

    final caller = await _requireCaller();

    // Target existence check
    final existing = await store.getAnnouncement(announcementId);
    if (existing == null) {
      throw AnnouncementNotFound(announcementId);
    }

    // Tenant boundary check
    if (existing.nurseryId != caller.nurseryId) {
      throw const AnnouncementAccessDenied(
        'permission-denied',
        'Cannot publish an announcement from another nursery.',
      );
    }

    // Security check: prevent clients rewriting audience or scope fields to expand access
    if (clientOverrides != null && clientOverrides.isNotEmpty) {
      _rejectAudienceTampering(existing, clientOverrides);
    }

    List<String> assignedClassrooms = const [];
    if (caller.role == 'teacher') {
      assignedClassrooms = await directory.getStaffAssignedClassrooms(
        caller.uid,
      );
    }

    // Validate role authorization to publish
    AnnouncementSecurityValidator.validatePublish(
      caller: caller,
      announcement: existing,
      staffAssignedClassrooms: assignedClassrooms,
    );

    final now = DateTime.now();
    final published = await store.updatePublicationStatus(
      id: announcementId,
      state: AnnouncementState.published,
      updatedAt: now,
      publishedAt: now,
      publisherId: caller.uid,
    );

    return published;
  }

  @override
  Future<AnnouncementModel> archiveAnnouncement({
    required String announcementId,
  }) async {
    if (!stableSecurityId.hasMatch(announcementId)) {
      throw const AnnouncementAccessDenied(
        'invalid-argument',
        'Invalid announcement identifier format.',
      );
    }

    final caller = await _requireCaller();

    // Target existence check
    final existing = await store.getAnnouncement(announcementId);
    if (existing == null) {
      throw AnnouncementNotFound(announcementId);
    }

    // Tenant boundary check
    if (existing.nurseryId != caller.nurseryId) {
      throw const AnnouncementAccessDenied(
        'permission-denied',
        'Cannot archive an announcement from another nursery.',
      );
    }

    // Validate role authorization to archive (admin only)
    AnnouncementSecurityValidator.validateArchive(
      caller: caller,
      announcement: existing,
    );

    final now = DateTime.now();
    final archived = await store.updatePublicationStatus(
      id: announcementId,
      state: AnnouncementState.archived,
      updatedAt: now,
    );

    return archived;
  }

  void _rejectAudienceTampering(
    AnnouncementModel existing,
    Map<String, dynamic> overrides,
  ) {
    for (final field in forbiddenAnnouncementClientFields) {
      if (overrides.containsKey(field)) {
        throw AnnouncementAccessDenied(
          'permission-denied',
          'Client is not permitted to supply privileged field: "$field".',
        );
      }
    }

    if (overrides.containsKey('audience')) {
      final requestedAudience = AnnouncementAudience.parse(
        overrides['audience'],
      );
      if (requestedAudience != existing.audience) {
        throw const AnnouncementAccessDenied(
          'permission-denied',
          'Clients are not permitted to rewrite audience fields during publication.',
        );
      }
    }

    if (overrides.containsKey('classroomIds')) {
      final rawIds = overrides['classroomIds'];
      final List<String> requestedClassrooms = rawIds is List
          ? rawIds.map((e) => e.toString()).toList()
          : const <String>[];
      final originalSet = existing.classroomIds.toSet();
      final requestedSet = requestedClassrooms.toSet();
      if (originalSet.length != requestedSet.length ||
          !originalSet.containsAll(requestedSet)) {
        throw const AnnouncementAccessDenied(
          'permission-denied',
          'Clients are not permitted to expand or alter classroom audience during publication.',
        );
      }
    }

    if (overrides.containsKey('classroomId')) {
      final requestedClassroomId = overrides['classroomId'] as String?;
      if (requestedClassroomId != existing.classroomId) {
        throw const AnnouncementAccessDenied(
          'permission-denied',
          'Clients are not permitted to alter classroomId during publication.',
        );
      }
    }
  }
}
