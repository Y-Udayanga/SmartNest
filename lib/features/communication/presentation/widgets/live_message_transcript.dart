import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/models/user_role.dart';
import '../../data/models/message_model.dart';
import '../../data/services/conversation_message_feed.dart';
import 'message_bubble.dart';
import 'message_composer.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Live transcript for Firestore-backed messages.
///
/// The demo inbox keeps using the mock repository. This view is the live
/// path: server timestamps, paged history, read cursors, and visible
/// loading or error states.
class LiveMessageTranscript extends StatelessWidget {
  const LiveMessageTranscript({super.key, required this.feed});

  final ConversationMessageFeed feed;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: feed,
      builder: (context, _) {
        final state = feed.state;
        return Column(
          children: [
            if (state.phase == MessageFeedPhase.ready)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                color: context.palette.card,
                child: Text(
                  state.unreadCount == 0
                      ? 'All messages read'
                      : '${state.unreadCount} unread',
                  key: const Key('live_unread_count'),
                  style: AppTextStyles.caption(
                    fontSize: 12,
                    color: context.palette.sky,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Expanded(child: _body(context, state)),
            if (state.sendError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  state.sendError!,
                  key: const Key('live_send_error'),
                  style: AppTextStyles.caption(
                    fontSize: 12,
                    color: context.palette.peach,
                  ),
                ),
              ),
            MessageComposer(
              onSendMessage: (text, attachment) async {
                if (attachment != null) {
                  feed.reportSendError(
                    'Files stay outside Firestore. Send a storage reference, not the file itself.',
                  );
                  return;
                }
                try {
                  await feed.send(
                    body: text,
                    clientMessageId:
                        'local_${DateTime.now().microsecondsSinceEpoch}',
                  );
                } on Object {
                  // The feed records [MessageFeedState.sendError] for the banner.
                }
              },
            ),
          ],
        );
      },
    );
  }

  Widget _body(BuildContext context, MessageFeedState state) {
    if (state.phase == MessageFeedPhase.loading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('live_message_loading')),
      );
    }
    if (state.phase == MessageFeedPhase.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: context.palette.peach,
              ),
              const SizedBox(height: 12),
              Text(
                state.errorMessage ?? 'Messages could not be loaded.',
                key: const Key('live_message_error'),
                textAlign: TextAlign.center,
                style: AppTextStyles.body(fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                key: const Key('live_message_retry'),
                onPressed: () {
                  final convId = feed.state.messages.isNotEmpty
                      ? feed.state.messages.first.conversationId
                      : null;
                  // Retry load
                  feed.loadOlder();
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text('Retry'.tr()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.skyBlueDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (state.messages.isEmpty) {
      return Center(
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
                key: const Key('live_message_empty'),
                textAlign: TextAlign.center,
                style: AppTextStyles.body(fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }
    final viewerUid = state.viewerUid;
    return Column(
      children: [
        if (state.hasMore)
          TextButton(
            key: const Key('live_load_older'),
            onPressed: state.loadingOlder ? null : feed.loadOlder,
            child: Text(
              state.loadingOlder ? 'Loading…' : 'Load older messages',
            ),
          ),
        Expanded(
          child: ListView.builder(
            key: const Key('live_message_list'),
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: state.messages.length,
            itemBuilder: (context, index) {
              final message = state.messages[index];
              final mine = message.senderUid == viewerUid;
              return MessageBubble(
                key: Key('live_message_${message.id}'),
                message: ChatMessage(
                  id: message.id,
                  conversationId: message.conversationId,
                  senderId: message.senderUid,
                  senderName: mine ? 'You' : 'Participant',
                  senderRole: UserRole.parent,
                  content: message.body,
                  timestamp: message.createdAt.toLocal(),
                  isRead: true,
                ),
                isSentByMe: mine,
              );
            },
          ),
        ),
      ],
    );
  }
}
