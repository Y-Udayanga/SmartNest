// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/pickup/data/models/pickup_models.dart';
import 'package:smartnest/features/pickup/data/sources/pickup_security_ports.dart';
import 'package:smartnest/features/pickup/domain/pickup_security.dart';

class MemoryPickupStore implements PickupStorePort {
  final Map<String, PickupContactModel> _contacts = {};
  final Map<String, PickupRequestModel> _requests = {};

  final StreamController<List<PickupContactModel>> _contactsController =
      StreamController<List<PickupContactModel>>.broadcast();
  final StreamController<List<PickupRequestModel>> _requestsController =
      StreamController<List<PickupRequestModel>>.broadcast();

  @override
  Future<void> saveContact(PickupContactModel contact) async {
    _contacts[contact.id] = contact;
    _emitContacts();
  }

  @override
  Future<PickupContactModel?> getContactById(String id) async {
    return _contacts[id];
  }

  @override
  Future<List<PickupContactModel>> queryContacts({
    required String nurseryId,
    String? studentId,
    AuthorizationStatus? status,
  }) async {
    return _contacts.values.where((c) {
      if (c.nurseryId != nurseryId) return false;
      if (studentId != null &&
          studentId.isNotEmpty &&
          c.studentId != studentId) {
        return false;
      }
      if (status != null && c.status != status) return false;
      return true;
    }).toList();
  }

  @override
  Stream<List<PickupContactModel>> watchContacts({
    required String nurseryId,
    String? studentId,
  }) {
    late StreamController<List<PickupContactModel>> scoped;
    scoped = StreamController<List<PickupContactModel>>.broadcast(
      onListen: () async {
        final initial = await queryContacts(
          nurseryId: nurseryId,
          studentId: studentId,
        );
        if (!scoped.isClosed) scoped.add(initial);
      },
    );

    _contactsController.stream.listen((_) async {
      if (!scoped.isClosed) {
        final updated = await queryContacts(
          nurseryId: nurseryId,
          studentId: studentId,
        );
        scoped.add(updated);
      }
    });

    return scoped.stream;
  }

  @override
  Future<void> saveRequest(PickupRequestModel request) async {
    _requests[request.id] = request;
    _emitRequests();
  }

  @override
  Future<PickupRequestModel?> getRequestById(String id) async {
    return _requests[id];
  }

  @override
  Future<List<PickupRequestModel>> queryRequests({
    required String nurseryId,
    String? studentId,
    PickupRequestStatus? status,
  }) async {
    return _requests.values.where((r) {
      if (r.nurseryId != nurseryId) return false;
      if (studentId != null &&
          studentId.isNotEmpty &&
          r.studentId != studentId) {
        return false;
      }
      if (status != null && r.status != status) return false;
      return true;
    }).toList();
  }

  @override
  Stream<List<PickupRequestModel>> watchRequests({
    required String nurseryId,
    String? studentId,
  }) {
    late StreamController<List<PickupRequestModel>> scoped;
    scoped = StreamController<List<PickupRequestModel>>.broadcast(
      onListen: () async {
        final initial = await queryRequests(
          nurseryId: nurseryId,
          studentId: studentId,
        );
        if (!scoped.isClosed) scoped.add(initial);
      },
    );

    _requestsController.stream.listen((_) async {
      if (!scoped.isClosed) {
        final updated = await queryRequests(
          nurseryId: nurseryId,
          studentId: studentId,
        );
        scoped.add(updated);
      }
    });

    return scoped.stream;
  }

  void _emitContacts() {
    _contactsController.add(List.unmodifiable(_contacts.values));
  }

  void _emitRequests() {
    _requestsController.add(List.unmodifiable(_requests.values));
  }
}

class MemoryPickupDirectory implements PickupDirectoryPort {
  final Map<String, List<String>> parentStudents = {};
  final Map<String, List<String>> studentGuardians = {};
  final Map<String, String> studentClassrooms = {};
  final Map<String, List<String>> staffClassrooms = {};

  @override
  Future<List<String>> getParentLinkedStudentIds(String parentUid) async {
    return parentStudents[parentUid] ?? [];
  }

  @override
  Future<List<String>> getStudentGuardianUids(String studentId) async {
    return studentGuardians[studentId] ?? [];
  }

  @override
  Future<String?> getStudentClassroomId(String studentId) async {
    return studentClassrooms[studentId];
  }

  @override
  Future<List<String>> getStaffAssignedClassrooms(String staffAuthUid) async {
    return staffClassrooms[staffAuthUid] ?? [];
  }
}
