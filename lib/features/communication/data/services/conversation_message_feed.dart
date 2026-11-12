import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/conversation_security.dart';
import '../sources/conversation_security_ports.dart';

enum MessageFeedPhase { loading, ready, error }

/// Live message state for one conversation.
///
/// [messages] are always ordered by server timestamp, then message id.
class MessageFeedState {
  const MessageFeedState({
    required this.phase,
    required this.messages,
    required this.hasMore,
    required this.loadingOlder,
    required this.sending,
    required this.unreadCount,
    this.errorMessage,
    this.sendError,
    this.viewerUid,
  });

  const MessageFeedState.loading()
    : phase = MessageFeedPhase.loading,
      messages = const [],
      hasMore = false,
      loadingOlder = false,
      sending = false,
      unreadCount = 0,
      errorMessage = null,
      sendError = null,
      viewerUid = null;

  final MessageFeedPhase phase;
  final List<ScopedMessage> messages;
  final bool hasMore;
  final bool loadingOlder;
  final bool sending;
  final int unreadCount;
  final String? errorMessage;
  final String? sendError;
  final String? viewerUid;

  MessageFeedState copyWith({
    MessageFeedPhase? phase,
    List<ScopedMessage>? messages,
    bool? hasMore,
    bool? loadingOlder,
    bool? sending,
    int? unreadCount,
    String? errorMessage,
    String? sendError,
    String? viewerUid,
    bool clearError = false,
    bool clearSendError = false,
  }) {
    return MessageFeedState(
      phase: phase ?? this.phase,
      messages: messages ?? this.messages,
      hasMore: hasMore ?? this.hasMore,
      loadingOlder: loadingOlder ?? this.loadingOlder,
      sending: sending ?? this.sending,
      unreadCount: unreadCount ?? this.unreadCount,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      sendError: clearSendError ? null : sendError ?? this.sendError,
      viewerUid: viewerUid ?? this.viewerUid,
    );
  }
}

/// Reads a paginated realtime message log and writes through the callable.
class ConversationMessageFeed extends ChangeNotifier {
  ConversationMessageFeed({
    required this._session,
    required this._messages,
    required this._commands,
    this.pageSize = 30,
  });

  final CallerSessionSource _session;
  final ConversationSecurityStore _messages;
  final ConversationCommandTransport _commands;
  final int pageSize;

  MessageFeedState state = const MessageFeedState.loading();

  String? _conversationId;
  List<ScopedMessage> _older = [];
  StreamSubscription<List<ScopedMessage>>? _subscription;
  int _openGeneration = 0;
  Future<void> _pending = Future<void>.value();

  /// Completes after queued snapshot and pagination checks finish.
  Future<void> get settled => _pending;

  Future<void> open(String conversationId) async {
    final generation = ++_openGeneration;
    await _subscription?.cancel();
    _subscription = null;
    _conversationId = conversationId;
    _older = [];
    state = const MessageFeedState.loading();
    notifyListeners();
    try {
      final caller = await _requireCaller();
      await _commands.call('communicationGetConversation', {
        'conversationId': conversationId,
      });
      if (generation != _openGeneration) return;
      final firstEvent = Completer<void>();
      _subscription = _messages
          .watchLatest(conversationId: conversationId, limit: pageSize)
          .listen(
            (latest) {
              final update = _onLatest(generation, caller.uid, latest);
              _pending = _pending.then((_) => update);
              update.whenComplete(() {
                if (!firstEvent.isCompleted) firstEvent.complete();
              });
            },
            onError: (Object error) {
              if (generation != _openGeneration) return;
              state = state.copyWith(
                phase: MessageFeedPhase.error,
                errorMessage: _errorText(error),
                messages: const [],
                viewerUid: caller.uid,
              );
              notifyListeners();
              if (!firstEvent.isCompleted) firstEvent.complete();
            },
          );
      await firstEvent.future;
    } catch (error) {
      if (generation != _openGeneration) return;
      state = MessageFeedState(
        phase: MessageFeedPhase.error,
        messages: const [],
        hasMore: false,
        loadingOlder: false,
        sending: false,
        unreadCount: 0,
        errorMessage: _errorText(error),
      );
      notifyListeners();
    }
  }

  Future<void> loadOlder() async {
    final conversationId = _conversationId;
    final oldest = state.messages.isEmpty ? null : state.messages.first;
    if (conversationId == null ||
        oldest == null ||
        !state.hasMore ||
        state.loadingOlder) {
      return;
    }
    state = state.copyWith(loadingOlder: true, clearSendError: true);
    notifyListeners();
    try {
      final page = await _messages.olderMessages(
        conversationId: conversationId,
        limit: pageSize,
        createdAt: oldest.createdAt,
        messageId: oldest.id,
      );
      if (page.isEmpty) {
        state = state.copyWith(hasMore: false, loadingOlder: false);
        notifyListeners();
        return;
      }
      _older = _merge(_older, page);
      final hasMore = page.length == pageSize
          ? (await _messages.olderMessages(
              conversationId: conversationId,
              limit: 1,
              createdAt: page.first.createdAt,
              messageId: page.first.id,
            )).isNotEmpty
          : false;
      state = state.copyWith(
        messages: _merge(state.messages, page),
        hasMore: hasMore,
        loadingOlder: false,
      );
      notifyListeners();
    } catch (error) {
      state = state.copyWith(loadingOlder: false, sendError: _errorText(error));
      notifyListeners();
    }
  }

  void reportSendError(String message) {
    state = state.copyWith(sendError: message);
    notifyListeners();
  }

  Future<ScopedMessage> send({
    required String body,
    required String clientMessageId,
    SafeAttachmentRef? attachment,
  }) async {
    final conversationId = _conversationId;
    if (conversationId == null) {
      throw const ConversationAccessDenied(
        'invalid-argument',
        'Open a conversation before sending.',
      );
    }
    state = state.copyWith(sending: true, clearSendError: true);
    notifyListeners();
    try {
      final raw = await _commands.call('communicationSendMessage', {
        'conversationId': conversationId,
        'body': body,
        'clientMessageId': clientMessageId,
        'attachment': ?attachment?.toMap(),
      });
      final caller = await _requireCaller();
      final message = ScopedMessage.fromMap(raw);
      if (message.senderUid != caller.uid ||
          message.conversationId != conversationId) {
        throw const ConversationAccessDenied(
          'forbidden',
          'The stored message identity does not match the signed-in caller.',
        );
      }
      state = state.copyWith(sending: false);
      notifyListeners();
      return message;
    } catch (error) {
      state = state.copyWith(sending: false, sendError: _errorText(error));
      notifyListeners();
      rethrow;
    }
  }

  Future<void> markRead(String messageId) async {
    final conversationId = _conversationId;
    if (conversationId == null) return;
    final raw = await _commands.call('communicationMarkRead', {
      'conversationId': conversationId,
      'messageId': messageId,
    });
    final caller = await _requireCaller();
    if (raw['uid'] != caller.uid) {
      throw const ConversationAccessDenied(
        'forbidden',
        'A read cursor can only be stored for the signed-in participant.',
      );
    }
    final lastReadMessageId = raw['lastReadMessageId'];
    final lastReadAt = raw['lastReadAt'];
    if (lastReadMessageId is! String) {
      throw const ConversationAccessDenied(
        'invalid-argument',
        'The read cursor did not name a message.',
      );
    }
    final cursor = MessageReadCursor(
      conversationId: conversationId,
      uid: caller.uid,
      lastReadMessageId: lastReadMessageId,
      lastReadAt: readSecurityTimestamp(lastReadAt),
      nurseryId: caller.nurseryId,
    );
    final allMessages = await _messages.listMessages(conversationId);
    state = state.copyWith(
      unreadCount: unreadMessageCount(
        messages: allMessages,
        viewerUid: caller.uid,
        cursor: cursor,
      ),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _openGeneration += 1;
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _onLatest(
    int generation,
    String viewerUid,
    List<ScopedMessage> latest,
  ) async {
    if (generation != _openGeneration) return;
    final conversationId = _conversationId;
    if (conversationId == null) return;
    final cursor = await _messages.getReadCursor(conversationId, viewerUid);
    final allMessages = await _messages.listMessages(conversationId);
    if (generation != _openGeneration) return;
    final merged = _merge(_older, latest);
    final oldest = merged.isEmpty ? null : merged.first;
    final hasMore = oldest == null
        ? false
        : (await _messages.olderMessages(
            conversationId: conversationId,
            limit: 1,
            createdAt: oldest.createdAt,
            messageId: oldest.id,
          )).isNotEmpty;
    if (generation != _openGeneration) return;
    state = MessageFeedState(
      phase: MessageFeedPhase.ready,
      messages: merged,
      hasMore: hasMore,
      loadingOlder: false,
      sending: state.sending,
      unreadCount: unreadMessageCount(
        messages: allMessages,
        viewerUid: viewerUid,
        cursor: cursor,
      ),
      sendError: state.sendError,
      viewerUid: viewerUid,
    );
    notifyListeners();
  }

  Future<VerifiedCaller> _requireCaller() async {
    final caller = await _session.currentCaller();
    if (caller == null) {
      throw const ConversationAccessDenied(
        'unauthenticated',
        'Sign in is required before opening messages.',
      );
    }
    return caller;
  }
}

List<ScopedMessage> _merge(
  List<ScopedMessage> older,
  List<ScopedMessage> latest,
) {
  final byId = <String, ScopedMessage>{};
  for (final message in [...older, ...latest]) {
    byId[message.id] = message;
  }
  final merged = byId.values.toList();
  merged.sort(compareMessages);
  return merged;
}

int compareMessages(ScopedMessage a, ScopedMessage b) {
  final time = a.createdAt.compareTo(b.createdAt);
  if (time != 0) return time;
  return a.id.compareTo(b.id);
}

int unreadMessageCount({
  required List<ScopedMessage> messages,
  required String viewerUid,
  required MessageReadCursor? cursor,
}) {
  return messages.where((message) {
    if (message.senderUid == viewerUid) return false;
    if (cursor == null || cursor.lastReadMessageId.isEmpty) return true;
    final time = message.createdAt.compareTo(cursor.lastReadAt);
    if (time > 0) return true;
    if (time < 0) return false;
    return message.id.compareTo(cursor.lastReadMessageId) > 0;
  }).length;
}

String _errorText(Object error) {
  if (error is ConversationAccessDenied) return error.message;
  return 'Messages could not be loaded.';
}
