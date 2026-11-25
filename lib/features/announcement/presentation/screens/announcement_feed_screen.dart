// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';

import '../../data/models/announcement_model.dart';
import '../../data/repositories/mock_announcement_repository.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../../communication/data/repositories/firestore_announcement_repository.dart';

import '../../../../core/localization/app_strings.dart';
/// Announcement Feed Screen displaying role- and classroom-scoped nursery notices.
class AnnouncementFeedScreen extends StatefulWidget {
  final FirestoreAnnouncementRepository? liveRepository;
  final UserRole? forcedRole;

  const AnnouncementFeedScreen({
    super.key,
    this.liveRepository,
    this.forcedRole,
  });

  @override
  State<AnnouncementFeedScreen> createState() => _AnnouncementFeedScreenState();
}

class _AnnouncementFeedScreenState extends State<AnnouncementFeedScreen> {
  UserProfileModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  List<AnnouncementModel> _liveAnnouncements = [];

  @override
  void initState() {
    super.initState();
    _currentUser = MockAuthRepository.instance.currentUser;
    if (widget.liveRepository != null) {
      _loadLiveAnnouncements();
    } else if (_currentUser != null) {
      MockAnnouncementRepository.instance.seed(_currentUser!);
    }
  }

  UserRole get _effectiveRole =>
      widget.forcedRole ?? _currentUser?.role ?? UserRole.parent;

  Future<void> _loadLiveAnnouncements() async {
    if (widget.liveRepository == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await widget.liveRepository!.getAnnouncements();
      if (mounted) {
        setState(() {
          _liveAnnouncements = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Nursery Announcements'.tr()),
        leading: const BackButton(),
        actions: [
          if (widget.liveRepository != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadLiveAnnouncements,
            ),
        ],
      ),
      body: Column(
        children: [
          _buildScopeDisclaimer(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildScopeDisclaimer() {
    return Container(
      width: double.infinity,
      color: Colors.blue.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue.shade800, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Audience Scoped: Announcements are restricted by role and classroom. Audience rewriting is strictly blocked server-side.',
              style: TextStyle(
                fontSize: 11,
                color: Colors.blue.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.liveRepository != null) {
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
                  'Error loading announcements: $_errorMessage',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loadLiveAnnouncements,
                  child: Text('Retry'.tr()),
                ),
              ],
            ),
          ),
        );
      }
      if (_liveAnnouncements.isEmpty) {
        return const Center(
          child: Text('No announcements found for your class/role.'),
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _liveAnnouncements.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = _liveAnnouncements[index];
          return Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Chip(
                        label: Text(
                          item.state.name.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor:
                            item.state == AnnouncementState.published
                            ? Colors.green.shade100
                            : Colors.orange.shade100,
                        padding: EdgeInsets.zero,
                      ),
                      Text(
                        item.audience.name,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.description,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                  ),
                  if (_effectiveRole == UserRole.admin &&
                      item.state == AnnouncementState.draft) ...[
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () async {
                        await widget.liveRepository!.publishAnnouncement(
                          item.id,
                        );
                        _loadLiveAnnouncements();
                      },
                      child: const Text('Publish Announcement'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    }

    final repo = MockAnnouncementRepository.instance;
    final items = _effectiveRole == UserRole.admin
        ? repo.getAll()
        : (_currentUser != null
              ? repo.getPublishedForUser(_currentUser!)
              : repo.getAll());

    if (items.isEmpty) {
      return const Center(child: Text('No announcements available.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Chip(
                      label: Text(
                        item.state.name.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      backgroundColor: Colors.blue.shade100,
                    ),
                    Text(
                      item.audience.name,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.description,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
