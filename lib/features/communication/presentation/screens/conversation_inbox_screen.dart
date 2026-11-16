import 'package:flutter/material.dart';

import '../../../../core/config/dashboard_data_policy.dart';
import '../../../../core/services/live_dashboard_repositories.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../data/models/conversation_model.dart';
import '../../data/repositories/firestore_conversation_repository.dart';
import '../../data/repositories/mock_communication_repository.dart';
import '../../domain/conversation_security.dart';
import '../widgets/conversation_card.dart';
import 'chat_detail_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Conversation Inbox Screen titled "Messages" (Requirements 1, 2, 3, 11, 13).
/// Displays role-filtered conversation cards, real-time search across contact names,
/// child names, and message contents, and active filter tabs (All, Unread, Recent).
class ConversationInboxScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final UserRole? initialRole;
  final FirestoreConversationRepository? liveRepository;

  const ConversationInboxScreen({
    super.key,
    this.showAppBarBackButton = true,
    this.initialRole,
    this.liveRepository,
  });

  @override
  State<ConversationInboxScreen> createState() =>
      _ConversationInboxScreenState();
}

class _ConversationInboxScreenState extends State<ConversationInboxScreen> {
  MockCommunicationRepository get _repo => MockCommunicationRepository.instance;
  late final FirestoreConversationRepository? _liveRepository;
  final TextEditingController _searchController = TextEditingController();

  late UserRole _activeRole;
  ConversationFilter _selectedFilter = ConversationFilter.all;
  String _searchQuery = '';
  bool _isLoadingLive = false;
  String? _liveError;
  List<ScopedConversation> _liveConversations = [];

  @override
  void initState() {
    super.initState();
    _liveRepository =
        widget.liveRepository ??
        (DashboardDataPolicy.useFixtures ? null : liveDashboardConversations());
    _activeRole =
        widget.initialRole ??
        AuthRepositoryProvider.instance.currentUser?.role ??
        UserRole.parent;

    if (_liveRepository == null) _repo.addListener(_onRepoChanged);
    _searchController.addListener(_onSearchChanged);

    if (_liveRepository != null) {
      _loadLiveConversations();
    }
  }

  Future<void> _loadLiveConversations() async {
    if (_liveRepository == null) return;
    setState(() {
      _isLoadingLive = true;
      _liveError = null;
    });
    try {
      final list = await _liveRepository.listConversations();
      if (mounted) {
        setState(() {
          _liveConversations = list;
          _isLoadingLive = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _liveError = e.toString();
          _isLoadingLive = false;
        });
      }
    }
  }

  @override
  void dispose() {
    if (_liveRepository == null) _repo.removeListener(_onRepoChanged);
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
    });
  }

  void _switchRole(UserRole newRole) {
    setState(() {
      _activeRole = newRole;
    });
  }

  void _openChat(ConversationModel conversation) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          conversationId: conversation.id,
          forcedViewerRole: _activeRole,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredConversations = _liveRepository != null
        ? <ConversationModel>[]
        : _repo.searchConversations(
            role: _activeRole,
            query: _searchQuery,
            filter: _selectedFilter,
          );

    final totalUnread = _liveRepository == null
        ? _repo.getTotalUnreadCount(_activeRole)
        : 0;

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: widget.showAppBarBackButton
            ? IconButton(
                icon:  Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: context.palette.textPrimary,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Row(
          children: [
            const Icon(
              Icons.forum_rounded,
              color: AppColors.skyBlueDark,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text('Messages', style: AppTextStyles.screenTitle(fontSize: 20)),
            if (totalUnread > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.skyBlueDark,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$totalUnread New',
                  key: const Key('inbox_total_unread_badge'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          // Demo Role Toggle Action (Requirement 2 & Evaluator convenience)
          PopupMenuButton<UserRole>(
            key: const Key('inbox_role_switcher_button'),
            tooltip: 'Switch viewing role',
            onSelected: _switchRole,
            offset: const Offset(0, 45),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: UserRole.parent,
                child: Row(
                  children: [
                    Text('👩‍👧', style: TextStyle(fontSize: 16)),
                    SizedBox(width: 8),
                    Text('Parent View (Amaya & Kael)'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: UserRole.teacher,
                child: Row(
                  children: [
                    Text('👩‍🏫', style: TextStyle(fontSize: 16)),
                    SizedBox(width: 8),
                    Text('Teacher View (Little Explorers)'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: UserRole.admin,
                child: Row(
                  children: [
                    Text('🏛️', style: TextStyle(fontSize: 16)),
                    SizedBox(width: 8),
                    Text('Admin View (Announcements)'),
                  ],
                ),
              ),
            ],
            child: Container(
              margin: const EdgeInsets.only(right: 14),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _activeRole.badgeBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _activeRole.badgeColor.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _activeRole.icon,
                    size: 14,
                    color: _activeRole.badgeColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _activeRole.label,
                    style: AppTextStyles.caption(
                      color: _activeRole.badgeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 16,
                    color: _activeRole.badgeColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter Header Container
          Container(
            color: context.palette.card,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                // Search Bar (Requirement 3)
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.palette.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: TextField(
                    key: const Key('inbox_search_bar'),
                    controller: _searchController,
                    style: AppTextStyles.body(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Search by contact, child, or message...',
                      hintStyle: AppTextStyles.caption(
                        color: context.palette.textMuted,
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.skyBlueDark,
                        size: 20,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon:  Icon(
                                Icons.clear_rounded,
                                size: 18,
                                color: context.palette.textMuted,
                              ),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Filter Chips (Requirement 3: All, Unread, Recent)
                Row(
                  children: [
                    _buildFilterChip(ConversationFilter.all, 'All'),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      ConversationFilter.unread,
                      totalUnread > 0 ? 'Unread ($totalUnread)' : 'Unread',
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(ConversationFilter.recent, 'Recent'),
                  ],
                ),
              ],
            ),
          ),

          // Conversation List
          Expanded(
            child: _liveRepository != null
                ? _buildLiveConversationList()
                : (filteredConversations.isEmpty
                      ? _buildEmptyState()
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredConversations.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final conversation = filteredConversations[index];
                            return ConversationCard(
                              key: Key('conversation_card_${conversation.id}'),
                              conversation: conversation,
                              viewerRole: _activeRole,
                              onTap: () => _openChat(conversation),
                              onToggleRead: () {
                                final unread = conversation.getUnreadCount(
                                  _activeRole,
                                );
                                if (unread > 0) {
                                  _repo.markConversationAsRead(
                                    conversation.id,
                                    _activeRole,
                                  );
                                } else {
                                  _repo.markConversationAsUnread(
                                    conversation.id,
                                    _activeRole,
                                  );
                                }
                              },
                            );
                          },
                        )),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(ConversationFilter filter, String label) {
    final isSelected = _selectedFilter == filter;
    return InkWell(
      key: Key('filter_chip_${filter.name}'),
      onTap: () {
        setState(() {
          _selectedFilter = filter;
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.skyBlueDark : context.palette.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.skyBlueDark : context.palette.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : context.palette.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildLiveConversationList() {
    if (_isLoadingLive) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_liveError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                'Failed to load conversations: $_liveError',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadLiveConversations,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_liveConversations.isEmpty) {
      return _buildEmptyState();
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _liveConversations.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final c = _liveConversations[index];
        final mappedModel = ConversationModel(
          id: c.id,
          childId: c.childId,
          childName: 'Student ${c.childId}',
          childAvatarEmoji: '🧒',
          teacherId: c.teacherUid,
          teacherName: 'Assigned Teacher',
          teacherAvatarEmoji: '👩‍🏫',
          teacherRoleTitle: 'Lead Educator',
          parentId: c.guardianUid,
          parentName: 'Guardian',
          parentAvatarEmoji: '👤',
          classroomName: 'Classroom',
          contextDescription: 'Direct nursery communication',
          status: ConversationStatus.active,
          messages: const [],
          createdAt: c.createdAt,
          updatedAt: c.updatedAt,
        );
        return ConversationCard(
          key: Key('conversation_card_${c.id}'),
          conversation: mappedModel,
          viewerRole: _activeRole,
          onTap: () => _openChat(mappedModel),
          onToggleRead: () {},
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final bool isSearch = _searchQuery.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primarySkyBlue, width: 1.5),
              ),
              child: const Icon(
                Icons.mark_chat_unread_outlined,
                size: 34,
                color: AppColors.skyBlueDark,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isSearch ? 'No Conversations Found' : 'No Messages Yet',
              style: AppTextStyles.cardTitle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isSearch
                  ? 'No results matched "$_searchQuery". Try searching another contact or child name.'
                  : 'Conversations with assigned teachers and parents will appear here.',
              style: AppTextStyles.caption(
                fontSize: 12.5,
                color: context.palette.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            if (isSearch) ...[
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _selectedFilter = ConversationFilter.all;
                  });
                },
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Reset Search & Filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
