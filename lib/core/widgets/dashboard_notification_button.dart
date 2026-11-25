import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../services/live_dashboard_repositories.dart';
import '../../features/notification/presentation/screens/notification_inbox_screen.dart';

/// Switch subscriptions immediately when the signed-in identity changes.
Stream<int> watchDashboardUnreadCount() {
  if (Firebase.apps.isEmpty) return Stream.value(0);
  return Stream.multi((sink) {
    StreamSubscription<int>? notifications;
    var generation = 0;
    final auth = FirebaseAuth.instance;
    final session = auth.idTokenChanges().listen((user) async {
      final current = ++generation;
      final previous = notifications;
      notifications = null;
      sink.add(0);
      unawaited(previous?.cancel());
      if (user == null) return;
      try {
        final claims = (await user.getIdTokenResult()).claims;
        if (current != generation || auth.currentUser?.uid != user.uid) return;
        if (!const ['parent', 'teacher', 'admin'].contains(claims?['role']) ||
            claims?['nurseryId'] is! String) {
          return;
        }
        notifications = liveDashboardNotifications().watchUnreadCount().listen(
          (count) {
            if (current == generation) sink.add(count);
          },
          onError: (Object error) {
            if (current == generation) sink.addError(error);
          },
        );
      } catch (error) {
        if (current == generation) sink.addError(error);
      }
    }, onError: sink.addError);
    sink.onCancel = () async {
      generation++;
      await session.cancel();
      await notifications?.cancel();
    };
  });
}

class DashboardNotificationButton extends StatefulWidget {
  const DashboardNotificationButton({
    super.key,
    this.unreadCounts,
    this.onOpen,
  });
  final Stream<int>? unreadCounts;
  final VoidCallback? onOpen;
  @override
  State<DashboardNotificationButton> createState() =>
      _DashboardNotificationButtonState();
}

class _DashboardNotificationButtonState
    extends State<DashboardNotificationButton> {
  late Stream<int> _counts;
  @override
  void initState() {
    super.initState();
    _counts = widget.unreadCounts ?? watchDashboardUnreadCount();
  }

  @override
  void didUpdateWidget(DashboardNotificationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unreadCounts != widget.unreadCounts) {
      _counts = widget.unreadCounts ?? watchDashboardUnreadCount();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
    stream: _counts,
    initialData: 0,
    builder: (context, snapshot) {
      final count = snapshot.data ?? 0;
      return IconButton(
        tooltip: snapshot.hasError
            ? 'Notifications unavailable. Open to retry.'
            : 'Notifications, $count unread',
        onPressed:
            widget.onOpen ??
            () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const NotificationInboxScreen(),
              ),
            ),
        icon: Badge(
          isLabelVisible: count > 0,
          label: Text(count > 99 ? '99+' : '$count'),
          child: const Icon(Icons.notifications_none_rounded),
        ),
      );
    },
  );
}
