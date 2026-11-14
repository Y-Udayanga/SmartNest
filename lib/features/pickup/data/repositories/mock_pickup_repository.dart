// SPDX-License-Identifier: MIT

import 'package:flutter/foundation.dart';

import '../models/pickup_models.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../notification/data/repositories/mock_notification_repository.dart'; // to generate notifications on status changes
import '../../../notification/data/models/notification_model.dart';

class MockPickupRepository {
  MockPickupRepository._privateConstructor();
  static final MockPickupRepository instance =
      MockPickupRepository._privateConstructor();

  final List<PickupContactModel> _contacts = [];
  final List<PickupRequestModel> _requests = [];
  final ValueNotifier<List<PickupContactModel>> contactsNotifier =
      ValueNotifier([]);
  final ValueNotifier<List<PickupRequestModel>> requestsNotifier =
      ValueNotifier([]);

  // Seed demo data for the current mock user (parent or teacher)
  void seed(UserProfileModel currentUser) {
    _contacts.clear();
    _requests.clear();
    final now = DateTime.now();
    // Example contact for each child (if any)
    for (final childId in currentUser.linkedChildren) {
      _contacts.add(
        PickupContactModel(
          id: 'c_${childId}_1',
          nurseryId: 'nursery_1',
          childId: childId,
          fullName: 'John Doe',
          relationship: PickupRelationship.father,
          phoneNumber: '+1-555-1234',
          avatarUrl: null,
          startDate: now.subtract(const Duration(days: 30)),
          expirationDate: now.add(const Duration(days: 365)),
          notes: 'Primary pickup contact',
          status: AuthorizationStatus.approvedDemo,
          createdByUserId: currentUser.id,
        ),
      );
    }
    // Example pending request
    if (currentUser.linkedChildren.isNotEmpty) {
      _requests.add(
        PickupRequestModel(
          id: 'r_${currentUser.linkedChildren.first}_1',
          nurseryId: 'nursery_1',
          childId: currentUser.linkedChildren.first,
          contactId: _contacts.first.id,
          plannedPickup: now.add(const Duration(days: 1, hours: 3)),
          note: 'Will pick up early due to appointment',
          status: PickupRequestStatus.pending,
          createdAt: now,
        ),
      );
    }
    _notifyAll();
  }

  // ---------- CONTACT OPERATIONS ----------
  List<PickupContactModel> getAllContacts() => List.unmodifiable(_contacts);

  List<PickupContactModel> getContactsForChild(String childId) =>
      _contacts.where((c) => c.childId == childId).toList();

  void addContact(PickupContactModel contact) {
    _contacts.add(contact);
    _notifyContacts();
    _notifyStatusChange(contact, 'Contact added (draft)');
  }

  void updateContact(String id, PickupContactModel updated) {
    final idx = _contacts.indexWhere((c) => c.id == id);
    if (idx != -1) {
      _contacts[idx] = updated;
      _notifyContacts();
      _notifyStatusChange(updated, 'Contact updated');
    }
  }

  void removeContact(String id) {
    final index = _contacts.indexWhere((contact) => contact.id == id);
    if (index != -1) {
      final contact = _contacts.removeAt(index);
      _notifyContacts();
      _notifyStatusChange(contact, 'Contact removed');
    }
  }

  // ---------- REQUEST OPERATIONS ----------
  List<PickupRequestModel> getAllRequests() => List.unmodifiable(_requests);

  List<PickupRequestModel> getRequestsForChild(String childId) =>
      _requests.where((r) => r.childId == childId).toList();

  void addRequest(PickupRequestModel request) {
    _requests.add(request);
    _notifyRequests();
    _notifyStatusChange(request, 'Pickup request created (pending)');
  }

  void updateRequest(String id, PickupRequestModel updated) {
    final idx = _requests.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _requests[idx] = updated;
      _notifyRequests();
      _notifyStatusChange(updated, 'Pickup request updated');
    }
  }

  void cancelRequest(String id) {
    final idx = _requests.indexWhere((r) => r.id == id);
    if (idx != -1) {
      final r = _requests[idx];
      _requests[idx] = r.copyWith(status: PickupRequestStatus.cancelled);
      _notifyRequests();
      _notifyStatusChange(_requests[idx], 'Pickup request cancelled');
    }
  }

  // ---------- NOTIFICATION HELPERS ----------
  void _notifyStatusChange(Object record, String action) {
    // For demo purposes we generate a generic safety notification.
    final notif = NotificationModel(
      id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      recipientId: 'mock_recipient',
      nurseryId: 'nursery_1',
      category: NotificationCategory.safety,
      title: 'Pickup record change',
      body: action,
      timestamp: DateTime.now(),
      priority: NotificationPriority.standard,
      targetReference: null,
      deliveryStatus: 'in_app_persisted',
      externalDeliveryStatus: 'not_sent',
    );
    MockNotificationRepository.instance.add(notif);
  }

  // ---------- NOTIFIERS ----------
  void _notifyContacts() =>
      contactsNotifier.value = List.unmodifiable(_contacts);
  void _notifyRequests() =>
      requestsNotifier.value = List.unmodifiable(_requests);
  void _notifyAll() {
    _notifyContacts();
    _notifyRequests();
  }
}
