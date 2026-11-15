import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/communication/data/services/conversation_command_handler.dart';
import 'package:smartnest/features/communication/domain/conversation_security.dart';

import 'support/memory_conversation_security.dart';

void main() {
  late MemoryConversationDirectory directory;
  late MemoryConversationStore store;
  late ConversationCommandHandler handler;

  setUp(() {
    directory = MemoryConversationDirectory()..seedTwoNurseries();
    store = MemoryConversationStore();
    var sequence = 0;
    handler = ConversationCommandHandler(
      directory: directory,
      store: store,
      clock: () => DateTime.utc(2026, 11, 10, 12),
      nextMessageId: () {
        sequence += 1;
        return 'msg_$sequence';
      },
    );
  });

  Future<ConversationAccessDenied> denied(
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on ConversationAccessDenied catch (error) {
      return error;
    }
    fail('Expected conversation access to be denied');
  }

  test(
    'token claims supply identity and ignore requested privilege fields',
    () {
      final caller = VerifiedCaller.fromTokenClaims({
        'uid': 'parent_kasuni',
        'role': 'parent',
        'nurseryId': 'nursery_a',
        'requestedRole': 'admin',
        'requestedNurseryId': 'nursery_b',
      });

      expect(caller.uid, 'parent_kasuni');
      expect(caller.role, 'parent');
      expect(caller.nurseryId, 'nursery_a');
    },
  );

  test('missing role or nursery claims are not defaulted to parent', () {
    expect(
      () => VerifiedCaller.fromTokenClaims({'uid': 'parent_kasuni'}),
      throwsA(
        isA<ConversationAccessDenied>().having(
          (error) => error.code,
          'code',
          'unauthenticated',
        ),
      ),
    );
  });

  test(
    'linked guardian and assigned teacher can open one scoped thread',
    () async {
      final created = await handler.create(
        caller: kasuniCaller,
        clientData: {
          'childId': 'student_amaya',
          'counterpartUid': 'teacher_nethmi',
        },
      );

      expect(created.nurseryId, 'nursery_a');
      expect(created.childId, 'student_amaya');
      expect(created.participantUids, ['parent_kasuni', 'teacher_nethmi']);
      expect(created.id, isNot(contains(':')));
      expect(
        await handler.getConversation(
          caller: nethmiCaller,
          conversationId: created.id,
        ),
        isNotNull,
      );
    },
  );

  test(
    'unrelated parent cannot create or read a thread for another student',
    () async {
      final created = await handler.create(
        caller: nuwanCaller,
        clientData: {
          'childId': 'student_liam',
          'counterpartUid': 'teacher_nethmi',
        },
      );

      final createDenied = await denied(() async {
        await handler.create(
          caller: kasuniCaller,
          clientData: {
            'childId': 'student_liam',
            'counterpartUid': 'teacher_nethmi',
          },
        );
      });
      expect(createDenied.code, 'unrelated-parent');

      final readDenied = await denied(() async {
        await handler.getConversation(
          caller: kasuniCaller,
          conversationId: created.id,
        );
      });
      expect(readDenied.code, 'unrelated-parent');

      final messagesDenied = await denied(() async {
        await handler.listMessages(
          caller: kasuniCaller,
          conversationId: created.id,
        );
      });
      expect(messagesDenied.code, 'unrelated-parent');

      final visible = await handler.listConversations(caller: kasuniCaller);
      expect(visible.where((row) => row.childId == 'student_liam'), isEmpty);
    },
  );

  test('a second guardian cannot read the other guardian thread', () async {
    final created = await handler.create(
      caller: kasuniCaller,
      clientData: {
        'childId': 'student_amaya',
        'counterpartUid': 'teacher_nethmi',
      },
    );

    final deniedRead = await denied(() async {
      await handler.getConversation(
        caller: guestCaller,
        conversationId: created.id,
      );
    });
    expect(deniedRead.code, 'not-participant');

    final ownThread = await handler.create(
      caller: guestCaller,
      clientData: {
        'childId': 'student_amaya',
        'counterpartUid': 'teacher_nethmi',
      },
    );
    expect(ownThread.guardianUid, 'parent_guest');
    expect(ownThread.id, isNot(created.id));
  });

  test('guardian list membership alone does not grant access', () async {
    final deniedCreate = await denied(() async {
      await handler.create(
        caller: partialCaller,
        clientData: {
          'childId': 'student_liam',
          'counterpartUid': 'teacher_nethmi',
        },
      );
    });
    expect(deniedCreate.code, 'unrelated-parent');
  });

  test(
    'unassigned teacher cannot create or read another classroom thread',
    () async {
      final created = await handler.create(
        caller: nethmiCaller,
        clientData: {
          'childId': 'student_amaya',
          'counterpartUid': 'parent_kasuni',
        },
      );

      final createDenied = await denied(() async {
        await handler.create(
          caller: sarahCaller,
          clientData: {
            'childId': 'student_amaya',
            'counterpartUid': 'parent_kasuni',
          },
        );
      });
      expect(createDenied.code, 'unassigned-teacher');

      final readDenied = await denied(() async {
        await handler.getConversation(
          caller: sarahCaller,
          conversationId: created.id,
        );
      });
      expect(readDenied.code, 'unassigned-teacher');

      store.leakAll = true;
      final visible = await handler.listConversations(caller: sarahCaller);
      expect(visible, isEmpty);
    },
  );

  test(
    'a teacher cannot self-assign by editing only their staff classrooms',
    () async {
      final deniedCreate = await denied(() async {
        await handler.create(
          caller: selfAssignedCaller,
          clientData: {
            'childId': 'student_amaya',
            'counterpartUid': 'parent_kasuni',
          },
        );
      });
      expect(deniedCreate.code, 'unassigned-teacher');
    },
  );

  test('wrong-nursery teacher cannot read or create a thread', () async {
    final created = await handler.create(
      caller: kasuniCaller,
      clientData: {
        'childId': 'student_amaya',
        'counterpartUid': 'teacher_nethmi',
      },
    );

    final readDenied = await denied(() async {
      await handler.getConversation(
        caller: otherTeacherCaller,
        conversationId: created.id,
      );
    });
    expect(readDenied.code, 'wrong-nursery');

    final createDenied = await denied(() async {
      await handler.create(
        caller: otherTeacherCaller,
        clientData: {
          'childId': 'student_amaya',
          'counterpartUid': 'parent_kasuni',
        },
      );
    });
    expect(createDenied.code, 'wrong-nursery');
  });

  test('admin claim and arbitrary contact uids cannot open a thread', () async {
    final adminDenied = await denied(() async {
      await handler.create(
        caller: adminCaller,
        clientData: {
          'childId': 'student_amaya',
          'counterpartUid': 'teacher_nethmi',
        },
      );
    });
    expect(adminDenied.code, 'forbidden');

    final strangerDenied = await denied(() async {
      await handler.create(
        caller: kasuniCaller,
        clientData: {
          'childId': 'student_amaya',
          'counterpartUid': 'teacher_sarah',
        },
      );
    });
    expect(strangerDenied.code, 'unassigned-teacher');
  });

  test('caller cannot supply role, nursery, participants, or sender', () async {
    final deniedCreate = await denied(() async {
      await handler.create(
        caller: kasuniCaller,
        clientData: {
          'childId': 'student_amaya',
          'counterpartUid': 'teacher_nethmi',
          'role': 'admin',
          'nurseryId': 'nursery_b',
          'participantUids': ['parent_kasuni', 'teacher_sarah'],
        },
      );
    });
    expect(deniedCreate.code, 'privileged-field');

    final created = await handler.create(
      caller: kasuniCaller,
      clientData: {
        'childId': 'student_amaya',
        'counterpartUid': 'teacher_nethmi',
      },
    );
    final deniedSend = await denied(() async {
      await handler.send(
        caller: kasuniCaller,
        clientData: {
          'conversationId': created.id,
          'content': 'Hello',
          'senderUid': 'teacher_nethmi',
          'senderRole': 'teacher',
        },
      );
    });
    expect(deniedSend.code, 'privileged-field');

    final message = await handler.send(
      caller: nethmiCaller,
      clientData: {
        'conversationId': created.id,
        'content': '  Amaya is at story time.  ',
      },
    );
    expect(message.senderUid, 'teacher_nethmi');
    expect(message.nurseryId, 'nursery_a');
    expect(message.childId, 'student_amaya');
    expect(message.content, 'Amaya is at story time.');
  });

  test('a removed guardian cannot keep reading a former thread', () async {
    final created = await handler.create(
      caller: kasuniCaller,
      clientData: {
        'childId': 'student_amaya',
        'counterpartUid': 'teacher_nethmi',
      },
    );
    directory.students['student_amaya'] = const StudentSecurityRecord(
      id: 'student_amaya',
      nurseryId: 'nursery_a',
      classroomId: 'classroom_explorers',
      guardianUids: ['parent_guest'],
    );

    final deniedRead = await denied(() async {
      await handler.listMessages(
        caller: kasuniCaller,
        conversationId: created.id,
      );
    });
    expect(deniedRead.code, 'unrelated-parent');
  });
}
