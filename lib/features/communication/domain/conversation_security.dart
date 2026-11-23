/// Server-verified identity for parent–teacher conversation access.
///
/// Only custom-claim fields are read. Profile role, a requested nursery, and
/// any other caller-supplied privilege fields are not part of this identity.
class VerifiedCaller {
  const VerifiedCaller({
    required this.uid,
    required this.role,
    required this.nurseryId,
  });

  final String uid;
  final String role;
  final String nurseryId;

  static const allowedRoles = {'parent', 'teacher', 'admin'};

  factory VerifiedCaller.fromTokenClaims(Map<String, dynamic> claims) {
    final uid = claims['uid'] ?? claims['user_id'] ?? claims['sub'];
    final role = claims['role'];
    final nurseryId = claims['nurseryId'];
    if (uid is! String || uid.isEmpty) {
      throw const ConversationAccessDenied(
        'unauthenticated',
        'A verified Auth UID claim is required.',
      );
    }
    if (role is! String || !allowedRoles.contains(role)) {
      throw const ConversationAccessDenied(
        'unauthenticated',
        'A verified role claim is required.',
      );
    }
    if (nurseryId is! String || nurseryId.isEmpty) {
      throw const ConversationAccessDenied(
        'unauthenticated',
        'A verified nurseryId claim is required.',
      );
    }
    return VerifiedCaller(uid: uid, role: role, nurseryId: nurseryId);
  }
}

class ConversationAccessDenied implements Exception {
  const ConversationAccessDenied(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'ConversationAccessDenied($code): $message';
}

const conversationClientCreateFields = {'childId', 'counterpartUid'};
const conversationClientMessageFields = {
  'conversationId',
  'content',
  'body',
  'clientMessageId',
  'attachment',
};

const conversationClientReadFields = {'conversationId', 'messageId'};

const privilegedConversationClientFields = {
  'role',
  'nurseryId',
  'participantUids',
  'senderUid',
  'senderRole',
  'authorUid',
  'guardianUids',
  'linkedStudentIds',
  'assignedClassroomIds',
  'staffUids',
  'requestedNurseryId',
  'requestedRole',
};

final RegExp stableSecurityId = RegExp(r'^[A-Za-z0-9_\-]{1,128}$');

void rejectUntrustedConversationFields(
  Map<String, dynamic> data, {
  required Set<String> allowed,
}) {
  final privileged = data.keys
      .where(privilegedConversationClientFields.contains)
      .toList();
  if (privileged.isNotEmpty) {
    throw ConversationAccessDenied(
      'privileged-field',
      'Caller supplied privileged fields: ${privileged.join(', ')}.',
    );
  }
  final unexpected = data.keys.where((key) => !allowed.contains(key)).toList();
  if (unexpected.isNotEmpty) {
    throw ConversationAccessDenied(
      'privileged-field',
      'Caller supplied fields outside the conversation contract: ${unexpected.join(', ')}.',
    );
  }
}

String requiredClientId(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is! String || !stableSecurityId.hasMatch(value)) {
    throw ConversationAccessDenied(
      'invalid-argument',
      '$field must be a stable identifier.',
    );
  }
  return value;
}

class StudentSecurityRecord {
  const StudentSecurityRecord({
    required this.id,
    required this.nurseryId,
    required this.classroomId,
    required this.guardianUids,
    this.status = 'active',
  });

  final String id;
  final String nurseryId;
  final String classroomId;
  final List<String> guardianUids;
  final String status;
}

class UserSecurityRecord {
  const UserSecurityRecord({
    required this.uid,
    required this.nurseryId,
    required this.linkedStudentIds,
    this.assignedClassroomIds = const [],
    this.status = 'active',
  });

  final String uid;
  final String nurseryId;
  final List<String> linkedStudentIds;
  final List<String> assignedClassroomIds;
  final String status;
}

class StaffSecurityRecord {
  const StaffSecurityRecord({
    required this.staffId,
    required this.authUid,
    required this.nurseryId,
    required this.assignedClassroomIds,
    this.status = 'active',
  });

  final String staffId;
  final String authUid;
  final String nurseryId;
  final List<String> assignedClassroomIds;
  final String status;
}

class ClassroomSecurityRecord {
  const ClassroomSecurityRecord({
    required this.id,
    required this.nurseryId,
    required this.staffUids,
    this.status = 'active',
  });

  final String id;
  final String nurseryId;
  final List<String> staffUids;
  final String status;
}

class ScopedConversation {
  ScopedConversation({
    required this.id,
    required this.nurseryId,
    required this.childId,
    required this.classroomId,
    required List<String> participantUids,
    required this.guardianUid,
    required this.teacherUid,
    required this.createdAt,
    required this.updatedAt,
    this.status = 'active',
    this.lastMessagePreview = '',
  }) : participantUids = List<String>.unmodifiable(participantUids);

  final String id;
  final String nurseryId;
  final String childId;
  final String classroomId;
  final List<String> participantUids;
  final String guardianUid;
  final String teacherUid;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String lastMessagePreview;

  static String idFor({
    required String nurseryId,
    required String childId,
    required String guardianUid,
    required String teacherUid,
  }) {
    return 'conv_${nurseryId}_${childId}_${guardianUid}_$teacherUid';
  }

  ScopedConversation copyWith({
    DateTime? updatedAt,
    String? lastMessagePreview,
  }) {
    return ScopedConversation(
      id: id,
      nurseryId: nurseryId,
      childId: childId,
      classroomId: classroomId,
      participantUids: participantUids,
      guardianUid: guardianUid,
      teacherUid: teacherUid,
      status: status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nurseryId': nurseryId,
      'childId': childId,
      'classroomId': classroomId,
      'participantUids': participantUids,
      'guardianUid': guardianUid,
      'teacherUid': teacherUid,
      'status': status,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'lastMessagePreview': lastMessagePreview,
    };
  }

  factory ScopedConversation.fromMap(Map<String, dynamic> data) {
    final participants = _stringList(
      data['participantUids'],
      'participantUids',
    );
    return ScopedConversation(
      id: _stringField(data, 'id'),
      nurseryId: _stringField(data, 'nurseryId'),
      childId: _stringField(data, 'childId'),
      classroomId: _stringField(data, 'classroomId'),
      participantUids: participants,
      guardianUid: _stringField(data, 'guardianUid'),
      teacherUid: _stringField(data, 'teacherUid'),
      status: data['status'] as String? ?? 'active',
      createdAt: readSecurityTimestamp(data['createdAt']),
      updatedAt: readSecurityTimestamp(data['updatedAt']),
      lastMessagePreview: data['lastMessagePreview'] as String? ?? '',
    );
  }
}

class SafeAttachmentRef {
  const SafeAttachmentRef({
    required this.storagePath,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });

  static const maxBytes = 8 * 1024 * 1024;
  static const allowedMimeTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
    'application/pdf',
  };

  final String storagePath;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  Map<String, dynamic> toMap() {
    return {
      'storagePath': storagePath,
      'fileName': fileName,
      'mimeType': mimeType,
      'sizeBytes': sizeBytes,
    };
  }
}

class MessageReadCursor {
  const MessageReadCursor({
    required this.conversationId,
    required this.uid,
    required this.lastReadMessageId,
    required this.lastReadAt,
    required this.nurseryId,
  });

  final String conversationId;
  final String uid;
  final String lastReadMessageId;
  final DateTime lastReadAt;
  final String nurseryId;

  Map<String, dynamic> toMap() {
    return {
      'conversationId': conversationId,
      'uid': uid,
      'lastReadMessageId': lastReadMessageId,
      'lastReadAt': lastReadAt.toUtc().toIso8601String(),
      'nurseryId': nurseryId,
    };
  }
}

class ScopedMessage {
  const ScopedMessage({
    required this.id,
    required this.conversationId,
    required this.nurseryId,
    required this.childId,
    required this.senderUid,
    required this.content,
    required this.createdAt,
    this.clientMessageId,
    this.attachment,
  });

  final String id;
  final String conversationId;
  final String nurseryId;
  final String childId;
  final String senderUid;

  /// Message text. Persisted as `body` so Firestore does not keep a second copy.
  final String content;
  final DateTime createdAt;
  final String? clientMessageId;
  final SafeAttachmentRef? attachment;

  String get body => content;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'conversationId': conversationId,
      'nurseryId': nurseryId,
      'childId': childId,
      'senderUid': senderUid,
      'body': content,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'clientMessageId': clientMessageId,
      'attachment': attachment?.toMap(),
    };
  }

  factory ScopedMessage.fromMap(Map<String, dynamic> data) {
    final body = data['body'] ?? data['content'];
    if (body is! String) {
      throw const ConversationAccessDenied(
        'invalid-argument',
        'body is required.',
      );
    }
    return ScopedMessage(
      id: _stringField(data, 'id'),
      conversationId: _stringField(data, 'conversationId'),
      nurseryId: _stringField(data, 'nurseryId'),
      childId: _stringField(data, 'childId'),
      senderUid: _stringField(data, 'senderUid'),
      content: body,
      createdAt: readSecurityTimestamp(data['createdAt']),
      clientMessageId: data['clientMessageId'] as String?,
      attachment: _readAttachment(data['attachment']),
    );
  }
}

SafeAttachmentRef? parseSafeAttachment(
  Object? raw, {
  required String conversationId,
}) {
  if (raw == null) return null;
  if (raw is! Map) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'An attachment must be a storage reference.',
    );
  }
  final data = Map<String, dynamic>.from(raw);
  const rejected = {
    'bytes',
    'data',
    'base64',
    'content',
    'url',
    'downloadUrl',
    'file',
  };
  final unsafe = data.keys.where(rejected.contains).toList();
  if (unsafe.isNotEmpty) {
    throw ConversationAccessDenied(
      'invalid-argument',
      'Attachments cannot embed file bytes or remote URLs: ${unsafe.join(', ')}.',
    );
  }
  final storagePath = data['storagePath'];
  final fileName = data['fileName'];
  final mimeType = data['mimeType'];
  final sizeBytes = data['sizeBytes'];
  final prefix = 'conversations/$conversationId/attachments/';
  if (storagePath is! String || !storagePath.startsWith(prefix)) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'Attachment storagePath must stay inside this conversation.',
    );
  }
  final fileId = storagePath.substring(prefix.length);
  if (!stableSecurityId.hasMatch(fileId) ||
      fileName is! String ||
      fileName.trim().isEmpty ||
      fileName.contains('/') ||
      fileName.contains(r'\')) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'Attachment file metadata is not valid.',
    );
  }
  if (mimeType is! String ||
      !SafeAttachmentRef.allowedMimeTypes.contains(mimeType)) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'This attachment type is not allowed.',
    );
  }
  if (sizeBytes is! int ||
      sizeBytes <= 0 ||
      sizeBytes > SafeAttachmentRef.maxBytes) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'Attachment size must be between 1 byte and 8 MB.',
    );
  }
  return SafeAttachmentRef(
    storagePath: storagePath,
    fileName: fileName.trim(),
    mimeType: mimeType,
    sizeBytes: sizeBytes,
  );
}

class ConversationAccessPolicy {
  const ConversationAccessPolicy();

  static const maxMessageLength = 4000;

  ScopedConversation authorizeCreate({
    required VerifiedCaller caller,
    required String childId,
    required String counterpartUid,
    required StudentSecurityRecord student,
    required UserSecurityRecord callerUser,
    required UserSecurityRecord counterpartUser,
    required ClassroomSecurityRecord classroom,
    required StaffSecurityRecord? callerStaff,
    required StaffSecurityRecord? counterpartStaff,
    required DateTime now,
  }) {
    _requireActiveStudent(student, childId);
    _requireSameNursery(
      caller.nurseryId,
      student.nurseryId,
      callerUser.nurseryId,
    );
    _requireClassroom(student, classroom);
    if (counterpartUid == caller.uid) {
      throw const ConversationAccessDenied(
        'invalid-argument',
        'A conversation requires two distinct participants.',
      );
    }
    if (callerUser.uid != caller.uid || callerUser.status != 'active') {
      throw const ConversationAccessDenied(
        'forbidden',
        'The signed-in user record is not an active member of this nursery.',
      );
    }
    if (counterpartUser.uid != counterpartUid ||
        counterpartUser.status != 'active' ||
        counterpartUser.nurseryId != student.nurseryId) {
      throw const ConversationAccessDenied(
        'forbidden',
        'The other participant is not an active member of this nursery.',
      );
    }

    late final String guardianUid;
    late final String teacherUid;
    if (caller.role == 'parent') {
      _requireGuardian(caller, callerUser, student);
      _requireAssignedTeacher(
        teacherUid: counterpartUid,
        student: student,
        classroom: classroom,
        staff: counterpartStaff,
      );
      guardianUid = caller.uid;
      teacherUid = counterpartUid;
    } else if (caller.role == 'teacher') {
      _requireAssignedTeacher(
        teacherUid: caller.uid,
        student: student,
        classroom: classroom,
        staff: callerStaff,
      );
      _requireGuardianIdentity(counterpartUid, counterpartUser, student);
      guardianUid = counterpartUid;
      teacherUid = caller.uid;
    } else {
      throw const ConversationAccessDenied(
        'forbidden',
        'Only a linked guardian or an assigned teacher can open a thread.',
      );
    }

    final participants = [guardianUid, teacherUid]..sort();
    return ScopedConversation(
      id: ScopedConversation.idFor(
        nurseryId: student.nurseryId,
        childId: student.id,
        guardianUid: guardianUid,
        teacherUid: teacherUid,
      ),
      nurseryId: student.nurseryId,
      childId: student.id,
      classroomId: student.classroomId,
      participantUids: participants,
      guardianUid: guardianUid,
      teacherUid: teacherUid,
      createdAt: now,
      updatedAt: now,
    );
  }

  void authorizeRead({
    required VerifiedCaller caller,
    required ScopedConversation conversation,
    required StudentSecurityRecord student,
    required UserSecurityRecord callerUser,
    required ClassroomSecurityRecord classroom,
    required StaffSecurityRecord? callerStaff,
  }) {
    if (conversation.nurseryId != caller.nurseryId ||
        student.nurseryId != conversation.nurseryId ||
        callerUser.nurseryId != caller.nurseryId) {
      throw const ConversationAccessDenied(
        'wrong-nursery',
        'This thread belongs to a different nursery.',
      );
    }
    if (student.id != conversation.childId ||
        student.classroomId != conversation.classroomId ||
        classroom.id != student.classroomId ||
        classroom.nurseryId != student.nurseryId) {
      throw const ConversationAccessDenied(
        'forbidden',
        'The thread is not tied to the current student and classroom.',
      );
    }
    if (callerUser.uid != caller.uid || callerUser.status != 'active') {
      throw const ConversationAccessDenied(
        'forbidden',
        'The signed-in user record is not an active member of this nursery.',
      );
    }
    if (student.status != 'active') {
      throw const ConversationAccessDenied(
        'not-found',
        'The student is not an active record in this nursery.',
      );
    }
    if (caller.role == 'parent') {
      _requireGuardian(caller, callerUser, student);
      if (conversation.guardianUid != caller.uid ||
          !conversation.participantUids.contains(caller.uid)) {
        throw const ConversationAccessDenied(
          'not-participant',
          'This guardian is not a participant on the thread.',
        );
      }
      return;
    }
    if (caller.role == 'teacher') {
      _requireAssignedTeacher(
        teacherUid: caller.uid,
        student: student,
        classroom: classroom,
        staff: callerStaff,
      );
      if (conversation.teacherUid != caller.uid ||
          !conversation.participantUids.contains(caller.uid)) {
        throw const ConversationAccessDenied(
          'not-participant',
          'This teacher is not a participant on the thread.',
        );
      }
      return;
    }
    throw const ConversationAccessDenied(
      'forbidden',
      'Only a linked guardian or an assigned teacher can read this thread.',
    );
  }

  ScopedMessage authorizeSend({
    required VerifiedCaller caller,
    required ScopedConversation conversation,
    required StudentSecurityRecord student,
    required UserSecurityRecord callerUser,
    required ClassroomSecurityRecord classroom,
    required StaffSecurityRecord? callerStaff,
    required String content,
    required String messageId,
    required DateTime now,
    String? clientMessageId,
    SafeAttachmentRef? attachment,
  }) {
    authorizeRead(
      caller: caller,
      conversation: conversation,
      student: student,
      callerUser: callerUser,
      classroom: classroom,
      callerStaff: callerStaff,
    );
    final trimmed = content.trim();
    if (trimmed.isEmpty || trimmed.length > maxMessageLength) {
      throw const ConversationAccessDenied(
        'invalid-argument',
        'Message content must be between 1 and 4000 characters.',
      );
    }
    return ScopedMessage(
      id: messageId,
      conversationId: conversation.id,
      nurseryId: conversation.nurseryId,
      childId: conversation.childId,
      senderUid: caller.uid,
      content: trimmed,
      createdAt: now,
      clientMessageId: clientMessageId,
      attachment: attachment,
    );
  }

  void _requireActiveStudent(StudentSecurityRecord student, String childId) {
    if (student.id != childId || student.status != 'active') {
      throw const ConversationAccessDenied(
        'not-found',
        'The student is not an active record in this nursery.',
      );
    }
  }

  void _requireSameNursery(
    String claimNursery,
    String studentNursery,
    String userNursery,
  ) {
    if (claimNursery != studentNursery || userNursery != claimNursery) {
      throw const ConversationAccessDenied(
        'wrong-nursery',
        'The caller, user record, and student must share one nursery.',
      );
    }
  }

  void _requireClassroom(
    StudentSecurityRecord student,
    ClassroomSecurityRecord classroom,
  ) {
    if (classroom.id != student.classroomId ||
        classroom.nurseryId != student.nurseryId ||
        classroom.status != 'active') {
      throw const ConversationAccessDenied(
        'forbidden',
        'The student classroom is not active in this nursery.',
      );
    }
  }

  void _requireGuardian(
    VerifiedCaller caller,
    UserSecurityRecord user,
    StudentSecurityRecord student,
  ) {
    _requireGuardianIdentity(caller.uid, user, student);
  }

  void _requireGuardianIdentity(
    String uid,
    UserSecurityRecord user,
    StudentSecurityRecord student,
  ) {
    if (user.uid != uid ||
        !student.guardianUids.contains(uid) ||
        !user.linkedStudentIds.contains(student.id)) {
      throw const ConversationAccessDenied(
        'unrelated-parent',
        'Only a guardian linked to this student can use the thread.',
      );
    }
  }

  void _requireAssignedTeacher({
    required String teacherUid,
    required StudentSecurityRecord student,
    required ClassroomSecurityRecord classroom,
    required StaffSecurityRecord? staff,
  }) {
    if (staff == null ||
        staff.authUid != teacherUid ||
        staff.status != 'active' ||
        staff.nurseryId != student.nurseryId ||
        !staff.assignedClassroomIds.contains(student.classroomId) ||
        !classroom.staffUids.contains(teacherUid)) {
      throw const ConversationAccessDenied(
        'unassigned-teacher',
        'Only a teacher assigned to this classroom can use the thread.',
      );
    }
  }
}

DateTime readSecurityTimestamp(Object? value) {
  if (value is DateTime) return value.toUtc();
  if (value is String) return DateTime.parse(value).toUtc();
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
  }
  if (value != null) {
    try {
      final dynamic convertible = value;
      final converted = convertible.toDate();
      if (converted is DateTime) return converted.toUtc();
    } catch (_) {
      // Fall through to the contract error below.
    }
  }
  throw const ConversationAccessDenied(
    'invalid-argument',
    'A conversation timestamp is required.',
  );
}

String _stringField(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is! String || value.isEmpty) {
    throw ConversationAccessDenied('invalid-argument', '$field is required.');
  }
  return value;
}

SafeAttachmentRef? _readAttachment(Object? raw) {
  if (raw == null) return null;
  if (raw is! Map) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'attachment is not a storage reference.',
    );
  }
  final data = Map<String, dynamic>.from(raw);
  return SafeAttachmentRef(
    storagePath: _stringField(data, 'storagePath'),
    fileName: _stringField(data, 'fileName'),
    mimeType: _stringField(data, 'mimeType'),
    sizeBytes: data['sizeBytes'] is int ? data['sizeBytes'] as int : 0,
  );
}

List<String> _stringList(Object? value, String field) {
  if (value is! List || value.isEmpty || value.any((item) => item is! String)) {
    throw ConversationAccessDenied(
      'invalid-argument',
      '$field must be a list of identifiers.',
    );
  }
  return value.cast<String>();
}
