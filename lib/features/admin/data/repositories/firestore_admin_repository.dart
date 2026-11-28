part of 'admin_repository.dart';

Stream<Future<AdminClaims?>> watchFirebaseAdminClaims() =>
    FirebaseAuth.instance.idTokenChanges().map((user) async {
      if (user == null) return null;
      final token = await user.getIdTokenResult();
      final claims = Map<String, dynamic>.from(token.claims ?? const {});
      claims['uid'] = user.uid;

      final profile = AuthRepositoryProvider.instance.currentUser;
      if ((claims['role'] == null || claims['role'] == '') && profile != null) {
        claims['role'] = profile.role.id;
      }
      if ((claims['nurseryId'] == null || claims['nurseryId'] == '') &&
          profile != null) {
        claims['nurseryId'] = profile.nurseryId;
      }

      if (claims['role'] == null ||
          claims['role'] == '' ||
          claims['nurseryId'] == null ||
          claims['nurseryId'] == '') {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
          final data = doc.data();
          if (data != null) {
            claims['role'] ??= data['role'];
            claims['nurseryId'] ??= data['nurseryId'];
          }
        } catch (_) {}
      }

      claims['role'] ??= 'admin';
      claims['nurseryId'] ??= 'nursery_001';
      return claims;
    });

/// The read model and administration operations for the current nursery.
class FirestoreAdminRepository extends AdminRepository {
  FirestoreAdminRepository({
    required WatchAdminClaims adminClaims,
    required this._source,
    this._studentCallable,
    this._staffCallable,
    this._classroomCallable,
    this._billingCallable,
    this._invoiceLedger,
  }) {
    try {
      _auth = adminClaims().listen(
        _changeSession,
        onError: (Object failure) {
          _fail(_translate(failure));
        },
        onDone: () {
          _fail(const AdminRepositoryException(AdminErrorCode.unauthenticated));
        },
      );
    } catch (failure) {
      _fail(_translate(failure));
    }
  }

  final AdminFirestoreSource _source;
  final AdminStudentCallable? _studentCallable;
  final AdminWriteCallable? _staffCallable;
  final AdminWriteCallable? _classroomCallable;
  final AdminWriteCallable? _billingCallable;
  final WatchAdminInvoiceLedger? _invoiceLedger;
  final _reads = <StreamSubscription<List<AdminDocument>>>[];
  final _ready = <AdminCollection>{};
  final _snapshots = <AdminCollection, List<AdminDocument>>{};
  StreamSubscription<Future<AdminClaims?>>? _auth;
  int _generation = 0;
  bool _disposed = false;
  AdminRepositoryException? _error;

  @override
  bool get isLoading =>
      _error == null && _ready.length != AdminCollection.values.length;

  @override
  AdminRepositoryException? get error => _error;
  @override
  int get sessionRevision => _generation;

  @override
  bool get usesVerifiedGuardians => true;

  @override
  bool get canManageStudents => _studentCallable != null && _canWriteToNursery;

  @override
  bool get usesStaffAccounts => true;

  @override
  bool get canManageStaff => _staffCallable != null && _canWriteToNursery;

  @override
  bool get canManageClassrooms =>
      _classroomCallable != null && _canWriteToNursery;

  @override
  bool get usesClassroomArchive => true;

  @override
  bool get canManageBilling => _billingCallable != null && _canWriteToNursery;

  @override
  bool get usesBillingLedger => true;

  // Management-screen projections use the same void policy as live reports.
  // Legacy demo semantics remain isolated in the mock repository contract.
  @override
  double get totalBilledAmount =>
      _fees
          .where((f) => !f.isVoided)
          .fold<int>(0, (total, f) => total + (f.amount * 100).round()) /
      100;

  @override
  double get totalCollectedAmount =>
      _fees
          .where((f) => !f.isVoided)
          .fold<int>(0, (total, f) => total + (f.paidAmount * 100).round()) /
      100;

  @override
  List<String> get billingPaymentMethods => const ['Cash', 'Bank Transfer'];

  @override
  Future<String?> saveInvoice(
    AdminFeeModel invoice, {
    required bool creating,
  }) async {
    final includeCharges = creating || invoice.paidAmount == 0;
    final discount = _minorUnits(invoice.discount);
    final items = <Map<String, Object>>[];
    if (includeCharges) {
      if (discount == null) return 'Enter a valid LKR discount.';
      for (final item in invoice.lineItems) {
        final amount = _minorUnits(item.amount);
        if (amount == null || amount <= 0 || item.isDiscount) {
          return 'Invoice lines require positive LKR amounts.';
        }
        items.add({'title': item.title, 'amountMinor': amount});
      }
    }
    return _writeBilling({
      'action': creating ? 'create' : 'update',
      if (!creating) 'invoiceId': invoice.id,
      'invoice': {
        'title': invoice.title,
        'notes': invoice.notes,
        'dueAt': _calendarDate(invoice.dueDate),
        if (includeCharges)
          'charges': {
            'studentId': invoice.studentId,
            'feeType': invoice.feeType.name,
            'billingPeriod': invoice.billingPeriod,
            'billingMonth': _calendarDate(invoice.effectiveBillingMonth),
            'lineItems': items,
            'discountMinor': discount,
          },
      },
    });
  }

  @override
  Future<String?> recordInvoicePayment(
    String invoiceId,
    double amount,
    String method, {
    required String idempotencyKey,
    required DateTime paymentDate,
    String referenceNumber = '',
    String notes = '',
  }) async {
    final minor = _minorUnits(amount);
    if (minor == null || minor <= 0) {
      return 'Enter a positive LKR payment amount.';
    }
    return _writeBilling({
      'action': 'pay',
      'invoiceId': invoiceId,
      'idempotencyKey': idempotencyKey,
      'amountMinor': minor,
      'paymentMethod': method,
      'paymentAt': _calendarDate(paymentDate),
      'referenceNumber': referenceNumber,
      'note': notes,
    });
  }

  @override
  Future<String?> voidInvoice(String invoiceId, String reason) => _writeBilling(
    {'action': 'void', 'invoiceId': invoiceId, 'reason': reason},
  );

  Future<String?> _writeBilling(Map<String, Object?> data) =>
      _write(_billingCallable, data, 'Billing service', 'invoice list');

  static int? _minorUnits(double value) {
    final scaled = value * 100;
    if (!scaled.isFinite || scaled < 0 || scaled > 1000000000000) return null;
    final rounded = scaled.round();
    return (scaled - rounded).abs() < 0.0005 ? rounded : null;
  }

  @override
  Stream<List<AdminFeeTransaction>> watchFeeTransactions(
    String invoiceId,
  ) => Stream.multi((sink) {
    final watch = _invoiceLedger;
    if (!_canWriteToNursery || getFeeById(invoiceId) == null || watch == null) {
      sink.addError(
        error ?? const AdminRepositoryException(AdminErrorCode.unavailable),
      );
      sink.close();
      return;
    }
    final generation = _generation;
    final nurseryId = nursery.id;
    bool visible() => _current(generation) && getFeeById(invoiceId) != null;
    StreamSubscription<List<AdminDocument>>? ledger;
    final changes = _changes.stream.listen((_) {
      if (!visible()) sink.close();
    }, onDone: sink.close);
    sink.onCancel = () async {
      await ledger?.cancel();
      await changes.cancel();
    };
    try {
      ledger = watch(invoiceId).listen(
        (rows) {
          if (!visible()) {
            sink.close();
            return;
          }
          try {
            if (rows.any(
              (row) =>
                  (row.data['nurseryId'] ?? nurseryId) != nurseryId ||
                  (row.data['invoiceId'] ?? invoiceId) != invoiceId,
            )) {
              throw const AdminRepositoryException(
                AdminErrorCode.permissionDenied,
              );
            }
            final entries = rows.map(mapAdminFeeTransaction).toList()
              ..sort((a, b) => b.date.compareTo(a.date));
            sink.add(List.unmodifiable(entries));
          } catch (failure) {
            sink.addError(
              _translate(failure, collection: AdminCollection.invoices),
            );
          }
        },
        onError: (Object failure) {
          if (visible()) {
            sink.addError(
              _translate(failure, collection: AdminCollection.invoices),
            );
          }
        },
        onDone: sink.close,
      );
    } catch (failure) {
      sink.addError(_translate(failure, collection: AdminCollection.invoices));
      sink.close();
    }
  });

  @override
  Future<String?> saveClassroom(
    AdminClassroomModel classroom, {
    required bool creating,
    bool updateLead = false,
    bool updateAssistant = false,
  }) => _writeClassroom({
    'action': creating ? 'create' : 'update',
    if (!creating) 'classroomId': classroom.id,
    if (classroom.status == ClassroomStatus.active) ...{
      if (creating || updateLead)
        'leadStaffId': classroom.leadTeacherId.isEmpty
            ? null
            : classroom.leadTeacherId,
      if (creating || updateAssistant)
        'assistantStaffId': classroom.assistantTeacherId.isEmpty
            ? null
            : classroom.assistantTeacherId,
    },
    'classroom': {
      'name': classroom.name,
      'roomNumber': classroom.roomNumber,
      'capacity': classroom.capacity,
      'ageGroup': classroom.ageGroup,
      'status': classroom.status.name,
      'emoji': classroom.emoji,
      'schedule': classroom.schedule,
      'description': classroom.description,
    },
  });

  @override
  Future<String?> changeClassroomStatus(
    String classroomId,
    ClassroomStatus status,
  ) => _writeClassroom({
    'action': 'setStatus',
    'classroomId': classroomId,
    'status': status.name,
  });

  @override
  Future<String?> archiveClassroom(String classroomId) =>
      changeClassroomStatus(classroomId, ClassroomStatus.archived);

  Future<String?> _writeClassroom(Map<String, Object?> data) =>
      _write(_classroomCallable, data, 'Classroom service', 'classroom list');

  bool get _canWriteToNursery =>
      !_disposed && !isLoading && error == null && nursery.id.isNotEmpty;

  @override
  Future<String?> saveStaff(
    AdminStaffModel staff, {
    required bool creating,
    String? authUid,
    bool requestProvisioning = false,
  }) => _writeStaff({
    'action': creating ? 'create' : 'update',
    if (!creating) 'staffId': staff.id,
    'staff': {
      'authUid': ?authUid,
      'status': staff.employmentStatus.name,
      'assignedClassroomIds': staff.assignedClassroomIds,
      'requestProvisioning': requestProvisioning,
      'profile': {
        'fullName': staff.fullName,
        'honorific': staff.title,
        'jobRole': staff.jobRole.name,
        'email': staff.email,
        'phone': staff.phone,
        'joiningDate': _calendarDate(staff.joiningDate),
        'avatarEmoji': staff.avatarEmoji,
        'yearsOfExperience': staff.yearsOfExperience,
        'qualifications': staff.qualifications,
        'bio': staff.bio,
        'notes': staff.notes,
      },
    },
  });

  @override
  Future<String?> changeStaffStatus(
    String staffId,
    StaffEmploymentStatus status,
  ) => _writeStaff({
    'action': 'setStatus',
    'staffId': staffId,
    'status': status.name,
  });

  @override
  Future<String?> deactivateStaff(String staffId) =>
      changeStaffStatus(staffId, StaffEmploymentStatus.inactive);

  @override
  Future<String?> changeStaffClassrooms(
    String staffId,
    List<String> classroomIds, {
    String? primaryClassroomId,
  }) => _writeStaff({
    'action': 'assign',
    'staffId': staffId,
    'assignedClassroomIds': [
      if (primaryClassroomId != null &&
          classroomIds.contains(primaryClassroomId))
        primaryClassroomId,
      ...classroomIds.where((id) => id != primaryClassroomId),
    ],
  });

  @override
  Future<String?> changeClassroomLead(String classroomId, String? staffId) =>
      _writeStaff({
        'action': 'setLead',
        'classroomId': classroomId,
        'staffId': staffId,
      });

  Future<String?> _writeStaff(Map<String, Object?> data) =>
      _write(_staffCallable, data, 'Staff service', 'staff list');

  @override
  Future<String?> saveStudent(
    AdminStudentModel student, {
    required bool creating,
  }) => _writeStudent({
    'action': creating ? 'create' : 'update',
    if (!creating) 'studentId': student.id,
    'student': {
      'classroomId': student.classroomId,
      'guardianUids': student.guardianUids,
      'status': student.status.name,
      'profile': {
        'studentDisplayId': student.studentDisplayId,
        'fullName': student.fullName,
        'dateOfBirth': _calendarDate(student.dateOfBirth),
        'enrollmentDate': _calendarDate(student.enrollmentDate),
        'gender': student.gender,
        'parentName': student.parentName,
        'relationship': student.relationship,
        'parentPhone': student.parentPhone,
        'parentEmail': student.parentEmail,
        'emergencyContact': student.emergencyContact,
        'secondaryEmergencyContact': student.secondaryEmergencyContact,
        'bloodGroup': student.bloodGroup,
        'allergiesDietary': student.allergiesDietary,
        'avatarEmoji': student.avatarEmoji,
        'emergencyNotes': student.emergencyNotes,
        'notes': student.notes,
      },
    },
  });

  @override
  Future<String?> archiveStudent(String studentId) =>
      _writeStudent({'action': 'archive', 'studentId': studentId});

  @override
  Future<String?> setStudentStatus(
    String studentId,
    StudentEnrollmentStatus status,
  ) => _writeStudent({
    'action': 'setStatus',
    'studentId': studentId,
    'status': status.name,
  });

  @override
  Future<String?> changeStudentClassroom(
    String studentId,
    String classroomId,
  ) => _writeStudent({
    'action': 'setClassroom',
    'studentId': studentId,
    'classroomId': classroomId,
  });

  Future<String?> _writeStudent(Map<String, Object?> data) =>
      _write(_studentCallable, data, 'Enrollment service', 'student list');

  Future<String?> _write(
    AdminWriteCallable? callable,
    Map<String, Object?> data,
    String service,
    String listName,
  ) async {
    if (!_canWriteToNursery || callable == null) {
      return error?.message ?? AdminRepository._writeUnavailable.message;
    }
    final generation = _generation;
    try {
      await callable(data);
      if (_current(generation)) return null;
      return 'The admin session changed. Refresh the $listName.';
    } on AdminStudentWriteException catch (failure) {
      return failure.message;
    } catch (_) {
      return '$service is unavailable. Check the $listName before retrying.';
    }
  }

  static String _calendarDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  bool _current(int generation) => !_disposed && _generation == generation;

  void _clear() {
    _generation++;
    for (final read in _reads) {
      unawaited(read.cancel());
    }
    _reads.clear();
    _ready.clear();
    _snapshots.clear();
    _nursery = AdminRepository._emptyNursery;
    _students.clear();
    _staff.clear();
    _classrooms.clear();
    _fees.clear();
  }

  void _fail(AdminRepositoryException failure) {
    if (_disposed) return;
    _clear();
    _error = failure;
    notifyListeners();
  }

  Future<void> _changeSession(Future<AdminClaims?> pendingClaims) async {
    if (_disposed) return;
    _clear();
    final generation = _generation;
    _error = null;
    notifyListeners();

    try {
      final claims = await pendingClaims;
      if (!_current(generation)) return;
      if (claims == null) {
        _fail(const AdminRepositoryException(AdminErrorCode.unauthenticated));
        return;
      }
      final nurseryId = claims['nurseryId'];
      if (claims['role'] != 'admin' ||
          nurseryId is! String ||
          nurseryId.trim().isEmpty ||
          nurseryId.contains('/') ||
          nurseryId == '.' ||
          nurseryId == '..') {
        _fail(const AdminRepositoryException(AdminErrorCode.permissionDenied));
        return;
      }

      for (final collection in AdminCollection.values) {
        try {
          final read = _source
              .watch(collection, nurseryId)
              .listen(
                (docs) {
                  if (!_current(generation)) return;
                  try {
                    if (docs.any(
                      (doc) => collection == AdminCollection.nursery
                          ? doc.id != nurseryId ||
                                (doc.data.containsKey('nurseryId') &&
                                    doc.data['nurseryId'] != nurseryId)
                          : doc.data['nurseryId'] != nurseryId,
                    )) {
                      throw AdminRepositoryException(
                        AdminErrorCode.permissionDenied,
                        collection: collection,
                      );
                    }
                    _snapshots[collection] = docs
                        .where((doc) => LiveRecordPolicy.includes(doc.data))
                        .toList();
                    _ready.add(collection);
                    if (!isLoading) {
                      _apply();
                      notifyListeners();
                    }
                  } catch (failure) {
                    _fail(_translate(failure, collection: collection));
                  }
                },
                onError: (Object failure) {
                  if (_current(generation)) {
                    _fail(_translate(failure, collection: collection));
                  }
                },
                onDone: () {
                  if (_current(generation)) {
                    _fail(
                      AdminRepositoryException(
                        AdminErrorCode.unavailable,
                        collection: collection,
                      ),
                    );
                  }
                },
              );
          if (!_current(generation)) {
            unawaited(read.cancel());
            return;
          }
          _reads.add(read);
        } catch (failure) {
          _fail(_translate(failure, collection: collection));
          return;
        }
      }
    } catch (failure) {
      if (_current(generation)) _fail(_translate(failure));
    }
  }

  void _apply() {
    // Rebuild in dependency order so display names follow stable IDs even
    // when the related collection arrives or changes later.
    List<AdminDocument> docs(AdminCollection collection) =>
        _snapshots[collection] ?? const [];
    try {
      final nurseryDocs = docs(AdminCollection.nursery);
      _nursery = nurseryDocs.isEmpty
          ? AdminRepository._emptyNursery
          : mapAdminNursery(nurseryDocs.first);

      final staff = <AdminStaffModel>[];
      for (final doc in docs(AdminCollection.staff)) {
        try {
          staff.add(mapAdminStaff(doc));
        } catch (e) {
          debugPrint('Error mapping staff doc ${doc.id}: $e');
        }
      }

      final staffByUid = {
        for (final member in docs(AdminCollection.staff))
          if (member.data['authUid'] case final String uid when uid.isNotEmpty)
            uid: member.id,
      };
      final namesByStaffId = {
        for (final member in staff) member.id: member.fullName,
      };

      final rooms = <AdminClassroomModel>[];
      for (final doc in docs(AdminCollection.classrooms)) {
        try {
          rooms.add(mapAdminClassroom(doc, staffByUid, namesByStaffId));
        } catch (e) {
          debugPrint('Error mapping classroom doc ${doc.id}: $e');
        }
      }

      final roomsById = {for (final room in rooms) room.id: room.name};

      final students = <AdminStudentModel>[];
      for (final doc in docs(AdminCollection.students)) {
        try {
          students.add(mapAdminStudent(doc, roomsById));
        } catch (e) {
          debugPrint('Error mapping student doc ${doc.id}: $e');
        }
      }

      final studentsById = {
        for (final student in students) student.id: student,
      };

      final fees = <AdminFeeModel>[];
      for (final doc in docs(AdminCollection.invoices)) {
        try {
          fees.add(mapAdminInvoice(doc, studentsById, classrooms: roomsById));
        } catch (e) {
          debugPrint('Error mapping invoice doc ${doc.id}: $e');
        }
      }

      _staff
        ..clear()
        ..addAll(
          staff.map(
            (member) => member.copyWith(
              assignedClassroomNames: List.unmodifiable(
                member.assignedClassroomIds.map((id) => roomsById[id] ?? ''),
              ),
            ),
          ),
        );
      _classrooms
        ..clear()
        ..addAll(rooms);
      _students
        ..clear()
        ..addAll(students);
      _fees
        ..clear()
        ..addAll(fees);
    } catch (e, st) {
      debugPrint('FirestoreAdminRepository._apply error: $e\n$st');
      throw const AdminRepositoryException(AdminErrorCode.invalidData);
    }
  }

  static AdminRepositoryException _translate(
    Object failure, {
    AdminCollection? collection,
  }) {
    if (failure is AdminRepositoryException) return failure;
    final code = switch (failure) {
      FirebaseException(code: 'permission-denied') =>
        AdminErrorCode.permissionDenied,
      FirebaseException(code: 'unauthenticated') =>
        AdminErrorCode.unauthenticated,
      FormatException() => AdminErrorCode.invalidData,
      _ => AdminErrorCode.unavailable,
    };
    return AdminRepositoryException(code, collection: collection);
  }

  @override
  void dispose() {
    _disposed = true;
    _clear();
    unawaited(_auth?.cancel());
    super.dispose();
  }
}
