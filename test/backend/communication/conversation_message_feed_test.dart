import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/communication/data/services/conversation_command_handler.dart';
import 'package:smartnest/features/communication/data/services/conversation_message_feed.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart';
import 'package:smartnest/features/communication/domain/conversation_security.dart';
import 'package:smartnest/features/communication/presentation/widgets/live_message_transcript.dart';

import 'support/memory_conversation_security.dart';

void main() {
  late MemoryConversationDirectory directory;
  late MemoryConversationStore store;
  late ConversationCommandHandler handler;
  late FixedCallerSession session;
  late ConversationMessageFeed feed;
  late List<DateTime> clock;
  late String conversationId;

  setUp(() async {
    directory = MemoryConversationDirectory()..seedTwoNurseries();
    store = MemoryConversationStore();
    clock = [DateTime.utc(2026, 11, 10, 9)];
    handler = ConversationCommandHandler(
      directory: directory,
      store: store,
      clock: () => clock.removeAt(0),
      nextMessageId: () => 'msg_generated',
    );
    session = FixedCallerSession(kasuniCaller);
    feed = ConversationMessageFeed(
      session: session,
      messages: store,
      commands: _HandlerTransport(handler, session),
      pageSize: 2,
    );
    final created = await handler.create(
      caller: kasuniCaller,
      clientData: {
        'childId': 'student_amaya',
        'counterpartUid': 'teacher_nethmi',
      },
    );
    conversationId = created.id;
  });

  tearDown(() => feed.dispose());

  test('concurrent sends both arrive once', () async {
    clock.addAll([
      DateTime.utc(2026, 11, 10, 10),
      DateTime.utc(2026, 11, 10, 11),
    ]);
    await feed.open(conversationId);
    await Future.wait([
      feed.send(body: 'From the parent', clientMessageId: 'one'),
      feed.send(body: 'Also from the parent', clientMessageId: 'two'),
    ]);
    await feed.settled;

    expect(feed.state.messages.map((message) => message.body).toSet(), {
      'From the parent',
      'Also from the parent',
    });
  });

  test('an earlier server timestamp sorts before a later one', () async {
    clock.addAll([
      DateTime.utc(2026, 11, 10, 12),
      DateTime.utc(2026, 11, 10, 10),
    ]);
    await feed.open(conversationId);
    await feed.send(body: 'Later stamp', clientMessageId: 'later');
    await feed.send(body: 'Earlier stamp', clientMessageId: 'earlier');
    await feed.settled;

    expect(feed.state.messages.map((message) => message.body), [
      'Earlier stamp',
      'Later stamp',
    ]);
  });

  test(
    'repeating a client message id does not create a second message',
    () async {
      clock.addAll([
        DateTime.utc(2026, 11, 10, 10),
        DateTime.utc(2026, 11, 10, 11),
      ]);
      await feed.open(conversationId);
      await feed.send(body: 'Hello once', clientMessageId: 'retry_1');
      await feed.send(body: 'Hello once', clientMessageId: 'retry_1');
      await feed.settled;

      expect(feed.state.messages, hasLength(1));
      expect(feed.state.messages.single.senderUid, 'parent_kasuni');
    },
  );

  test('unread cursors and older pages follow the server order', () async {
    clock.addAll([
      for (var hour = 10; hour <= 14; hour++) DateTime.utc(2026, 11, 10, hour),
    ]);
    for (var index = 0; index < 5; index++) {
      await handler.send(
        caller: index.isEven ? nethmiCaller : kasuniCaller,
        clientData: {
          'conversationId': conversationId,
          'body': 'Message $index',
          'clientMessageId': 'seed_$index',
        },
      );
    }

    session.caller = kasuniCaller;
    await feed.open(conversationId);
    await feed.settled;

    expect(feed.state.messages.map((message) => message.body), [
      'Message 3',
      'Message 4',
    ]);
    expect(feed.state.hasMore, isTrue);
    expect(feed.state.unreadCount, 3);

    await feed.loadOlder();
    expect(feed.state.messages.map((message) => message.body), [
      'Message 1',
      'Message 2',
      'Message 3',
      'Message 4',
    ]);

    await feed.loadOlder();
    expect(feed.state.messages.first.body, 'Message 0');
    expect(feed.state.hasMore, isFalse);

    final newestFromTeacher = feed.state.messages.lastWhere(
      (message) => message.senderUid == 'teacher_nethmi',
    );
    await feed.markRead(newestFromTeacher.id);
    expect(feed.state.unreadCount, 0);
  });

  test(
    'a nonmember cannot read or send, and attachments cannot embed bytes',
    () async {
      clock.add(DateTime.utc(2026, 11, 10, 10));
      await handler.send(
        caller: nethmiCaller,
        clientData: {
          'conversationId': conversationId,
          'body': 'Private classroom note',
          'clientMessageId': 'private_note',
        },
      );
      session.caller = sarahCaller;
      await feed.open(conversationId);
      await feed.settled;

      expect(feed.state.phase, MessageFeedPhase.error);
      expect(feed.state.messages, isEmpty);
      expect(
        feed.state.errorMessage,
        isNot(contains('Private classroom note')),
      );
      await expectLater(
        feed.send(body: 'Let me in', clientMessageId: 'intrude'),
        throwsA(isA<ConversationAccessDenied>()),
      );

      session.caller = kasuniCaller;
      clock.add(DateTime.utc(2026, 11, 10, 16));
      await expectLater(
        handler.send(
          caller: kasuniCaller,
          clientData: {
            'conversationId': conversationId,
            'body': 'See the photo',
            'clientMessageId': 'photo_1',
            'senderUid': 'teacher_nethmi',
            'attachment': {
              'bytes': 'AAAA',
              'storagePath':
                  'conversations/$conversationId/attachments/photo_1',
            },
          },
        ),
        throwsA(
          isA<ConversationAccessDenied>().having(
            (error) => error.code,
            'code',
            'privileged-field',
          ),
        ),
      );
      final stored = await handler.send(
        caller: kasuniCaller,
        clientData: {
          'conversationId': conversationId,
          'body': 'See the photo',
          'clientMessageId': 'photo_2',
          'attachment': {
            'storagePath': 'conversations/$conversationId/attachments/photo_2',
            'fileName': 'photo.jpg',
            'mimeType': 'image/jpeg',
            'sizeBytes': 1200,
          },
        },
      );
      expect(stored.senderUid, 'parent_kasuni');
      expect(stored.attachment?.storagePath, endsWith('/photo_2'));
      expect(stored.toMap().containsKey('bytes'), isFalse);
    },
  );

  testWidgets('live chat shows loading and then an access error', (
    tester,
  ) async {
    clock.add(DateTime.utc(2026, 11, 10, 15));
    await handler.send(
      caller: nethmiCaller,
      clientData: {
        'conversationId': conversationId,
        'body': 'Private classroom note',
        'clientMessageId': 'widget_private',
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: LiveMessageTranscript(feed: feed)),
      ),
    );
    expect(find.byKey(const Key('live_message_loading')), findsOneWidget);

    session.caller = sarahCaller;
    await feed.open(conversationId);
    await tester.pump();

    expect(find.byKey(const Key('live_message_error')), findsOneWidget);
    expect(find.text('Private classroom note'), findsNothing);
  });
}

class _HandlerTransport implements ConversationCommandTransport {
  _HandlerTransport(this._handler, this._session);

  final ConversationCommandHandler _handler;
  final FixedCallerSession _session;

  @override
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    final caller = await _session.currentCaller();
    if (caller == null) {
      throw const ConversationAccessDenied(
        'unauthenticated',
        'Sign in is required.',
      );
    }
    switch (name) {
      case 'communicationGetConversation':
        final conversation = await _handler.getConversation(
          caller: caller,
          conversationId: data['conversationId'] as String,
        );
        return conversation.toMap();
      case 'communicationSendMessage':
        final message = await _handler.send(caller: caller, clientData: data);
        return message.toMap();
      case 'communicationMarkRead':
        final cursor = await _handler.markRead(
          caller: caller,
          clientData: data,
        );
        return cursor.toMap();
      default:
        throw ArgumentError(name);
    }
  }
}
