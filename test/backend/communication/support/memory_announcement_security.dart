// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/announcement/data/models/announcement_model.dart';
import 'package:smartnest/features/communication/data/sources/announcement_security_ports.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart'
    show CallerSessionSource;
import 'package:smartnest/features/communication/domain/announcement_security.dart';

class MemoryAnnouncementDirectory implements AnnouncementDirectoryPort {
  final Map<String, List<String>> staffAssignedClassrooms = {};
  final Map<String, List<String>> parentLinkedStudentClassrooms = {};

  void seedFixtures() {
    // Teachers
    staffAssignedClassrooms['teacher_nethmi'] = ['classroom_explorers'];
    staffAssignedClassrooms['teacher_sarah'] = ['classroom_sprouts'];
    staffAssignedClassrooms['teacher_other'] = ['classroom_other'];

    // Parents
    // parent_kasuni has child in classroom_explorers
    parentLinkedStudentClassrooms['parent_kasuni'] = ['classroom_explorers'];
    // parent_nuwan has child in classroom_sprouts
    parentLinkedStudentClassrooms['parent_nuwan'] = ['classroom_sprouts'];
    // parent_other has child in classroom_other (nursery_b)
    parentLinkedStudentClassrooms['parent_other'] = ['classroom_other'];
  }

  @override
  Future<List<String>> getStaffAssignedClassrooms(String staffAuthUid) async {
    return staffAssignedClassrooms[staffAuthUid] ?? const <String>[];
  }

  @override
  Future<List<String>> getParentLinkedStudentClassrooms(
    String parentUid,
  ) async {
    return parentLinkedStudentClassrooms[parentUid] ?? const <String>[];
  }
}

class MemoryAnnouncementStore implements AnnouncementStorePort {
  final Map<String, AnnouncementModel> records = {};
  final StreamController<List<AnnouncementModel>> _controller =
      StreamController<List<AnnouncementModel>>.broadcast();

  @override
  Future<AnnouncementModel?> getAnnouncement(String id) async {
    return records[id];
  }

  @override
  Future<void> saveAnnouncement(AnnouncementModel announcement) async {
    records[announcement.id] = announcement;
    _emit();
  }

  @override
  Future<AnnouncementModel> updatePublicationStatus({
    required String id,
    required AnnouncementState state,
    required DateTime updatedAt,
    DateTime? publishedAt,
    String? publisherId,
  }) async {
    final existing = records[id];
    if (existing == null) {
      throw AnnouncementNotFound(id);
    }

    final updated = existing.copyWith(
      state: state,
      updatedAt: updatedAt,
      publishedAt: publishedAt ?? existing.publishedAt,
      publicationDate: publishedAt ?? existing.publicationDate,
      publisherId: publisherId ?? existing.publisherId,
    );
    records[id] = updated;
    _emit();
    return updated;
  }

  @override
  Future<List<AnnouncementModel>> listByNursery({
    required String nurseryId,
    AnnouncementState? state,
  }) async {
    return records.values.where((a) {
      if (a.nurseryId != nurseryId) return false;
      if (state != null && a.state != state) return false;
      return true;
    }).toList();
  }

  @override
  Stream<List<AnnouncementModel>> watchByNursery({
    required String nurseryId,
    AnnouncementState? state,
  }) {
    late StreamController<List<AnnouncementModel>> scopedController;
    StreamSubscription? sub;

    List<AnnouncementModel> currentFiltered() {
      return records.values.where((a) {
        if (a.nurseryId != nurseryId) return false;
        if (state != null && a.state != state) return false;
        return true;
      }).toList();
    }

    scopedController = StreamController<List<AnnouncementModel>>.broadcast(
      onListen: () {
        scopedController.add(currentFiltered());
        sub = _controller.stream.listen((_) {
          scopedController.add(currentFiltered());
        });
      },
      onCancel: () {
        sub?.cancel();
      },
    );

    return scopedController.stream;
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(records.values.toList());
    }
  }

  void dispose() {
    _controller.close();
  }
}

class TestCallerSession implements CallerSessionSource {
  TestCallerSession(this.caller);

  VerifiedCaller? caller;

  @override
  Future<VerifiedCaller?> currentCaller() async => caller;
}
