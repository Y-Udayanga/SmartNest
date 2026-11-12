// SPDX-License-Identifier: MIT

import 'package:flutter/foundation.dart';

import '../models/emergency_alert_model.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../notification/data/repositories/mock_notification_repository.dart'; // to generate notifications
import '../../../notification/data/models/notification_model.dart'; // for type reference

class MockEmergencyAlertRepository {
  MockEmergencyAlertRepository._privateConstructor();
  static final MockEmergencyAlertRepository instance =
      MockEmergencyAlertRepository._privateConstructor();

  final List<EmergencyAlertModel> _alerts = [];
  final ValueNotifier<List<EmergencyAlertModel>> notifier = ValueNotifier([]);

  // Seed with demo alerts (all draft initially)
  void seed(UserProfileModel currentUser) {
    _alerts.clear();
    final now = DateTime.now();
    _alerts.addAll([
      EmergencyAlertModel(
        id: 'e1',
        nurseryId: 'nursery_1',
        title: 'Demo Fire Evacuation',
        description:
            'Simulated fire drill for classroom B. Follow evacuation route.',
        category: EmergencyCategory.fireEvacuation,
        audience: EmergencyAudience.classroomParents,
        classroomId: 'class_2',
        status: EmergencyStatus.draft,
        importance: EmergencyImportance.important,
        severity: EmergencySeverity.high,
        createdAt: now.subtract(const Duration(days: 1)),
        eventTimestamp: now.add(const Duration(hours: 2)),
        createdByUserId: 'admin1',
        safetyInstructions: 'Use nearest exit, assemble at the playground.',
        isSimulated: true,
      ),
      EmergencyAlertModel(
        id: 'e2',
        nurseryId: 'nursery_1',
        title: 'Severe Weather Warning',
        description: 'Simulated severe weather alert for the nursery area.',
        category: EmergencyCategory.severeWeather,
        audience: EmergencyAudience.everyone,
        classroomId: null,
        status: EmergencyStatus.activeDemo,
        importance: EmergencyImportance.normal,
        severity: EmergencySeverity.medium,
        createdAt: now.subtract(const Duration(hours: 5)),
        eventTimestamp: now.subtract(const Duration(minutes: 30)),
        createdByUserId: 'admin1',
        safetyInstructions: 'Stay indoors, keep windows closed.',
        isSimulated: true,
      ),
    ]);
    _notify();
  }

  List<EmergencyAlertModel> getAll() => List.unmodifiable(_alerts);

  // Role-aware view of alerts (only those the user is allowed to see and that are not drafts unless admin/teacher)
  List<EmergencyAlertModel> getVisibleForUser(UserProfileModel user) {
    final classroomIds = MockTeacherRepository.instance.classroomIdsFor(user);
    return _alerts.where((a) {
      // Drafts are only visible to admins/teachers who created them
      if (a.status.isDraft) {
        return user.role == UserRole.admin ||
            (user.role == UserRole.teacher && a.createdByUserId == user.id);
      }
      // Otherwise filter by audience
      switch (a.audience) {
        case EmergencyAudience.allParents:
          return user.role == UserRole.parent;
        case EmergencyAudience.allTeachers:
          return user.role == UserRole.teacher;
        case EmergencyAudience.classroomParents:
          return user.role == UserRole.parent &&
              classroomIds.contains(a.classroomId);
        case EmergencyAudience.classroomTeachers:
          return user.role == UserRole.teacher &&
              classroomIds.contains(a.classroomId);
        case EmergencyAudience.everyone:
          return true;
      }
    }).toList();
  }

  // CRUD for admins/teachers
  void create(EmergencyAlertModel alert) {
    _alerts.add(alert);
    _notify();
  }

  void update(String id, EmergencyAlertModel updated) {
    final idx = _alerts.indexWhere((a) => a.id == id);
    if (idx != -1) {
      _alerts[idx] = updated;
      _notify();
    }
  }

  void activate(String id, {String? actorUid, String? actorRole}) {
    final idx = _alerts.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final a = _alerts[idx];
      final now = DateTime.now();
      final updatedAudit = [
        ...a.auditTrail,
        EmergencyAlertAuditEntry(
          action: 'activated',
          actorUid: actorUid ?? a.createdByUserId,
          actorRole: actorRole ?? 'staff',
          timestamp: now,
        ),
      ];
      _alerts[idx] = a.copyWith(
        status: EmergencyStatus.activeDemo,
        updatedAt: now,
        auditTrail: updatedAudit,
      );
      _notify();
      _generateNotifications(_alerts[idx]);
    }
  }

  void resolve(
    String id, {
    String? resolutionNote,
    String? actorUid,
    String? actorRole,
  }) {
    final idx = _alerts.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final a = _alerts[idx];
      final now = DateTime.now();
      final updatedAudit = [
        ...a.auditTrail,
        EmergencyAlertAuditEntry(
          action: 'resolved',
          actorUid: actorUid ?? a.createdByUserId,
          actorRole: actorRole ?? 'staff',
          timestamp: now,
          note: resolutionNote,
        ),
      ];
      _alerts[idx] = a.copyWith(
        status: EmergencyStatus.resolvedDemo,
        updatedAt: now,
        resolvedAt: now,
        resolutionNote: resolutionNote,
        auditTrail: updatedAudit,
      );
      _notify();
    }
  }

  void cancel(
    String id, {
    String? cancellationNote,
    String? actorUid,
    String? actorRole,
  }) {
    final idx = _alerts.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final a = _alerts[idx];
      final now = DateTime.now();
      final updatedAudit = [
        ...a.auditTrail,
        EmergencyAlertAuditEntry(
          action: 'cancelled',
          actorUid: actorUid ?? a.createdByUserId,
          actorRole: actorRole ?? 'staff',
          timestamp: now,
          note: cancellationNote,
        ),
      ];
      _alerts[idx] = a.copyWith(
        status: EmergencyStatus.cancelledDemo,
        updatedAt: now,
        auditTrail: updatedAudit,
      );
      _notify();
    }
  }

  void delete(String id) {
    _alerts.removeWhere((a) => a.id == id);
    _notify();
  }

  // Helper: generate a mock notification for each relevant audience type
  void _generateNotifications(EmergencyAlertModel alert) {
    final notif = NotificationModel(
      id: 'notif_${alert.id}_${DateTime.now().millisecondsSinceEpoch}',
      recipientId: 'mock_recipient',
      nurseryId: alert.nurseryId,
      category: NotificationCategory.safety,
      title: alert.simulationLabel,
      body: alert.description,
      timestamp: DateTime.now(),
      priority: alert.importance == EmergencyImportance.important
          ? NotificationPriority.important
          : NotificationPriority.standard,
      targetReference: alert.id,
      deliveryStatus: 'in_app_persisted',
      externalDeliveryStatus: 'not_sent',
    );
    MockNotificationRepository.instance.add(notif);
  }

  void _notify() {
    notifier.value = List.unmodifiable(_alerts);
  }
}
