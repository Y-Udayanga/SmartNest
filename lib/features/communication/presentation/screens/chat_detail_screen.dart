import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/dashboard_data_policy.dart';
import '../../../../core/services/live_dashboard_repositories.dart';

import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../data/models/attachment_model.dart';
import '../../data/models/conversation_model.dart';
import '../../data/repositories/mock_communication_repository.dart';
import '../../data/services/conversation_message_feed.dart';
import '../widgets/conversation_details_sheet.dart';
import '../widgets/live_message_transcript.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_composer.dart';
import '../widgets/typing_indicator.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Interactive Chat Detail Screen adhering to Requirements 4, 5, 6, 8, 9, 10, 13:
/// - Responsive message history with date separators
/// - Working message composer with local in-memory delivery
/// - Clearly labeled demo simulated reply action with typing indicator
/// - Privacy-aware conversation details sheet
/// - Copy and local deletion actions
class ChatDetailScreen extends StatefulWidget {
  final String conversationId;
  final UserRole? forcedViewerRole;
  final ConversationMessageFeed? liveFeed;

  const ChatDetailScreen({
    super.key,
    required this.conversationId,
    this.forcedViewerRole,
    this.liveFeed,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  MockCommunicationRepository get _repo => MockCommunicationRepository.instance;
  late final ConversationMessageFeed? _liveFeed;
  final ScrollController _scrollController = ScrollController();
  bool _isSimulatingReply = false;

  UserRole get _viewerRole {
    if (widget.forcedViewerRole != null) return widget.forcedViewerRole!;
    return AuthRepositoryProvider.instance.currentUser?.role ?? UserRole.parent;
  }

  String get _currentUserId {
    final user = AuthRepositoryProvider.instance.currentUser;
    if (user != null) return user.id;
    return _viewerRole == UserRole.parent ? 'user_parent_01' : 'teacher_1';
  }

  String get _currentUserName {
    final user = AuthRepositoryProvider.instance.currentUser;
    if (user != null) return user.fullName;
    return _viewerRole == UserRole.parent
        ? 'Kasuni Perera'
        : 'Ms. Nethmi Perera';
  }

  @override
  void initState() {
    super.initState();
    final hasFirebaseUser = FirebaseAuth.instance.currentUser != null;
    _liveFeed =
        widget.liveFeed ??
        (DashboardDataPolicy.useFixtures || !hasFirebaseUser
            ? null
            : liveDashboardMessageFeed());
    if (_liveFeed != null) {
      _liveFeed.addListener(_onRepoChanged);
      Future<void>.microtask(() {
        if (!mounted) return;
        _liveFeed.open(widget.conversationId);
      });
      return;
    }
    _repo.addListener(_onRepoChanged);
    // Automatically mark messages as read for this viewer upon opening
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _repo.markConversationAsRead(widget.conversationId, _viewerRole);
      _scrollToBottom(animate: false);
    });
  }

  @override
  void dispose() {
    if (_liveFeed != null) {
      _liveFeed.removeListener(_onRepoChanged);
    } else {
      _repo.removeListener(_onRepoChanged);
    }
    if (widget.liveFeed == null) _liveFeed?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        if (animate) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      }
    });
  }

  void _handleSendMessage(String text, AttachmentMetadata? attachment) {
    final sent = _repo.sendMessage(
      conversationId: widget.conversationId,
      content: text,
      attachment: attachment,
      senderRole: _viewerRole,
      senderName: _currentUserName,
      senderId: _currentUserId,
    );

    if (sent != null) {
      _scrollToBottom();
    }
  }

  void _triggerSimulatedReply(ConversationModel conversation) async {
    if (_isSimulatingReply) return;

    setState(() {
      _isSimulatingReply = true;
    });
    _scrollToBottom();

    // Subtle simulated typing delay (Requirement 8 & 13)
    await Future.delayed(const Duration(milliseconds: 900));

    if (!mounted) return;

    _repo.simulateReply(
      conversationId: widget.conversationId,
      receiverRole: _viewerRole,
    );

    setState(() {
      _isSimulatingReply = false;
    });
    _scrollToBottom();
  }

  String _formatDateSeparator(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);

    if (date == today) {
      return 'Today';
    } else if (today.difference(date).inDays == 1) {
      return 'Yesterday';
    } else {
      return DateFormat('MMMM d, yyyy').format(dt);
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    if (_liveFeed != null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.card,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: Text(
            'Messages',
            style: AppTextStyles.screenTitle(fontSize: 18),
          ),
        ),
        body: LiveMessageTranscript(feed: _liveFeed),
      );
    }

    final conversation = _repo.getConversationById(widget.conversationId);

    if (conversation == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Conversation')),
        body: const Center(child: Text('Conversation not found.')),
      );
    }

    final contactName = conversation.getContactName(_viewerRole);
    final contactAvatar = conversation.getContactAvatar(_viewerRole);
    final contactRole = conversation.getContactRoleLabel(_viewerRole);
    final isParentViewing = _viewerRole == UserRole.parent;
    final simulateButtonLabel = isParentViewing
        ? 'Simulate Teacher Reply'
        : 'Simulate Parent Reply';

    return Scaffold(
      backgroundColor: context.palette.background,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: context.palette.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 40,
        titleSpacing: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: context.palette.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: InkWell(
          onTap: () => ConversationDetailsSheet.show(
            context,
            conversation: conversation,
            viewerRole: _viewerRole,
          ),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primarySkyBlue, AppColors.lavender],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      contactAvatar,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contactName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardTitle(fontSize: 14.5),
                      ),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Child: ${conversation.childName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption(
                                fontSize: 11,
                                color: context.palette.mint,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '•',
                            style: TextStyle(
                              fontSize: 10,
                              color: context.palette.textMuted,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              contactRole,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption(
                                fontSize: 11,
                                color: context.palette.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            key: const Key('chat_detail_info_button'),
            tooltip: 'Conversation details & context',
            icon: Icon(
              Icons.info_outline_rounded,
              color: context.palette.sky,
              size: 22,
            ),
            onPressed: () => ConversationDetailsSheet.show(
              context,
              conversation: conversation,
              viewerRole: _viewerRole,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Demo Banner with Clearly Labeled Simulation Trigger (Requirement 8)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: context.palette.yellowTint,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.yellowDark.withValues(alpha: 0.25),
                  width: 0.8,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.science_outlined,
                  size: 16,
                  color: context.palette.yellow,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Demo Mode: Local simulated messages only',
                    style: AppTextStyles.caption(
                      fontSize: 11,
                      color: context.palette.yellow,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                InkWell(
                  key: const Key('simulate_reply_button'),
                  onTap: _isSimulatingReply
                      ? null
                      : () => _triggerSimulatedReply(conversation),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.yellowDark.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.smart_toy_outlined,
                          size: 13,
                          color: context.palette.yellow,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          simulateButtonLabel,
                          style: AppTextStyles.caption(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: context.palette.yellow,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Message history list
          Expanded(
            child: conversation.messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 44,
                            color: context.palette.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No messages yet. Say hello to your teacher!'.tr(),
                            key: const Key('chat_empty_messages_state'),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount:
                        conversation.messages.length + (_isSimulatingReply ? 1 : 0),
                    itemBuilder: (context, index) {
                // Show typing indicator at the end if simulating
                if (_isSimulatingReply &&
                    index == conversation.messages.length) {
                  return TypingIndicator(
                    label: isParentViewing
                        ? 'Teacher is typing (simulated)...'
                        : 'Parent is typing (simulated)...',
                  );
                }

                final message = conversation.messages[index];
                final isSentByMe = message.isSentBy(
                  _currentUserId,
                  _viewerRole,
                );

                // Date separator logic
                bool showDateSeparator = false;
                if (index == 0) {
                  showDateSeparator = true;
                } else {
                  final prevMessage = conversation.messages[index - 1];
                  if (!_isSameDay(prevMessage.timestamp, message.timestamp)) {
                    showDateSeparator = true;
                  }
                }

                return Column(
                  children: [
                    if (showDateSeparator) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: context.palette.border),
                          ),
                          child: Text(
                            _formatDateSeparator(message.timestamp),
                            style: AppTextStyles.caption(
                              fontSize: 11,
                              color: context.palette.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                    MessageBubble(
                      message: message,
                      isSentByMe: isSentByMe,
                      onDelete: () {
                        _repo.deleteLocallyCreatedMessage(
                          conversation.id,
                          message.id,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Message deleted from local state'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),

          // Bottom Message Composer
          MessageComposer(onSendMessage: _handleSendMessage),
        ],
      ),
    );
  }
}
