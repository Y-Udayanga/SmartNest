import 'dart:async';

import '../../../../core/config/dashboard_data_policy.dart';
import '../../../../core/config/live_record_policy.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/payment_model.dart';
import '../models/admin_models.dart';
import '../models/admin_event_model.dart';
import 'admin_firestore_mappers.dart';
import 'admin_firestore_source.dart';
import 'admin_student_callable.dart';
import '../../../auth/data/repositories/auth_repository.dart';

export 'admin_firestore_source.dart';

part 'firestore_admin_repository.dart';
part 'mock_admin_repository.dart';

/// Synchronous UI projections of the current repository snapshot.
abstract class AdminRepository extends ChangeNotifier {
  static final AdminRepository instance = select(
    mode: DashboardDataPolicy.useFixtures ? 'mock' : 'firebase',
    createMock: MockAdminRepository.new,
    createLive: () {
      final source = FirebaseAdminFirestoreSource(
        () => FirebaseFirestore.instance,
      );
      return FirestoreAdminRepository(
        adminClaims: watchFirebaseAdminClaims,
        source: source,
        studentCallable: callAdminStudentEnrollment,
        staffCallable: callAdminStaffEmployment,
        classroomCallable: callAdminClassroomManagement,
        billingCallable: callAdminBilling,
        invoiceLedger: source.watchInvoiceLedger,
      );
    },
  );

  static AdminRepository select({
    required String mode,
    required AdminRepository Function() createMock,
    required AdminRepository Function() createLive,
    bool allowMock = kDebugMode,
  }) => switch (mode) {
    'mock' when allowMock => createMock(),
    'firebase' => createLive(),
    _ => throw ArgumentError.value(mode, 'SMARTNEST_BACKEND'),
  };

  static const _writeUnavailable = AdminRepositoryException(
    AdminErrorCode.writeUnavailable,
  );

  static const _emptyNursery = NurseryModel(
    id: '',
    name: '',
    tagline: '',
    address: '',
    phone: '',
    email: '',
    website: '',
    principalName: '',
    licenseNumber: '',
    establishedYear: 0,
  );
  NurseryModel _nursery = _emptyNursery;
  NurseryModel get nursery => _nursery;
  final List<AdminStudentModel> _students = [];
  final List<AdminStaffModel> _staff = [];
  final List<AdminClassroomModel> _classrooms = [];
  final List<AdminFeeModel> _fees = [];
  final List<AdminAuditLog> _auditLogs = [];

  List<AdminStudentModel> get students => List.unmodifiable(_students);
  List<AdminStaffModel> get staff => List.unmodifiable(_staff);
  List<AdminClassroomModel> get classrooms => List.unmodifiable(_classrooms);
  List<AdminFeeModel> get fees => List.unmodifiable(_fees);
  List<AdminAuditLog> get auditLogs => List.unmodifiable(_auditLogs);

  bool get isLoading => false;
  bool get canWrite => false;
  bool get canManageStudents => canWrite;
  bool get usesVerifiedGuardians => false;
  bool get canManageStaff => canWrite;
  bool get usesStaffAccounts => false;
  bool get canManageClassrooms => canWrite;
  bool get usesClassroomArchive => false;
  bool get canManageBilling => canWrite;
  bool get usesBillingLedger => false;
  List<String> get billingPaymentMethods => paymentMethods;
  AdminRepositoryException? get error => null;
  int get sessionRevision => 0;
  final _changes = StreamController<void>.broadcast();

  Stream<List<AdminStudentModel>> watchStudents() => _watch(() => students);
  Stream<List<AdminStaffModel>> watchStaff() => _watch(() => staff);
  Stream<List<AdminClassroomModel>> watchClassrooms() =>
      _watch(() => classrooms);
  Stream<List<AdminFeeModel>> watchInvoices() => _watch(() => fees);
  Stream<AdminOverview> watchOverview() => _watch(
    () => AdminOverview(
      nursery: nursery,
      studentCount: totalStudentsCount,
      staffCount: totalStaffCount,
      classroomCount: totalClassroomsCount,
      invoiceCount: fees.length,
      outstandingMinor: fees.fold(
        0,
        (total, fee) => total + (fee.outstandingAmount * 100).round(),
      ),
    ),
  );

  Stream<T> _watch<T>(T Function() read) => Stream.multi((sink) {
    void emit() {
      final failure = error;
      if (failure != null) {
        sink.addError(failure);
      } else if (!isLoading) {
        sink.add(read());
      }
    }

    final subscription = _changes.stream.listen(
      (_) => emit(),
      onDone: sink.close,
    );
    sink.onCancel = subscription.cancel;
    if (!_changes.isClosed) emit();
  }, isBroadcast: true);

  @override
  void notifyListeners() {
    if (_changes.isClosed) return;
    _changes.add(null);
    super.notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_changes.close());
    super.dispose();
  }

  AdminClassroomModel? getClassroomById(String id) {
    try {
      return _classrooms.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Validates staff exists
  AdminStaffModel? getStaffById(String id) {
    try {
      return _staff.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Validates student exists
  AdminStudentModel? getStudentById(String id) {
    try {
      return _students.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Number of active students in a classroom
  int getStudentCountInClassroom(String classroomId) {
    return _students
        .where(
          (s) =>
              s.classroomId == classroomId &&
              s.status == StudentEnrollmentStatus.active,
        )
        .length;
  }

  /// Remaining capacity for classroom
  int getAvailableSpotsInClassroom(String classroomId) {
    final cls = getClassroomById(classroomId);
    if (cls == null) return 0;
    final enrolled = getStudentCountInClassroom(classroomId);
    final spots = cls.capacity - enrolled;
    return spots > 0 ? spots : 0;
  }

  /// Check whether classroom is at max capacity
  bool isClassroomFull(String classroomId) {
    final cls = getClassroomById(classroomId);
    if (cls == null) return true;
    return getStudentCountInClassroom(classroomId) >= cls.capacity;
  }

  // --- CRUD: STUDENTS ---

  String? addStudent(AdminStudentModel student) => _writeUnavailable.message;

  String? updateStudent(AdminStudentModel student) => _writeUnavailable.message;

  String? deleteStudent(String studentId, {bool archiveIfHasHistory = true}) =>
      _writeUnavailable.message;

  String? toggleStudentStatus(String studentId) => _writeUnavailable.message;

  Future<String?> saveStudent(
    AdminStudentModel student, {
    required bool creating,
  }) async => creating ? addStudent(student) : updateStudent(student);

  Future<String?> archiveStudent(String studentId) async =>
      deleteStudent(studentId);

  Future<String?> setStudentStatus(
    String studentId,
    StudentEnrollmentStatus status,
  ) async {
    final student = getStudentById(studentId);
    if (student == null) return toggleStudentStatus(studentId);
    if (student.status == status) return null;
    final toggleTarget = student.status == StudentEnrollmentStatus.active
        ? StudentEnrollmentStatus.inactive
        : StudentEnrollmentStatus.active;
    return status == toggleTarget
        ? toggleStudentStatus(studentId)
        : updateStudent(student.copyWith(status: status));
  }

  Future<String?> changeStudentClassroom(
    String studentId,
    String classroomId,
  ) async => classroomId.isEmpty
      ? removeStudentFromClassroom(studentId)
      : transferStudent(studentId, classroomId);

  List<AdminStudentModel> getFilteredStudents({
    String query = '',
    StudentEnrollmentStatus? status,
    String? classroomId,
    bool onlyRecent = false,
    String sortBy = 'Name (A-Z)',
  }) {
    List<AdminStudentModel> result = List.from(_students);

    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((s) {
        return s.fullName.toLowerCase().contains(q) ||
            s.studentDisplayId.toLowerCase().contains(q) ||
            s.parentName.toLowerCase().contains(q) ||
            s.classroomName.toLowerCase().contains(q);
      }).toList();
    }

    if (status != null) {
      result = result.where((s) => s.status == status).toList();
    }

    if (onlyRecent) {
      final now = DateTime.now();
      result = result.where((s) {
        return now.difference(s.enrollmentDate).inDays <= 60 ||
            (s.enrollmentDate.year == now.year &&
                s.enrollmentDate.month == now.month);
      }).toList();
    }

    if (classroomId != null && classroomId.isNotEmpty && classroomId != 'all') {
      result = result.where((s) => s.classroomId == classroomId).toList();
    }

    if (sortBy == 'Name (A-Z)') {
      result.sort((a, b) => a.fullName.compareTo(b.fullName));
    } else if (sortBy == 'Name (Z-A)') {
      result.sort((a, b) => b.fullName.compareTo(a.fullName));
    } else if (sortBy == 'Recent Enrollment') {
      result.sort((a, b) => b.enrollmentDate.compareTo(a.enrollmentDate));
    } else if (sortBy == 'Age') {
      result.sort((a, b) => a.dateOfBirth.compareTo(b.dateOfBirth));
    }

    return result;
  }

  // --- CRUD: STAFF ---

  /// Add staff member
  String? addStaff(AdminStaffModel newStaff) => _writeUnavailable.message;

  String? updateStaff(AdminStaffModel updatedStaff) =>
      _writeUnavailable.message;

  Future<String?> saveStaff(
    AdminStaffModel staff, {
    required bool creating,
    String? authUid,
    bool requestProvisioning = false,
  }) async => creating ? addStaff(staff) : updateStaff(staff);

  Future<String?> changeStaffStatus(
    String staffId,
    StaffEmploymentStatus status,
  ) async {
    final staff = getStaffById(staffId);
    if (staff == null) return 'Staff record was not found.';
    return updateStaff(staff.copyWith(employmentStatus: status));
  }

  Future<String?> deactivateStaff(String staffId) async => deleteStaff(staffId);

  Future<String?> changeStaffClassrooms(
    String staffId,
    List<String> classroomIds, {
    String? primaryClassroomId,
  }) async => assignStaffClassrooms(
    staffId,
    classroomIds,
    primaryClassroomId: primaryClassroomId,
  );

  Future<String?> changeClassroomLead(
    String classroomId,
    String? staffId,
  ) async => assignLeadTeacherToClassroom(classroomId, staffId);

  String? deleteStaff(String staffId, {bool archiveInstead = true}) =>
      _writeUnavailable.message;

  String? assignStaffClassrooms(
    String staffId,
    List<String> classroomIds, {
    String? primaryClassroomId,
  }) => _writeUnavailable.message;

  List<AdminStaffModel> getFilteredStaff({
    String query = '',
    StaffJobRole? role,
    StaffEmploymentStatus? status,
    String? categoryFilter,
    String? classroomId,
    String sortBy = 'Name (A-Z)',
  }) {
    List<AdminStaffModel> result = List.from(_staff);

    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((s) {
        return s.fullName.toLowerCase().contains(q) ||
            s.staffDisplayId.toLowerCase().contains(q) ||
            s.email.toLowerCase().contains(q) ||
            s.phone.toLowerCase().contains(q) ||
            s.jobRole.label.toLowerCase().contains(q);
      }).toList();
    }

    if (role != null) {
      result = result.where((s) => s.jobRole == role).toList();
    }

    if (status != null) {
      result = result.where((s) => s.employmentStatus == status).toList();
    }

    if (categoryFilter != null) {
      switch (categoryFilter) {
        case 'activeTeachers':
          result = result
              .where(
                (s) =>
                    s.jobRole.isTeacherRole &&
                    s.employmentStatus == StaffEmploymentStatus.active,
              )
              .toList();
          break;
        case 'unassignedTeachers':
          result = result
              .where(
                (s) =>
                    s.jobRole.isTeacherRole &&
                    s.employmentStatus == StaffEmploymentStatus.active &&
                    s.assignedClassroomIds.isEmpty,
              )
              .toList();
          break;
        case 'teachers':
          result = result.where((s) => s.jobRole.isTeacherRole).toList();
          break;
        case 'assistants':
          result = result.where((s) => s.jobRole.isAssistantRole).toList();
          break;
        case 'other':
          result = result.where((s) => !s.jobRole.isTeacherRole).toList();
          break;
        case 'active':
          result = result
              .where((s) => s.employmentStatus == StaffEmploymentStatus.active)
              .toList();
          break;
        case 'inactive':
          result = result
              .where((s) => s.employmentStatus != StaffEmploymentStatus.active)
              .toList();
          break;
        default:
          break;
      }
    }

    if (classroomId != null && classroomId.isNotEmpty && classroomId != 'all') {
      if (classroomId == 'unassigned') {
        result = result.where((s) => s.assignedClassroomIds.isEmpty).toList();
      } else {
        result = result
            .where((s) => s.assignedClassroomIds.contains(classroomId))
            .toList();
      }
    }

    if (sortBy == 'Name (A-Z)') {
      result.sort((a, b) => a.fullName.compareTo(b.fullName));
    } else if (sortBy == 'Name (Z-A)') {
      result.sort((a, b) => b.fullName.compareTo(a.fullName));
    } else if (sortBy == 'Role') {
      result.sort((a, b) => a.jobRole.label.compareTo(b.jobRole.label));
    } else if (sortBy == 'Experience') {
      result.sort((a, b) => b.yearsOfExperience.compareTo(a.yearsOfExperience));
    }

    return result;
  }

  // --- CRUD: CLASSROOMS ---

  /// Add a new classroom
  String? addClassroom(AdminClassroomModel newClass) =>
      _writeUnavailable.message;

  String? updateClassroom(AdminClassroomModel updatedClass) =>
      _writeUnavailable.message;

  Future<String?> saveClassroom(
    AdminClassroomModel classroom, {
    required bool creating,
    bool updateLead = false,
    bool updateAssistant = false,
  }) async => creating ? addClassroom(classroom) : updateClassroom(classroom);

  Future<String?> changeClassroomStatus(
    String classroomId,
    ClassroomStatus status,
  ) async {
    final room = getClassroomById(classroomId);
    if (room == null) return 'Classroom was not found.';
    if (room.status == status) return null;
    final toggleTarget = room.status == ClassroomStatus.active
        ? ClassroomStatus.archived
        : ClassroomStatus.active;
    if (toggleTarget != status) {
      return updateClassroom(room.copyWith(status: status));
    }
    toggleClassroomStatus(classroomId);
    return null;
  }

  Future<String?> archiveClassroom(String classroomId) async =>
      deleteClassroom(classroomId);

  String? assignLeadTeacherToClassroom(
    String classroomId,
    String? teacherStaffId,
  ) => _writeUnavailable.message;

  String? transferStudent(String studentId, String targetClassroomId) =>
      _writeUnavailable.message;

  String? assignStudentToClassroom(String studentId, String classroomId) =>
      _writeUnavailable.message;

  String? removeStudentFromClassroom(String studentId) =>
      _writeUnavailable.message;

  void toggleClassroomStatus(String classroomId) => throw _writeUnavailable;

  String? deleteClassroom(String classroomId) => _writeUnavailable.message;

  List<AdminClassroomModel> getFilteredClassrooms({
    String query = '',
    String? ageGroup,
    ClassroomStatus? status,
    String? categoryFilter,
    String sortBy = 'Name (A-Z)',
  }) {
    List<AdminClassroomModel> result = List.from(_classrooms);

    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((c) {
        return c.name.toLowerCase().contains(q) ||
            c.roomNumber.toLowerCase().contains(q) ||
            c.leadTeacherName.toLowerCase().contains(q) ||
            c.ageGroup.toLowerCase().contains(q);
      }).toList();
    }

    if (ageGroup != null &&
        ageGroup.isNotEmpty &&
        ageGroup != 'All Ages' &&
        ageGroup != 'All') {
      result = result.where((c) => c.ageGroup == ageGroup).toList();
    }

    if (status != null) {
      result = result.where((c) => c.status == status).toList();
    }

    if (categoryFilter != null) {
      switch (categoryFilter) {
        case 'active':
          result = result
              .where((c) => c.status == ClassroomStatus.active)
              .toList();
          break;
        case 'inactive':
          result = result
              .where((c) => c.status != ClassroomStatus.active)
              .toList();
          break;
        case 'unassigned':
          result = result.where((c) => c.leadTeacherId.isEmpty).toList();
          break;
        case 'nearCapacity':
          result = result.where((c) {
            final count = getStudentCountInClassroom(c.id);
            final ratio = c.capacity > 0 ? count / c.capacity : 0.0;
            return ratio >= 0.85;
          }).toList();
          break;
        case 'availablePlaces':
          result = result
              .where((c) => getAvailableSpotsInClassroom(c.id) > 0)
              .toList();
          break;
        case 'all':
        default:
          break;
      }
    }

    if (sortBy == 'Name (A-Z)') {
      result.sort((a, b) => a.name.compareTo(b.name));
    } else if (sortBy == 'Name (Z-A)') {
      result.sort((a, b) => b.name.compareTo(a.name));
    } else if (sortBy == 'Capacity (High-Low)') {
      result.sort((a, b) => b.capacity.compareTo(a.capacity));
    } else if (sortBy == 'Available Spots') {
      result.sort(
        (a, b) =>
            getAvailableSpotsInClassroom(b.id)
                .compareTo(getAvailableSpotsInClassroom(a.id)),
      );
    }

    return result;
  }

  // --- CRUD: FEES & PAYMENTS ---

  int _financialSequence = 0;
  String nextFinancialId(String prefix) => '';

  AdminFeeModel? getFeeById(String id) {
    for (final fee in _fees) {
      if (fee.id == id) return fee;
    }
    return null;
  }

  String? addFee(AdminFeeModel fee) => _writeUnavailable.message;

  String? updateFee(AdminFeeModel updatedFee) => _writeUnavailable.message;

  Future<String?> saveInvoice(
    AdminFeeModel invoice, {
    required bool creating,
  }) async => creating ? addFee(invoice) : updateFee(invoice);

  Future<String?> recordInvoicePayment(
    String invoiceId,
    double amount,
    String method, {
    required String idempotencyKey,
    required DateTime paymentDate,
    String referenceNumber = '',
    String notes = '',
  }) async => recordPayment(
    invoiceId,
    amount,
    method,
    paymentDate: paymentDate,
    referenceNumber: referenceNumber,
    notes: notes,
  );

  Future<String?> voidInvoice(String invoiceId, String reason) async =>
      voidFee(invoiceId, reason);

  Stream<List<AdminFeeTransaction>> watchFeeTransactions(String invoiceId) =>
      _watch(() => getFeeById(invoiceId)?.transactions ?? const []);

  static const paymentMethods = [
    'Cash',
    'Bank Transfer',
    'Card (Recorded Externally)',
  ];

  String? recordPayment(
    String feeId,
    double paymentAmount,
    String paymentMethod, {
    String notes = '',
    DateTime? paymentDate,
    String referenceNumber = '',
  }) => _writeUnavailable.message;

  String? voidFee(String feeId, String reason) => _writeUnavailable.message;

  String? deleteFee(String feeId) => _writeUnavailable.message;

  List<AdminFeeModel> getFilteredFees({
    String query = '',
    PaymentStatus? status,
    String? classroomId,
    String? term,
    DateTime? billingMonth,
    bool? voided,
  }) {
    List<AdminFeeModel> result = List.from(_fees);

    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((f) {
        return f.invoiceNumber.toLowerCase().contains(q) ||
            f.studentName.toLowerCase().contains(q) ||
            f.title.toLowerCase().contains(q);
      }).toList();
    }

    if (voided != null) {
      result = result.where((f) => f.isVoided == voided).toList();
    }
    if (billingMonth != null) {
      result = result
          .where(
            (f) =>
                f.effectiveBillingMonth.year == billingMonth.year &&
                f.effectiveBillingMonth.month == billingMonth.month,
          )
          .toList();
    }
    if (status != null) {
      result = result.where((f) => !f.isVoided && f.status == status).toList();
    }

    if (classroomId != null && classroomId.isNotEmpty && classroomId != 'all') {
      result = result.where((f) => f.classroomId == classroomId).toList();
    }

    if (term != null && term.isNotEmpty && term != 'All Terms') {
      result = result.where((f) => f.billingPeriod.contains(term)).toList();
    }

    result.sort((a, b) => b.dueDate.compareTo(a.dueDate));
    return result;
  }

  // --- REAL-TIME KPI & STATS CALCULATIONS ---

  int get totalStudentsCount => _students.length;
  int get activeStudentsCount =>
      _students.where((s) => s.status == StudentEnrollmentStatus.active).length;
  int get pendingStudentsCount => _students
      .where((s) => s.status == StudentEnrollmentStatus.pending)
      .length;
  int get inactiveStudentsCount => _students
      .where((s) => s.status == StudentEnrollmentStatus.inactive)
      .length;
  int get recentlyEnrolledCount {
    final now = DateTime.now();
    return _students.where((s) {
      return now.difference(s.enrollmentDate).inDays <= 60 ||
          (s.enrollmentDate.year == now.year &&
              s.enrollmentDate.month == now.month);
    }).length;
  }

  int get totalStaffCount => _staff.length;
  int get activeStaffCount => _staff
      .where((s) => s.employmentStatus == StaffEmploymentStatus.active)
      .length;
  int get activeTeachersCount => _staff
      .where(
        (s) =>
            s.jobRole.isTeacherRole &&
            s.employmentStatus == StaffEmploymentStatus.active,
      )
      .length;
  int get otherStaffCount =>
      _staff.where((s) => !s.jobRole.isTeacherRole).length;
  int get unassignedTeachersCount => _staff
      .where(
        (s) =>
            s.jobRole.isTeacherRole &&
            s.assignedClassroomIds.isEmpty &&
            s.employmentStatus == StaffEmploymentStatus.active,
      )
      .length;
  int get leadTeachersCount =>
      _staff.where((s) => s.jobRole == StaffJobRole.leadTeacher).length;

  int get totalClassroomsCount => _classrooms.length;
  int get totalCapacity => _classrooms.fold(
    0,
    (total, c) =>
        total +
        (c.status == ClassroomStatus.active && c.capacity > 0 ? c.capacity : 0),
  );
  int get totalEnrolledInClassrooms => _students
      .where(
        (s) =>
            s.status == StudentEnrollmentStatus.active &&
            _classrooms.any(
              (c) =>
                  c.id == s.classroomId && c.status == ClassroomStatus.active,
            ),
      )
      .length;

  double get overallOccupancyPercentage {
    if (totalCapacity == 0) return 0.0;
    return (totalEnrolledInClassrooms / totalCapacity) * 100.0;
  }

  double get totalBilledAmount => _fees.fold(
    0.0,
    (total, f) => total + (f.isVoided ? f.paidAmount : f.amount),
  );
  double get totalOverdueAmount => _fees
      .where((f) => f.isOverdue)
      .fold(0.0, (total, f) => total + f.outstandingAmount);
  int get pendingInvoicesCount =>
      _fees.where((f) => !f.isVoided && f.outstandingAmount > 0).length;

  double get totalCollectedAmount =>
      _fees.fold(0.0, (total, f) => total + f.paidAmount);
  double get totalOutstandingAmount =>
      _fees.fold(0.0, (total, f) => total + f.outstandingAmount);
  int get overdueInvoicesCount => _fees.where((f) => f.isOverdue).length;

  double get collectionRatePercentage {
    if (totalBilledAmount == 0.0) return 0.0;
    return (totalCollectedAmount / totalBilledAmount) * 100.0;
  }

  double get averageDailyAttendancePercentage => double.nan;

  int get activeClassroomsCount =>
      _classrooms.where((c) => c.status == ClassroomStatus.active).length;

  int get unassignedClassroomsCount => _classrooms
      .where(
        (c) =>
            c.status == ClassroomStatus.active &&
            (c.leadTeacherId.isEmpty ||
                c.leadTeacherName.trim().isEmpty ||
                c.leadTeacherName.toLowerCase() == 'unassigned'),
      )
      .length;

  int get availableClassroomPlaces {
    final diff = totalCapacity - totalEnrolledInClassrooms;
    return diff > 0 ? diff : 0;
  }

  int get totalAvailablePlaces => availableClassroomPlaces;

  int get newEnrollmentsThisMonth {
    final now = DateTime.now();
    return _students.where((s) {
      return s.enrollmentDate.year == now.year &&
          s.enrollmentDate.month == now.month;
    }).length;
  }

  double get pendingFeesAmount => _fees
      .where(
        (f) =>
            f.status == PaymentStatus.pending ||
            f.status == PaymentStatus.partiallyPaid,
      )
      .fold(0.0, (total, f) => total + f.outstandingAmount);

  String get staffToChildRatio {
    final activeStaff = activeStaffCount;
    final activeKids = activeStudentsCount;
    if (activeStaff == 0) return 'N/A';
    final ratio = (activeKids / activeStaff).toStringAsFixed(1);
    return '1 : $ratio';
  }

  // --- DETERMINISTIC SIMULATED AI INSIGHTS ---

  List<AdminAiInsight> getAiInsights() => const [];

  List<AdminAlertItem> getImportantAlerts() {
    final List<AdminAlertItem> alerts = [];

    // 1. Capacity warnings for rooms near or at capacity
    for (final c in _classrooms) {
      final count = getStudentCountInClassroom(c.id);
      final ratio = c.capacity > 0 ? count / c.capacity : 0.0;
      if (ratio >= 0.8) {
        alerts.add(
          AdminAlertItem(
            id: 'alert_cap_${c.id}',
            title: '${c.name} Nearing Capacity',
            message:
                '${(ratio * 100).toInt()}% seats occupied ($count / ${c.capacity} enrolled). Only ${c.capacity - count} spot(s) remaining.',
            urgency: ratio >= 0.95 ? 'High' : 'Moderate',
            category: 'Classroom Capacity',
          ),
        );
      }
    }

    // 2. Financial & overdue fee alerts
    if (overdueInvoicesCount > 0) {
      alerts.add(
        AdminAlertItem(
          id: 'alert_fees_overdue',
          title: '$overdueInvoicesCount Overdue Fee Invoices',
          message:
              'Total overdue balance is LKR ${totalOverdueAmount.toStringAsFixed(2)}. Review the fee ledger.',
          urgency: 'High',
          category: 'Outstanding Fees',
        ),
      );
    }

    // 3. Pending registrations alert
    if (pendingStudentsCount > 0) {
      alerts.add(
        AdminAlertItem(
          id: 'alert_pending_students',
          title: '$pendingStudentsCount Student Registration Pending',
          message: 'Review health information, guardian details, and room placement to finalize enrollment.',
          urgency: 'Moderate',
          category: 'Registration',
        ),
      );
    }

    return alerts;
  }

  void resetToDefaults() {}
}
