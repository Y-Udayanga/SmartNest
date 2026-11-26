// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/announcement/data/models/announcement_model.dart';
import 'package:smartnest/features/communication/domain/announcement_security.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart'
    show CallerSessionSource;
import 'package:smartnest/features/communication/data/sources/announcement_security_ports.dart';

/// Scoped live repository for role- and classroom-aware nursery announcements.
class FirestoreAnnouncementRepository {
  FirestoreAnnouncementRepository({
    required this.session,
    required this.store,
    required this.directory,
    required this.commands,
  });

  final CallerSessionSource session;
  final AnnouncementStorePort store;
  final AnnouncementDirectoryPort directory;
  final AnnouncementCommandTransport commands;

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

  /// Fetches announcements scoped to the caller's role, nursery, and classroom access.
  Future<List<AnnouncementModel>> getAnnouncements() async {
    final caller = await _requireCaller();
    final announcements = await store.listByNursery(
      nurseryId: caller.nurseryId,
    );

    return _filterScoped(caller, announcements);
  }

  /// Real-time stream of announcements scoped to caller's role and classroom access.
  Stream<List<AnnouncementModel>> watchAnnouncements() async* {
    final caller = await _requireCaller();
    yield* store
        .watchByNursery(nurseryId: caller.nurseryId)
        .asyncMap((list) => _filterScoped(caller, list));
  }

  /// Creates a draft announcement via the publication service.
  Future<AnnouncementModel> createDraft(AnnouncementModel draft) {
    return commands.createDraft(draft);
  }

  /// Publishes a draft announcement via the publication service.
  Future<AnnouncementModel> publishAnnouncement(
    String id, {
    Map<String, dynamic>? clientOverrides,
  }) {
    return commands.publishAnnouncement(
      announcementId: id,
      clientOverrides: clientOverrides,
    );
  }

  /// Archives an announcement via the publication service.
  Future<AnnouncementModel> archiveAnnouncement(String id) {
    return commands.archiveAnnouncement(announcementId: id);
  }

  Future<List<AnnouncementModel>> _filterScoped(
    VerifiedCaller caller,
    List<AnnouncementModel> rawList,
  ) async {
    List<String> parentClassrooms = const [];
    List<String> teacherClassrooms = const [];

    if (caller.role == 'parent') {
      parentClassrooms = await directory.getParentLinkedStudentClassrooms(
        caller.uid,
      );
    } else if (caller.role == 'teacher') {
      teacherClassrooms = await directory.getStaffAssignedClassrooms(
        caller.uid,
      );
    }

    return rawList.where((a) {
      return AnnouncementSecurityValidator.isVisible(
        caller: caller,
        announcement: a,
        userLinkedStudentClassroomIds: parentClassrooms,
        staffAssignedClassroomIds: teacherClassrooms,
      );
    }).toList();
  }
}
