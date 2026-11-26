// SPDX-License-Identifier: MIT

import '../models/pickup_models.dart';

abstract class PickupStorePort {
  Future<void> saveContact(PickupContactModel contact);
  Future<PickupContactModel?> getContactById(String id);
  Future<List<PickupContactModel>> queryContacts({
    required String nurseryId,
    String? studentId,
    AuthorizationStatus? status,
  });
  Stream<List<PickupContactModel>> watchContacts({
    required String nurseryId,
    String? studentId,
  });

  Future<void> saveRequest(PickupRequestModel request);
  Future<PickupRequestModel?> getRequestById(String id);
  Future<List<PickupRequestModel>> queryRequests({
    required String nurseryId,
    String? studentId,
    PickupRequestStatus? status,
  });
  Stream<List<PickupRequestModel>> watchRequests({
    required String nurseryId,
    String? studentId,
  });
}
