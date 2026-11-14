import 'dart:async';

import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart';
import 'package:smartnest/features/communication/domain/conversation_security.dart';

/// In-memory server records for conversation security tests.
/// This is not the production Firestore path.
class MemoryConversationDirectory implements ConversationSecurityDirectory {
  final Map<String, StudentSecurityRecord> students = {};
  final Map<String, UserSecurityRecord> users = {};
  final Map<String, StaffSecurityRecord> staffByUid = {};
  final Map<String, ClassroomSecurityRecord> classrooms = {};

  void seedTwoNurseries() {
    classrooms['classroom_explorers'] = const ClassroomSecurityRecord(
      id: 'classroom_explorers',
      nurseryId: 'nursery_a',
      staffUids: ['teacher_nethmi'],
    );
    classrooms['classroom_sprouts'] = const ClassroomSecurityRecord(
      id: 'classroom_sprouts',
      nurseryId: 'nursery_a',
      staffUids: ['teacher_sarah'],
    );
    classrooms['classroom_other'] = const ClassroomSecurityRecord(
      id: 'classroom_other',
      nurseryId: 'nursery_b',
      staffUids: ['teacher_other'],
    );

    students['student_amaya'] = const StudentSecurityRecord(
      id: 'student_amaya',
      nurseryId: 'nursery_a',
      classroomId: 'classroom_explorers',
      guardianUids: ['parent_kasuni', 'parent_guest'],
    );
    students['student_liam'] = const StudentSecurityRecord(
      id: 'student_liam',
      nurseryId: 'nursery_a',
      classroomId: 'classroom_explorers',
      guardianUids: ['parent_nuwan', 'parent_partial'],
    );
    students['student_kael'] = const StudentSecurityRecord(
      id: 'student_kael',
      nurseryId: 'nursery_a',
      classroomId: 'classroom_sprouts',
      guardianUids: ['parent_kasuni'],
    );
    students['student_other'] = const StudentSecurityRecord(
      id: 'student_other',
      nurseryId: 'nursery_b',
      classroomId: 'classroom_other',
      guardianUids: ['parent_b'],
    );

    users['parent_kasuni'] = const UserSecurityRecord(
      uid: 'parent_kasuni',
      nurseryId: 'nursery_a',
      linkedStudentIds: ['student_amaya', 'student_kael'],
    );
    users['parent_guest'] = const UserSecurityRecord(
      uid: 'parent_guest',
      nurseryId: 'nursery_a',
      linkedStudentIds: ['student_amaya'],
    );
    users['parent_nuwan'] = const UserSecurityRecord(
      uid: 'parent_nuwan',
      nurseryId: 'nursery_a',
      linkedStudentIds: ['student_liam'],
    );
    users['parent_partial'] = const UserSecurityRecord(
      uid: 'parent_partial',
      nurseryId: 'nursery_a',
      linkedStudentIds: [],
    );
    users['parent_b'] = const UserSecurityRecord(
      uid: 'parent_b',
      nurseryId: 'nursery_b',
      linkedStudentIds: ['student_other'],
    );
    users['teacher_nethmi'] = const UserSecurityRecord(
      uid: 'teacher_nethmi',
      nurseryId: 'nursery_a',
      linkedStudentIds: [],
    );
    users['teacher_sarah'] = const UserSecurityRecord(
      uid: 'teacher_sarah',
      nurseryId: 'nursery_a',
      linkedStudentIds: [],
    );
    users['teacher_self'] = const UserSecurityRecord(
      uid: 'teacher_self',
      nurseryId: 'nursery_a',
      linkedStudentIds: [],
    );
    users['teacher_other'] = const UserSecurityRecord(
      uid: 'teacher_other',
      nurseryId: 'nursery_b',
      linkedStudentIds: [],
    );
    users['admin_a'] = const UserSecurityRecord(
      uid: 'admin_a',
      nurseryId: 'nursery_a',
      linkedStudentIds: [],
    );

    staffByUid['teacher_nethmi'] = const StaffSecurityRecord(
      staffId: 'staff_nethmi',
      authUid: 'teacher_nethmi',
      nurseryId: 'nursery_a',
      assignedClassroomIds: ['classroom_explorers'],
    );
    staffByUid['teacher_sarah'] = const StaffSecurityRecord(
      staffId: 'staff_sarah',
      authUid: 'teacher_sarah',
      nurseryId: 'nursery_a',
      assignedClassroomIds: ['classroom_sprouts'],
    );
    staffByUid['teacher_self'] = const StaffSecurityRecord(
      staffId: 'staff_self',
      authUid: 'teacher_self',
      nurseryId: 'nursery_a',
      assignedClassroomIds: ['classroom_explorers'],
    );
    staffByUid['teacher_other'] = const StaffSecurityRecord(
      staffId: 'staff_other',
      authUid: 'teacher_other',
      nurseryId: 'nursery_b',
      assignedClassroomIds: ['classroom_other'],
    );
  }

  @override
  Future<ClassroomSecurityRecord?> getClassroom(String classroomId) async {
    return classrooms[classroomId];
  }

  @override
  Future<StaffSecurityRecord?> getStaffByAuthUid(String authUid) async {
    return staffByUid[authUid];
  }

  @override
  Future<StudentSecurityRecord?> getStudent(String studentId) async {
    return students[studentId];
  }

  @override
  Future<UserSecurityRecord?> getUser(String uid) async {
    return users[uid];
  }
}

class MemoryConversationStore implements ConversationSecurityStore {
  final Map<String, ScopedConversation> conversations = {};
  final Map<String, List<ScopedMessage>> messages = {};
  final Map<String, MessageReadCursor> cursors = {};
  final Map<String, Set<_MessageWatch>> _watchers = {};

  /// When set, list queries ignore tenant and participant constraints.
  bool leakAll = false;

  @override
  Future<ScopedConversation?> getConversation(String id) async {
    return conversations[id];
  }

  @override
  Future<List<ScopedConversation>> listByParticipant({
    required String nurseryId,
    required String participantUid,
    String? childId,
  }) async {
    if (leakAll) return conversations.values.toList();
    return conversations.values.where((conversation) {
      final childMatches = childId == null || conversation.childId == childId;
      return conversation.nurseryId == nurseryId &&
          conversation.participantUids.contains(participantUid) &&
          childMatches;
    }).toList();
  }

  @override
  Future<void> appendMessage(ScopedMessage message) async {
    final list = messages.putIfAbsent(message.conversationId, () => []);
    final index = list.indexWhere((existing) => existing.id == message.id);
    if (index >= 0) {
      list[index] = message;
    } else {
      list.add(message);
    }
    _emit(message.conversationId);
  }

  @override
  Future<ScopedMessage?> getMessage(
    String conversationId,
    String messageId,
  ) async {
    final list = messages[conversationId];
    if (list == null) return null;
    for (final message in list) {
      if (message.id == messageId) return message;
    }
    return null;
  }

  @override
  Future<List<ScopedMessage>> listMessages(String conversationId) async {
    return List<ScopedMessage>.unmodifiable(
      _sorted(messages[conversationId] ?? const []),
    );
  }

  @override
  Future<List<ScopedMessage>> olderMessages({
    required String conversationId,
    required int limit,
    required DateTime createdAt,
    required String messageId,
  }) async {
    final older = _sorted(messages[conversationId] ?? const [])
        .where((message) {
          return _isBefore(message.createdAt, message.id, createdAt, messageId);
        })
        .toList();
    if (older.length <= limit) return older;
    return older.sublist(older.length - limit);
  }

  @override
  Stream<List<ScopedMessage>> watchLatest({
    required String conversationId,
    required int limit,
  }) {
    final controller = StreamController<List<ScopedMessage>>();
    _watchers
        .putIfAbsent(conversationId, () => {})
        .add(_MessageWatch(controller, limit));
    controller.onCancel = () {
      _watchers[conversationId]?.removeWhere(
        (watch) => watch.controller == controller,
      );
    };
    scheduleMicrotask(() {
      if (!controller.isClosed) {
        controller.add(_latest(conversationId, limit));
      }
    });
    return controller.stream;
  }

  @override
  Future<MessageReadCursor?> getReadCursor(
    String conversationId,
    String uid,
  ) async {
    return cursors['$conversationId::$uid'];
  }

  @override
  Future<void> saveReadCursor(MessageReadCursor cursor) async {
    cursors['${cursor.conversationId}::${cursor.uid}'] = cursor;
    _emit(cursor.conversationId);
  }

  @override
  Future<void> saveConversation(ScopedConversation conversation) async {
    conversations[conversation.id] = conversation;
  }

  List<ScopedMessage> _latest(String conversationId, int limit) {
    final sorted = _sorted(messages[conversationId] ?? const []);
    if (sorted.length <= limit) return sorted;
    return sorted.sublist(sorted.length - limit);
  }

  void _emit(String conversationId) {
    final watches = _watchers[conversationId];
    if (watches == null) return;
    for (final watch in watches) {
      if (!watch.controller.isClosed) {
        watch.controller.add(_latest(conversationId, watch.limit));
      }
    }
  }
}

class _MessageWatch {
  _MessageWatch(this.controller, this.limit);

  final StreamController<List<ScopedMessage>> controller;
  final int limit;
}

List<ScopedMessage> _sorted(List<ScopedMessage> source) {
  final copy = [...source];
  copy.sort((a, b) {
    final time = a.createdAt.compareTo(b.createdAt);
    if (time != 0) return time;
    return a.id.compareTo(b.id);
  });
  return copy;
}

bool _isBefore(
  DateTime leftTime,
  String leftId,
  DateTime rightTime,
  String rightId,
) {
  final time = leftTime.compareTo(rightTime);
  if (time != 0) return time < 0;
  return leftId.compareTo(rightId) < 0;
}

class FixedCallerSession implements CallerSessionSource {
  FixedCallerSession(this.caller);

  VerifiedCaller? caller;

  @override
  Future<VerifiedCaller?> currentCaller() async => caller;
}

const kasuniCaller = VerifiedCaller(
  uid: 'parent_kasuni',
  role: 'parent',
  nurseryId: 'nursery_a',
);
const nuwanCaller = VerifiedCaller(
  uid: 'parent_nuwan',
  role: 'parent',
  nurseryId: 'nursery_a',
);
const guestCaller = VerifiedCaller(
  uid: 'parent_guest',
  role: 'parent',
  nurseryId: 'nursery_a',
);
const partialCaller = VerifiedCaller(
  uid: 'parent_partial',
  role: 'parent',
  nurseryId: 'nursery_a',
);
const nethmiCaller = VerifiedCaller(
  uid: 'teacher_nethmi',
  role: 'teacher',
  nurseryId: 'nursery_a',
);
const sarahCaller = VerifiedCaller(
  uid: 'teacher_sarah',
  role: 'teacher',
  nurseryId: 'nursery_a',
);
const selfAssignedCaller = VerifiedCaller(
  uid: 'teacher_self',
  role: 'teacher',
  nurseryId: 'nursery_a',
);
const otherTeacherCaller = VerifiedCaller(
  uid: 'teacher_other',
  role: 'teacher',
  nurseryId: 'nursery_b',
);
const adminCaller = VerifiedCaller(
  uid: 'admin_a',
  role: 'admin',
  nurseryId: 'nursery_a',
);
