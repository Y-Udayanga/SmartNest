// SPDX-License-Identifier: MIT

import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/announcement_model.dart';
import '../../../auth/data/models/user_model.dart'; // Assuming UserModel with role and classroom info
import '../../notification/data/repositories/mock_notification_repository.dart'; // To generate notifications on publish

class MockAnnouncementRepository {
  MockAnnouncementRepository._privateConstructor();
  static final MockAnnouncementRepository instance = MockAnnouncementRepository._privateConstructor();

  final List<AnnouncementModel> _announcements = [];
  final ValueNotifier<List<AnnouncementModel>> notifier = ValueNotifier([]);

  // Seed with some demo announcements for the current mock user
  void seed(UserModel currentUser) {
    _announcements.clear();
    final now = DateTime.now();
    // Example announcements
    _announcements.addAll([
      AnnouncementModel(
        id: 'a1',
        title: 'Welcome to the new term!',
        description: 'We are excited to start a new term with fresh activities.',
        category: AnnouncementCategory.general,
        audience: AnnouncementAudience.everyone,
        state: AnnouncementState.published,
        importance: AnnouncementImportance.normal,
        publicationDate: now.subtract(const Duration(days: 2)),
        publisherId: 'admin1',
      ),
      AnnouncementModel(
        id: 'a2',
        title: 'Parent‑Teacher Meeting',
        description: 'Meeting scheduled for 15th Nov at 3 pm in the main hall.',
        category: AnnouncementCategory.events,
        audience: AnnouncementAudience.allParents,
        state: AnnouncementState.published,
        importance: AnnouncementImportance.important,
        publicationDate: now.subtract(const Duration(days: 1)),
        publisherId: 'admin1',
      ),
      AnnouncementModel(
        id: 'a3',
        title: 'Holiday Schedule',
        description: 'Nursery will be closed on 25th Dec and 1st Jan.',
        category: AnnouncementCategory.holidays,
        audience: AnnouncementAudience.everyone,
        state: AnnouncementState.draft,
        importance: AnnouncementImportance.normal,
        publicationDate: now.add(const Duration(days: 30)),
        publisherId: 'admin1',
      ),
    ]);
    _notify();
  }

  List<AnnouncementModel> getAll() => List.unmodifiable(_announcements);

  List<AnnouncementModel> getPublishedForUser(UserModel user) {
    return _announcements.where((a) {
      if (a.state != AnnouncementState.published) return false;
      // Audience filtering based on role and classroom
      switch (a.audience) {
        case AnnouncementAudience.allParents:
          return user.role == UserRole.parent;
        case AnnouncementAudience.allTeachers:
          return user.role == UserRole.teacher;
        case AnnouncementAudience.classroomParents:
          return user.role == UserRole.parent && a.classroomId != null && user.classroomIds.contains(a.classroomId);
        case AnnouncementAudience.classroomTeachers:
          return user.role == UserRole.teacher && a.classroomId != null && user.classroomIds.contains(a.classroomId);
        case AnnouncementAudience.everyone:
          return true;
      }
    }).toList();
  }

  // CRUD operations for admins
  void create(AnnouncementModel announcement) {
    _announcements.add(announcement);
    _notify();
  }

  void update(String id, AnnouncementModel updated) {
    final idx = _announcements.indexWhere((a) => a.id == id);
    if (idx != -1) {
      _announcements[idx] = updated;
      _notify();
    }
  }

  void publish(String id) {
    final idx = _announcements.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final ann = _announcements[idx];
      _announcements[idx] = ann.copyWith(state: AnnouncementState.published, publicationDate: DateTime.now());
      _notify();
      // Generate mock notifications for intended audience
      _generateNotifications(_announcements[idx]);
    }
  }

  void archive(String id) {
    final idx = _announcements.indexWhere((a) => a.id == id);
    if (idx != -1) {
      _announcements[idx] = _announcements[idx].copyWith(state: AnnouncementState.archived);
      _notify();
    }
  }

  void delete(String id) {
    _announcements.removeWhere((a) => a.id == id);
    _notify();
  }

  // Helper: generate a notification per recipient role
  void _generateNotifications(AnnouncementModel announcement) {
    // This demo creates a single notification per audience type; in a real app you would expand to each user.
    final notif = NotificationModel(
      id: 'notif_${announcement.id}_${DateTime.now().millisecondsSinceEpoch}',
      recipientId: 'mock_recipient', // placeholder – the UI will filter by audience later
      category: NotificationCategory.announcements,
      title: announcement.title,
      body: announcement.description,
      timestamp: DateTime.now(),
      priority: announcement.importance == AnnouncementImportance.important
          ? NotificationPriority.important
          : NotificationPriority.standard,
      targetReference: announcement.id,
    );
    MockNotificationRepository.instance._notifications.add(notif);
    MockNotificationRepository.instance._notify();
  }

  void _notify() {
    notifier.value = List.unmodifiable(_announcements);
  }
}

