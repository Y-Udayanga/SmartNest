import 'dart:async';
// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';

import '../../../../core/config/dashboard_data_policy.dart';
import '../../../../core/services/live_dashboard_repositories.dart';

import '../../data/models/notification_model.dart';
import '../../data/repositories/mock_notification_repository.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../communication/data/repositories/firestore_notification_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Notification Inbox Screen presenting recipient-scoped in-app notifications.
class NotificationInboxScreen extends StatefulWidget {
  final FirestoreNotificationRepository? liveRepository;

  const NotificationInboxScreen({super.key, this.liveRepository});

  @override
  State<NotificationInboxScreen> createState() =>
      _NotificationInboxScreenState();
}

class _NotificationInboxScreenState extends State<NotificationInboxScreen> {
  UserProfileModel? _currentUser;
  late final FirestoreNotificationRepository? _liveRepository;
  bool _isLoading = false;
  String? _errorMessage;
  List<NotificationModel> _liveNotifications = [];
  StreamSubscription<List<NotificationModel>>? _subscription;
  int _generation = 0;
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    _liveRepository =
        widget.liveRepository ??
        (DashboardDataPolicy.useFixtures ? null : liveDashboardNotifications());
    _currentUser = AuthRepositoryProvider.instance.currentUser;
    if (_liveRepository != null) {
      _loadLiveNotifications();
    } else if (_currentUser != null) {
      MockNotificationRepository.instance.seed(_currentUser!);
    }
  }

  Future<void> _loadLiveNotifications() async {
    if (_liveRepository == null) return;
    final generation = ++_generation;
    await _subscription?.cancel();
    if (!mounted || generation != _generation) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    _subscription = _liveRepository
        .watchNotifications(unreadOnly: _unreadOnly ? true : null)
        .listen(
          (list) {
            if (!mounted || generation != _generation) return;
            final ordered = [...list]
              ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
            setState(() {
              _liveNotifications = ordered;
              _isLoading = false;
            });
          },
          onError: (Object error) {
            if (!mounted || generation != _generation) return;
            setState(() {
              _errorMessage =
                  'Notifications could not be loaded. Please refresh.';
              _isLoading = false;
            });
          },
        );
  }

  @override
  void dispose() {
    _generation++;
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _applyAction(Future<dynamic> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The notification could not be updated. Please retry.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Notifications'.tr()),
        leading: const BackButton(),
        actions: [
          if (_liveRepository != null) ...[
            IconButton(
              icon: const Icon(Icons.done_all),
              tooltip: 'Mark all as read'.tr(),
              onPressed: () async {
                await _applyAction(() => _liveRepository.markAllAsRead());
                _loadLiveNotifications();
              },
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadLiveNotifications,
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          _buildFcmDisclaimer(),
          _buildFilterRow(),
          const Divider(height: 1),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildFcmDisclaimer() {
    final isDark = context.palette.isDark;
    return Container(
      width: double.infinity,
      color: isDark ? context.palette.card : Colors.deepPurple.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.notifications_active_outlined,
            color: isDark ? AppColors.lavender : Colors.deepPurple.shade700,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Your inbox updates live. Unread notifications appear on the bell in your dashboard.',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? context.palette.textSecondary : Colors.deepPurple.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          ChoiceChip(
            label: Text(
              'All',
              style: TextStyle(
                color: !_unreadOnly ? Colors.white : context.palette.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            selected: !_unreadOnly,
            selectedColor: AppColors.skyBlueDark,
            backgroundColor: context.palette.card,
            onSelected: (val) {
              if (val) {
                setState(() => _unreadOnly = false);
                if (_liveRepository != null) _loadLiveNotifications();
              }
            },
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: Text(
              'Unread',
              style: TextStyle(
                color: _unreadOnly ? Colors.white : context.palette.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            selected: _unreadOnly,
            selectedColor: AppColors.skyBlueDark,
            backgroundColor: context.palette.card,
            onSelected: (val) {
              if (val) {
                setState(() => _unreadOnly = true);
                if (_liveRepository != null) _loadLiveNotifications();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_liveRepository != null) {
      if (_isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_errorMessage != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 40, color: Colors.red),
                const SizedBox(height: 12),
                Text(
                  'Error: $_errorMessage',
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loadLiveNotifications,
                  child: Text('Retry'.tr()),
                ),
              ],
            ),
          ),
        );
      }
      if (_liveNotifications.isEmpty) {
        return const Center(
          child: Text('No notifications. You are all caught up!'),
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _liveNotifications.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = _liveNotifications[index];
          return Dismissible(
            key: Key('notif_${item.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              color: Colors.red,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            onDismissed: (_) async {
              await _liveRepository.dismiss(item.id);
            },
            child: Card(
              color: context.palette.isDark
                  ? (item.isRead ? context.palette.card : context.palette.skyTint)
                  : (item.isRead ? Colors.white : Colors.blue.shade50),
              elevation: context.palette.isDark ? 0 : 0.5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: context.palette.isDark
                      ? (item.isRead ? context.palette.border : AppColors.skyBlueDark.withValues(alpha: 0.5))
                      : (item.isRead ? Colors.transparent : Colors.blue.shade100),
                ),
              ),
              child: ListTile(
                leading: Icon(
                  item.isRead
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                  color: item.isRead
                      ? (context.palette.isDark ? context.palette.textSecondary : Colors.grey)
                      : (context.palette.isDark ? AppColors.skyBlueDark : Colors.blue),
                ),
                onTap: item.isRead
                    ? null
                    : () => _applyAction(
                        () => _liveRepository.markAsRead(item.id),
                      ),
                title: Text(
                  item.title,
                  style: TextStyle(
                    color: context.palette.textPrimary,
                    fontWeight: item.isRead
                        ? FontWeight.normal
                        : FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  item.body,
                  style: TextStyle(
                    color: context.palette.textSecondary,
                  ),
                ),
                trailing: !item.isRead
                    ? IconButton(
                        icon: const Icon(Icons.check, size: 20),
                        tooltip: 'Mark as read'.tr(),
                        onPressed: () async {
                          await _applyAction(
                            () => _liveRepository.markAsRead(item.id),
                          );
                          _loadLiveNotifications();
                        },
                      )
                    : null,
              ),
            ),
          );
        },
      );
    }

    final repo = MockNotificationRepository.instance;
    final items = _unreadOnly ? repo.getUnread() : repo.getAll();

    if (items.isEmpty) {
      return Center(
        child: Text(
          'No notifications. You are all caught up!',
          style: TextStyle(color: context.palette.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          color: context.palette.isDark
              ? (item.isRead ? context.palette.card : context.palette.skyTint)
              : (item.isRead ? Colors.white : Colors.blue.shade50),
          elevation: context.palette.isDark ? 0 : 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: context.palette.isDark
                  ? (item.isRead ? context.palette.border : AppColors.skyBlueDark.withValues(alpha: 0.5))
                  : (item.isRead ? Colors.transparent : Colors.blue.shade100),
            ),
          ),
          child: ListTile(
            leading: Icon(
              item.isRead
                  ? Icons.notifications_none
                  : Icons.notifications_active,
              color: item.isRead
                  ? (context.palette.isDark ? context.palette.textSecondary : Colors.grey)
                  : (context.palette.isDark ? AppColors.skyBlueDark : Colors.blue),
            ),
            title: Text(
              item.title,
              style: TextStyle(
                color: context.palette.textPrimary,
                fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: Text(
              item.body,
              style: TextStyle(
                color: context.palette.textSecondary,
              ),
            ),
            trailing: !item.isRead
                ? IconButton(
                    icon: const Icon(Icons.check, size: 20),
                    tooltip: 'Mark as read'.tr(),
                    onPressed: () {
                      setState(() => repo.markAsRead(item.id));
                    },
                  )
                : null,
          ),
        );
      },
    );
  }
}
