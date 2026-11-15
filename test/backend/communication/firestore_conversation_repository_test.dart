import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/communication/data/repositories/firestore_conversation_repository.dart';
import 'package:smartnest/features/communication/data/services/conversation_command_handler.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart';
import 'package:smartnest/features/communication/domain/conversation_security.dart';

import 'support/memory_conversation_security.dart';

void main() {
  late MemoryConversationDirectory directory;
  late MemoryConversationStore store;
  late ConversationCommandHandler handler;
  late FixedCallerSession session;
  late _RecordingTransport transport;
  late _RecordingGateway gateway;
  late FirestoreConversationRepository repository;

  setUp(() {
    directory = MemoryConversationDirectory()..seedTwoNurseries();
    store = MemoryConversationStore();
    handler = ConversationCommandHandler(
      directory: directory,
      store: store,
      clock: () => DateTime.utc(2026, 11, 10, 12),
      nextMessageId: () => 'msg_live_1',
    );
    session = FixedCallerSession(kasuniCaller);
    transport = _RecordingTransport(handler, session);
    gateway = _RecordingGateway();
    repository = FirestoreConversationRepository(
      session: session,
      conversations: gateway,
      commands: transport,
    );
  });

  test(
    'queries are limited to the token nursery and participant uid',
    () async {
      await repository.listConversations(childId: 'student_amaya');

      expect(gateway.nurseryId, 'nursery_a');
      expect(gateway.participantUid, 'parent_kasuni');
      expect(gateway.childId, 'student_amaya');
    },
  );

  test('a leaked thread for another student is not returned', () async {
    gateway.leak = true;
    gateway.rows.add(
      _thread(
        id: 'conv_liam',
        childId: 'student_liam',
        guardianUid: 'parent_nuwan',
        teacherUid: 'teacher_nethmi',
      ),
    );
    gateway.rows.add(
      _thread(
        id: 'conv_amaya',
        childId: 'student_amaya',
        guardianUid: 'parent_kasuni',
        teacherUid: 'teacher_nethmi',
      ),
    );

    final visible = await repository.listConversations();

    expect(visible.map((row) => row.childId), ['student_amaya']);
    await expectLater(
      repository.getConversation('conv_liam'),
      throwsA(
        isA<ConversationAccessDenied>().having(
          (error) => error.code,
          'code',
          'not-participant',
        ),
      ),
    );
    expect(gateway.messageReads, 0);
  });

  test(
    'unrelated parent cannot create a thread through the live repository',
    () async {
      session.caller = kasuniCaller;

      await expectLater(
        repository.createConversation(
          childId: 'student_liam',
          counterpartUid: 'teacher_nethmi',
        ),
        throwsA(
          isA<ConversationAccessDenied>().having(
            (error) => error.code,
            'code',
            'unrelated-parent',
          ),
        ),
      );
      expect(transport.payloads.single.keys, ['childId', 'counterpartUid']);
      expect(transport.payloads.single.containsKey('nurseryId'), isFalse);
      expect(transport.payloads.single.containsKey('role'), isFalse);
      expect(store.conversations, isEmpty);
    },
  );

  test(
    'assigned teacher creates a thread and message author stays the caller',
    () async {
      session.caller = nethmiCaller;

      final created = await repository.createConversation(
        childId: 'student_liam',
        counterpartUid: 'parent_nuwan',
      );
      final message = await repository.sendMessage(
        conversationId: created.id,
        content: 'Liam rested after lunch.',
      );

      expect(
        created.participantUids,
        containsAll(['teacher_nethmi', 'parent_nuwan']),
      );
      expect(created.childId, 'student_liam');
      expect(message.senderUid, 'teacher_nethmi');
      expect(transport.names, [
        'communicationCreateConversation',
        'communicationSendMessage',
      ]);
      expect(transport.payloads.last.containsKey('senderUid'), isFalse);
    },
  );

  test(
    'unassigned teacher cannot create a thread for another classroom',
    () async {
      session.caller = sarahCaller;

      await expectLater(
        repository.createConversation(
          childId: 'student_amaya',
          counterpartUid: 'parent_kasuni',
        ),
        throwsA(
          isA<ConversationAccessDenied>().having(
            (error) => error.code,
            'code',
            'unassigned-teacher',
          ),
        ),
      );
      expect(store.conversations, isEmpty);
    },
  );

  test('a callable response with a spoofed author is rejected', () async {
    final spoofing = _SpoofingTransport();
    final guarded = FirestoreConversationRepository(
      session: FixedCallerSession(kasuniCaller),
      conversations: gateway,
      commands: spoofing,
    );

    await expectLater(
      guarded.sendMessage(
        conversationId:
            'conv_nursery_a_student_amaya_parent_kasuni_teacher_nethmi',
        content: 'Hello',
      ),
      throwsA(
        isA<ConversationAccessDenied>().having(
          (error) => error.code,
          'code',
          'forbidden',
        ),
      ),
    );
  });
}

Map<String, dynamic> _thread({
  required String id,
  required String childId,
  required String guardianUid,
  required String teacherUid,
}) {
  return {
    'id': id,
    'nurseryId': 'nursery_a',
    'childId': childId,
    'classroomId': 'classroom_explorers',
    'participantUids': [guardianUid, teacherUid],
    'guardianUid': guardianUid,
    'teacherUid': teacherUid,
    'status': 'active',
    'createdAt': '2026-11-10T12:00:00.000Z',
    'updatedAt': '2026-11-10T12:00:00.000Z',
    'lastMessagePreview': 'private note',
  };
}

class _RecordingGateway implements ConversationQueryGateway {
  final List<Map<String, dynamic>> rows = [];
  String? nurseryId;
  String? participantUid;
  String? childId;
  bool leak = false;
  int messageReads = 0;

  @override
  Future<Map<String, dynamic>?> getConversation(String id) async {
    for (final row in rows) {
      if (row['id'] == id) return row;
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> queryConversations({
    required String nurseryId,
    required String participantUid,
    String? childId,
  }) async {
    this.nurseryId = nurseryId;
    this.participantUid = participantUid;
    this.childId = childId;
    if (leak) return rows;
    return rows.where((row) {
      final participants = (row['participantUids'] as List).cast<String>();
      final childMatches = childId == null || row['childId'] == childId;
      return row['nurseryId'] == nurseryId &&
          participants.contains(participantUid) &&
          childMatches;
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> queryMessages({
    required String conversationId,
    required String nurseryId,
    required String participantUid,
  }) async {
    messageReads += 1;
    return const [];
  }
}

class _RecordingTransport implements ConversationCommandTransport {
  _RecordingTransport(this._handler, this._session);

  final ConversationCommandHandler _handler;
  final FixedCallerSession _session;
  final List<String> names = [];
  final List<Map<String, dynamic>> payloads = [];

  @override
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    names.add(name);
    payloads.add(Map<String, dynamic>.from(data));
    final caller = await _session.currentCaller();
    if (caller == null) {
      throw const ConversationAccessDenied(
        'unauthenticated',
        'Sign in is required.',
      );
    }
    if (name == 'communicationCreateConversation') {
      final created = await _handler.create(caller: caller, clientData: data);
      return created.toMap();
    }
    if (name == 'communicationSendMessage') {
      final message = await _handler.send(caller: caller, clientData: data);
      return message.toMap();
    }
    throw ArgumentError(name);
  }
}

class _SpoofingTransport implements ConversationCommandTransport {
  @override
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    return {
      'id': 'msg_spoofed',
      'conversationId': data['conversationId'],
      'nurseryId': 'nursery_a',
      'childId': 'student_amaya',
      'senderUid': 'teacher_nethmi',
      'content': data['content'],
      'createdAt': '2026-11-10T12:00:00.000Z',
    };
  }
}
