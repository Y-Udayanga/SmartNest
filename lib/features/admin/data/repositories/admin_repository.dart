import 'package:flutter/material.dart';

import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/payment_model.dart';
import '../models/admin_models.dart';

/// Central In-Memory Repository for Nursery Administration Module.
///
/// Implements full CRUD, search, filter, real-time KPI calculations,
/// referential integrity enforcement, and change notifications to all dependent views.
/// Bridges and stays synchronized with MockTeacherRepository & MockParentRepository.
class AdminRepository extends ChangeNotifier {
  static final AdminRepository instance = AdminRepository._internal();

  AdminRepository._internal() {
    _initializeSeedData();
  }

  // --- SEED DATA & STORAGE ---

  late NurseryModel nursery;
  final List<AdminStudentModel> _students = [];
  final List<AdminStaffModel> _staff = [];
  final List<AdminClassroomModel> _classrooms = [];
  final List<AdminFeeModel> _fees = [];
  final List<AdminAuditLog> _auditLogs = [];

  // Getters for immutable access
  List<AdminStudentModel> get students => List.unmodifiable(_students);
  List<AdminStaffModel> get staff => List.unmodifiable(_staff);
  List<AdminClassroomModel> get classrooms => List.unmodifiable(_classrooms);
  List<AdminFeeModel> get fees => List.unmodifiable(_fees);
  List<AdminAuditLog> get auditLogs => List.unmodifiable(_auditLogs);

  void _initializeSeedData() {
    nursery = const NurseryModel(
      id: 'nursery_1',
      name: 'SmartNest Early Learning Centre',
      tagline:
          'Nurturing curious minds with playful discovery and AI-guided care',
      address: '42 Lotus Grove, Cinnamon Gardens, Colombo 07, Sri Lanka',
      phone: '+94 11 234 5678',
      email: 'admin@smartnest.lk',
      website: 'https://smartnest.lk',
      principalName: 'Dr. Sarah Jenkins',
      licenseNumber: 'LK-ECC-2024-0089',
      establishedYear: 2018,
    );

    _classrooms.clear();
    _classrooms.addAll([
      const AdminClassroomModel(
        id: 'class_1',
        name: 'Little Explorers',
        ageGroup: '3 - 4 Years',
        roomNumber: 'Room 102',
        capacity: 25,
        leadTeacherId: 'staff_1',
        leadTeacherName: 'Ms. Nethmi Perera',
        assistantTeacherName: 'Ms. Kavindi Silva',
        schedule: 'Mon - Fri, 8:00 AM - 1:00 PM',
        status: ClassroomStatus.active,
        emoji: '🌱',
        description: 'Hands-on sensory development, early phonics, and cooperative social play.',
      ),
      const AdminClassroomModel(
        id: 'class_2',
        name: 'Tiny Sprouts',
        ageGroup: '2 - 3 Years',
        roomNumber: 'Room 101',
        capacity: 16,
        leadTeacherId: 'staff_2',
        leadTeacherName: 'Ms. Sarah Fernando',
        assistantTeacherName: 'Ms. Dilani Senanayake',
        schedule: 'Mon - Fri, 8:30 AM - 12:30 PM',
        status: ClassroomStatus.active,
        emoji: '🌿',
        description: 'Gentle sensory exploration, gross motor milestones, and emotional grounding.',
      ),
      const AdminClassroomModel(
        id: 'class_3',
        name: 'Sunshine Room',
        ageGroup: '4 - 5 Years',
        roomNumber: 'Room 103',
        capacity: 20,
        leadTeacherId: 'staff_3',
        leadTeacherName: 'Mr. Roshan Wickrama',
        assistantTeacherName: 'Ms. Anoma Rathnayake',
        schedule: 'Mon - Fri, 8:00 AM - 1:30 PM',
        status: ClassroomStatus.active,
        emoji: '☀️',
        description: 'School readiness, foundational numeracy, and expressive project arts.',
      ),
      const AdminClassroomModel(
        id: 'class_4',
        name: 'Rainbow Toddlers',
        ageGroup: '18 - 24 Months',
        roomNumber: 'Room 104',
        capacity: 12,
        leadTeacherId: 'staff_4',
        leadTeacherName: 'Ms. Kavindi Silva',
        assistantTeacherName: 'Ms. Priyanthi Gunasekara',
        schedule: 'Mon - Thu, 9:00 AM - 12:00 PM',
        status: ClassroomStatus.active,
        emoji: '🌈',
        description: 'First steps, language emergence, music, and nurturing responsive attachments.',
      ),
    ]);

    _staff.clear();
    _staff.addAll([
      AdminStaffModel(
        id: 'staff_1',
        staffDisplayId: 'STF-001',
        fullName: 'Nethmi Perera',
        title: 'Ms.',
        jobRole: StaffJobRole.leadTeacher,
        email: 'nethmi.perera@smartnest.lk',
        phone: '+94 71 889 2341',
        assignedClassroomIds: const ['class_1'],
        assignedClassroomNames: const ['Little Explorers'],
        employmentStatus: StaffEmploymentStatus.active,
        joiningDate: DateTime(2021, 2, 1),
        avatarEmoji: '👩‍🏫',
        yearsOfExperience: 6,
        bio: 'Lead Teacher for Little Explorers. Certified in Early Childhood Montessori & Reggio Emilia.',
        qualifications: const [
          'Diploma in Early Childhood Education',
          'First Aid Certified',
        ],
      ),
      AdminStaffModel(
        id: 'staff_2',
        staffDisplayId: 'STF-002',
        fullName: 'Sarah Fernando',
        title: 'Ms.',
        jobRole: StaffJobRole.leadTeacher,
        email: 'sarah.fernando@smartnest.lk',
        phone: '+94 77 345 6789',
        assignedClassroomIds: const ['class_2'],
        assignedClassroomNames: const ['Tiny Sprouts'],
        employmentStatus: StaffEmploymentStatus.active,
        joiningDate: DateTime(2022, 5, 15),
        avatarEmoji: '👩‍🏫',
        yearsOfExperience: 4,
        bio: 'Specialist in toddler sensory integration and responsive infant-toddler development.',
        qualifications: const ['B.Ed. in Child Psychology', 'Pediatric CPR'],
      ),
      AdminStaffModel(
        id: 'staff_3',
        staffDisplayId: 'STF-003',
        fullName: 'Roshan Wickrama',
        title: 'Mr.',
        jobRole: StaffJobRole.leadTeacher,
        email: 'roshan.wickrama@smartnest.lk',
        phone: '+94 76 567 8901',
        assignedClassroomIds: const ['class_3'],
        assignedClassroomNames: const ['Sunshine Room'],
        employmentStatus: StaffEmploymentStatus.active,
        joiningDate: DateTime(2020, 1, 10),
        avatarEmoji: '👨‍🏫',
        yearsOfExperience: 8,
        bio: 'Preschool literacy advocate with extensive experience in play-based math foundations.',
        qualifications: const [
          'Master in Early Years Education',
          'Speech Guidance Coach',
        ],
      ),
      AdminStaffModel(
        id: 'staff_4',
        staffDisplayId: 'STF-004',
        fullName: 'Kavindi Silva',
        title: 'Ms.',
        jobRole: StaffJobRole.assistantTeacher,
        email: 'kavindi.silva@smartnest.lk',
        phone: '+94 75 432 1098',
        assignedClassroomIds: const ['class_1', 'class_4'],
        assignedClassroomNames: const ['Little Explorers', 'Rainbow Toddlers'],
        employmentStatus: StaffEmploymentStatus.active,
        joiningDate: DateTime(2023, 8, 1),
        avatarEmoji: '👩‍🏫',
        yearsOfExperience: 3,
        bio: 'Dedicated assistant teacher focusing on arts, sensory messy play, and outdoor activities.',
        qualifications: const ['Certificate in Child Care Services'],
      ),
      AdminStaffModel(
        id: 'staff_5',
        staffDisplayId: 'STF-005',
        fullName: 'Dr. Sarah Jenkins',
        title: 'Dr.',
        jobRole: StaffJobRole.administrator,
        email: 'admin@smartnest.demo',
        phone: '+94 11 234 5678',
        assignedClassroomIds: const [
          'class_1',
          'class_2',
          'class_3',
          'class_4',
        ],
        assignedClassroomNames: const ['All Classrooms'],
        employmentStatus: StaffEmploymentStatus.active,
        joiningDate: DateTime(2018, 1, 1),
        avatarEmoji: '👩‍💼',
        yearsOfExperience: 14,
        bio: 'Preschool Director and Early Childhood Development Consultant.',
        qualifications: const [
          'Ph.D. in Early Childhood Education',
          'Accredited Inspector',
        ],
      ),
      AdminStaffModel(
        id: 'staff_6',
        staffDisplayId: 'STF-006',
        fullName: 'Kumari Perera',
        title: 'Nurse',
        jobRole: StaffJobRole.nurseryNurse,
        email: 'nurse.kumari@smartnest.lk',
        phone: '+94 77 901 2345',
        assignedClassroomIds: const [],
        assignedClassroomNames: const [],
        employmentStatus: StaffEmploymentStatus.active,
        joiningDate: DateTime(2022, 3, 1),
        avatarEmoji: '👩‍⚕️',
        yearsOfExperience: 9,
        bio: 'Registered pediatric nurse overseeing student health logs, allergy plans, and daily checkups.',
        qualifications: const [
          'Registered Pediatric Nurse (RPN)',
          'Emergency Triage Certified',
        ],
      ),
    ]);

    _students.clear();
    // Seed with existing students from mock teacher repository
    final teacherStudents = MockTeacherRepository.instance.allStudents;
    for (int i = 0; i < teacherStudents.length; i++) {
      final s = teacherStudents[i];
      final isClass2 = i % 5 == 0;
      final isClass3 = i % 4 == 0 && !isClass2;
      final assignedClassId = isClass2
          ? 'class_2'
          : isClass3
          ? 'class_3'
          : 'class_1';
      final assignedClassName = isClass2
          ? 'Tiny Sprouts'
          : isClass3
          ? 'Sunshine Room'
          : 'Little Explorers';

      _students.add(
        AdminStudentModel(
          id: s.id,
          studentDisplayId: 'SN-${(i + 1).toString().padLeft(3, '0')}',
          fullName: s.name,
          dateOfBirth: DateTime(2022, 1 + (i % 12), 10 + (i % 18)),
          gender: i % 2 == 0 ? 'Girl' : 'Boy',
          parentGuardianId: 'guardian_${(i % 10) + 1}',
          parentName: s.parentName.isNotEmpty
              ? s.parentName
              : 'Mr. & Mrs. Perera',
          parentPhone: s.emergencyContact.isNotEmpty
              ? s.emergencyContact
              : '+94 77 123 4567',
          parentEmail: 'parent${i + 1}@gmail.com',
          classroomId: assignedClassId,
          classroomName: assignedClassName,
          enrollmentDate: DateTime(
            2025,
            1,
            10,
          ).subtract(Duration(days: i * 15)),
          status: i == 22
              ? StudentEnrollmentStatus.pending
              : StudentEnrollmentStatus.active,
          emergencyContact: s.emergencyContact.isNotEmpty
              ? s.emergencyContact
              : '+94 77 123 4567',
          bloodGroup: s.bloodGroup.isNotEmpty ? s.bloodGroup : 'O+',
          allergiesDietary: s.allergies,
          avatarEmoji: s.avatarEmoji.isNotEmpty
              ? s.avatarEmoji
              : (i % 2 == 0 ? '👧' : '👦'),
          notes: i % 3 == 0 ? 'Requires afternoon nap by 12:30 PM' : '',
        ),
      );
    }

    // Seed fees from MockParentRepository & additional invoices
    _fees.clear();
    final parentInvoices = MockParentRepository.instance.feeInvoices;
    for (final inv in parentInvoices) {
      final student = _students.firstWhere(
        (s) => s.id == inv.childId,
        orElse: () => _students.first,
      );

      _fees.add(
        AdminFeeModel(
          id: inv.id,
          invoiceNumber: inv.invoiceNumber,
          studentId: student.id,
          studentName: student.fullName,
          classroomId: student.classroomId,
          classroomName: student.classroomName,
          feeType: inv.title.toLowerCase().contains('excursion')
              ? AdminFeeType.activity
              : AdminFeeType.tuition,
          title: inv.title,
          billingPeriod: inv.term,
          amount: inv.amount,
          paidAmount: inv.paidAmount,
          dueDate: inv.dueDate,
          paidDate: inv.paidDate,
          status: inv.status,
          paymentMethod: inv.paymentMethod,
          notes: inv.notes,
          transactions: inv.paidAmount > 0
              ? [
                  AdminFeeTransaction(
                    id: 'txn_${inv.id}',
                    amount: inv.paidAmount,
                    date: inv.paidDate ?? DateTime.now(),
                    paymentMethod: inv.paymentMethod,
                    referenceNumber:
                        'TXN-${inv.invoiceNumber.replaceAll("SN-", "")}',
                  ),
                ]
              : const [],
        ),
      );
    }

    // Add extra fee records for comprehensive billing demo
    if (_fees.length < 10 && _students.length >= 8) {
      _fees.addAll([
        AdminFeeModel(
          id: 'inv_admin_5',
          invoiceNumber: 'SN-2026-INV-1105',
          studentId: _students[2].id,
          studentName: _students[2].fullName,
          classroomId: _students[2].classroomId,
          classroomName: _students[2].classroomName,
          feeType: AdminFeeType.tuition,
          title: 'November 2026 Preschool Term Fee',
          billingPeriod: 'Term 4 (November 2026)',
          amount: 25000.0,
          paidAmount: 25000.0,
          dueDate: DateTime(2026, 11, 5),
          paidDate: DateTime(2026, 11, 2),
          status: PaymentStatus.paid,
          paymentMethod: 'Credit Card',
          notes: 'Paid in full on Nov 2 via online portal.',
        ),
        AdminFeeModel(
          id: 'inv_admin_6',
          invoiceNumber: 'SN-2026-INV-1106',
          studentId: _students[3].id,
          studentName: _students[3].fullName,
          classroomId: _students[3].classroomId,
          classroomName: _students[3].classroomName,
          feeType: AdminFeeType.tuition,
          title: 'November 2026 Preschool Term Fee',
          billingPeriod: 'Term 4 (November 2026)',
          amount: 25000.0,
          paidAmount: 10000.0,
          dueDate: DateTime(2026, 11, 5),
          status: PaymentStatus.partiallyPaid,
          paymentMethod: 'Bank Transfer',
          notes: 'First installment received. Balance Rs. 15,000 pending.',
        ),
        AdminFeeModel(
          id: 'inv_admin_7',
          invoiceNumber: 'SN-2026-INV-1007',
          studentId: _students[4].id,
          studentName: _students[4].fullName,
          classroomId: _students[4].classroomId,
          classroomName: _students[4].classroomName,
          feeType: AdminFeeType.tuition,
          title: 'October 2026 Preschool Term Fee',
          billingPeriod: 'Term 4 (October 2026)',
          amount: 25000.0,
          paidAmount: 0.0,
          dueDate: DateTime(2026, 10, 5),
          status: PaymentStatus.overdue,
          paymentMethod: 'Cash',
          notes: 'Overdue notice sent on Oct 10.',
        ),
        AdminFeeModel(
          id: 'inv_admin_8',
          invoiceNumber: 'SN-2026-ACT-1108',
          studentId: _students[5].id,
          studentName: _students[5].fullName,
          classroomId: _students[5].classroomId,
          classroomName: _students[5].classroomName,
          feeType: AdminFeeType.meals,
          title: 'Term 4 Nutritious Hot Lunch Program',
          billingPeriod: 'Term 4 (Nov - Dec 2026)',
          amount: 12000.0,
          paidAmount: 12000.0,
          dueDate: DateTime(2026, 11, 1),
          paidDate: DateTime(2026, 10, 28),
          status: PaymentStatus.paid,
          paymentMethod: 'Digital Wallet',
          notes: 'Special allergen-free meal plan included.',
        ),
      ]);
    }

    // Reconstruct opening transactions for legacy demonstration invoices.
    for (var i = 0; i < _fees.length; i++) {
      final fee = _fees[i];
      _fees[i] = fee.copyWith(
        transactions: List.unmodifiable(
          fee.transactions.isEmpty && fee.paidAmount > 0
              ? [
                  AdminFeeTransaction(
                    id: 'opening_${fee.id}',
                    amount: fee.paidAmount,
                    date: fee.paidDate ?? fee.dueDate,
                    paymentMethod: fee.paymentMethod,
                    referenceNumber: 'OPEN-${fee.invoiceNumber}',
                    note: 'Opening demonstration payment',
                  ),
                ]
              : fee.transactions,
        ),
      );
    }
    _auditLogs.clear();
    _logAction('Demonstration session initialized', 'Nursery', nursery.name);
  }

  // --- REFERENTIAL INTEGRITY HELPER CHECKS ---

  /// Validates classroom exists and returns it, or null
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

  String? _validateStudentRecord(
    AdminStudentModel student, {
    bool editing = false,
  }) {
    if (student.id.trim().isEmpty ||
        student.studentDisplayId.trim().isEmpty ||
        student.fullName.trim().isEmpty ||
        student.parentGuardianId.trim().isEmpty) {
      return 'Student ID, name and guardian ID are required.';
    }
    if (_students.any(
      (s) =>
          (!editing || s.id != student.id) &&
          (s.id == student.id ||
              s.studentDisplayId.toLowerCase() ==
                  student.studentDisplayId.toLowerCase()),
    )) {
      return 'Student ID already exists.';
    }
    final classroom = getClassroomById(student.classroomId);
    if (classroom == null) {
      if (editing &&
          student.classroomId.isEmpty &&
          student.status != StudentEnrollmentStatus.active)
        return null;
      return 'Select a valid classroom.';
    }
    if (student.status == StudentEnrollmentStatus.active &&
        classroom.status != ClassroomStatus.active) {
      return 'Active students need an active classroom.';
    }
    if (student.status == StudentEnrollmentStatus.active &&
        _students
                .where(
                  (s) =>
                      s.id != student.id &&
                      s.classroomId == student.classroomId &&
                      s.status == StudentEnrollmentStatus.active,
                )
                .length >=
            classroom.capacity) {
      return 'Classroom is already at full capacity.';
    }
    return null;
  }

  /// Add a new student with referential integrity checks
  String? addStudent(AdminStudentModel student) {
    final validation = _validateStudentRecord(student);
    if (validation != null) return validation;
    final classroom = getClassroomById(student.classroomId);
    if (classroom == null) {
      return 'Invalid classroom selected. Classroom does not exist.';
    }

    final currentEnrolled = getStudentCountInClassroom(student.classroomId);
    if (currentEnrolled >= classroom.capacity) {
      return 'Classroom "${classroom.name}" is already at full capacity (${classroom.capacity} students). Cannot enroll without expanding capacity.';
    }

    _students.insert(0, student);
    _logAction('Registered Student', 'Student', student.fullName);
    notifyListeners();
    return null; // Success
  }

  /// Update student details
  String? updateStudent(AdminStudentModel student) {
    final validation = _validateStudentRecord(student, editing: true);
    if (validation != null) return validation;
    final index = _students.indexWhere((s) => s.id == student.id);
    if (index == -1) return 'Student not found.';

    final old = _students[index];
    // If classroom changed, check capacity in new classroom
    if (old.classroomId != student.classroomId) {
      final newClass = getClassroomById(student.classroomId);
      if (newClass == null) return 'Selected target classroom does not exist.';
      final enrolledInNew = getStudentCountInClassroom(student.classroomId);
      if (enrolledInNew >= newClass.capacity) {
        return 'Cannot transfer to "${newClass.name}": Room is at full capacity (${newClass.capacity}).';
      }
    }

    _students[index] = student;
    _logAction('Updated Student Details', 'Student', student.fullName);
    notifyListeners();
    return null;
  }

  /// Delete student safely with referential integrity checks
  String? deleteStudent(String studentId, {bool archiveIfHasHistory = true}) {
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index == -1) return 'Student not found.';

    final student = _students[index];
    final activeInvoices = _fees
        .where((f) => f.studentId == studentId)
        .toList();

    if (activeInvoices.isNotEmpty) {
      if (archiveIfHasHistory) {
        _students[index] = student.copyWith(
          status: StudentEnrollmentStatus.inactive,
        );
        _logAction(
          'Archived Student (Outstanding Balances)',
          'Student',
          student.fullName,
        );
        notifyListeners();
        return null;
      } else {
        return 'Cannot permanently remove "${student.fullName}": Student has ${activeInvoices.length} outstanding invoice or historical invoice record(s). Archive the record instead.';
      }
    }

    _students.removeAt(index);

    _logAction('Removed Student', 'Student', student.fullName);
    notifyListeners();
    return null;
  }

  /// Toggle archive/active status
  String? toggleStudentStatus(String studentId) {
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index == -1) return 'Student not found.';
    final current = _students[index];
    final newStatus = current.status == StudentEnrollmentStatus.active
        ? StudentEnrollmentStatus.inactive
        : StudentEnrollmentStatus.active;
    final validation = _validateStudentRecord(
      current.copyWith(status: newStatus),
      editing: true,
    );
    if (validation != null) return validation;
    _students[index] = current.copyWith(status: newStatus);
    _logAction(
      'Changed Status to ${newStatus.label}',
      'Student',
      current.fullName,
    );
    notifyListeners();
    return null;
  }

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
  String? addStaff(AdminStaffModel newStaff) {
    if (_staff.any(
      (s) =>
          s.id == newStaff.id ||
          s.staffDisplayId.toLowerCase() ==
              newStaff.staffDisplayId.toLowerCase(),
    ))
      return 'Staff ID already exists.';
    if (newStaff.assignedClassroomIds.any((id) => getClassroomById(id) == null))
      return 'Select valid classrooms.';
    final duplicate = _staff.any(
      (s) => s.email.toLowerCase() == newStaff.email.toLowerCase(),
    );
    if (duplicate) {
      return 'Staff member with email "${newStaff.email}" already exists.';
    }

    _staff.insert(0, newStaff);
    _logAction(
      'Added Staff Member',
      'Staff',
      '${newStaff.title} ${newStaff.fullName}',
    );
    notifyListeners();
    return null;
  }

  /// Update staff member
  String? updateStaff(AdminStaffModel updatedStaff) {
    if (_staff.any(
      (s) =>
          s.id != updatedStaff.id &&
          s.staffDisplayId.toLowerCase() ==
              updatedStaff.staffDisplayId.toLowerCase(),
    ))
      return 'Staff ID already exists.';
    if (updatedStaff.assignedClassroomIds.any(
      (id) => getClassroomById(id) == null,
    ))
      return 'Select valid classrooms.';
    final index = _staff.indexWhere((s) => s.id == updatedStaff.id);
    if (index == -1) return 'Staff member not found.';

    // Check duplicate email for another staff
    final duplicate = _staff.any(
      (s) =>
          s.id != updatedStaff.id &&
          s.email.toLowerCase() == updatedStaff.email.toLowerCase(),
    );
    if (duplicate) {
      return 'Another staff member is already registered with email "${updatedStaff.email}".';
    }

    _staff[index] = updatedStaff;

    // Update classroom teacher names if lead teacher updated
    for (int i = 0; i < _classrooms.length; i++) {
      if (_classrooms[i].leadTeacherId == updatedStaff.id) {
        _classrooms[i] = _classrooms[i].copyWith(
          leadTeacherName: '${updatedStaff.title} ${updatedStaff.fullName}',
        );
      }
    }

    _logAction('Updated Staff Profile', 'Staff', updatedStaff.fullName);
    notifyListeners();
    return null;
  }

  /// Delete staff member with referential integrity check
  String? deleteStaff(String staffId, {bool archiveInstead = true}) {
    final index = _staff.indexWhere((s) => s.id == staffId);
    if (index == -1) return 'Staff member not found.';

    final stf = _staff[index];
    final activeLedClassrooms = _classrooms
        .where(
          (c) =>
              c.leadTeacherId == staffId ||
              c.assignedTeacherIds.contains(staffId) ||
              stf.assignedClassroomIds.contains(c.id),
        )
        .toList();

    if (activeLedClassrooms.isNotEmpty) {
      if (archiveInstead) {
        _staff[index] = stf.copyWith(
          employmentStatus: StaffEmploymentStatus.inactive,
        );
        _logAction(
          'Deactivated Staff (Lead Teacher in Active Rooms)',
          'Staff',
          stf.fullName,
        );
        notifyListeners();
        return null;
      }
      return 'Cannot permanently remove "${stf.fullName}": Assigned as Lead Teacher in "${activeLedClassrooms.first.name}". Reassign the lead teacher first.';
    }

    _staff.removeAt(index);
    _logAction('Removed Staff Member', 'Staff', stf.fullName);
    notifyListeners();
    return null;
  }

  /// Assign or reassign classrooms to a staff member
  String? assignStaffClassrooms(
    String staffId,
    List<String> classroomIds, {
    String? primaryClassroomId,
  }) {
    final index = _staff.indexWhere((s) => s.id == staffId);
    if (index == -1) return 'Staff member not found.';

    final stf = _staff[index];
    final uniqueIds = <String>[];
    if (primaryClassroomId != null &&
        primaryClassroomId.isNotEmpty &&
        classroomIds.contains(primaryClassroomId)) {
      uniqueIds.add(primaryClassroomId);
    }
    for (final cid in classroomIds) {
      if (!uniqueIds.contains(cid)) uniqueIds.add(cid);
    }

    final classNames = uniqueIds
        .map((cid) => getClassroomById(cid)?.name)
        .whereType<String>()
        .toList();

    _staff[index] = stf.copyWith(
      assignedClassroomIds: uniqueIds,
      assignedClassroomNames: classNames,
    );

    // Update classroom relations
    for (int i = 0; i < _classrooms.length; i++) {
      final c = _classrooms[i];
      if (uniqueIds.contains(c.id)) {
        if (stf.jobRole == StaffJobRole.leadTeacher &&
            (c.id == primaryClassroomId || c.leadTeacherId.isEmpty)) {
          _classrooms[i] = c.copyWith(
            leadTeacherId: stf.id,
            leadTeacherName: '${stf.title} ${stf.fullName}',
          );
        } else if (stf.jobRole.isAssistantRole) {
          _classrooms[i] = c.copyWith(
            assistantTeacherName: '${stf.title} ${stf.fullName}',
          );
        }
      } else {
        if (c.leadTeacherId == stf.id) {
          _classrooms[i] = c.copyWith(
            leadTeacherId: '',
            leadTeacherName: 'Unassigned',
          );
        }
      }
    }

    _logAction('Updated Classroom Assignments', 'Staff', stf.fullName);
    notifyListeners();
    return null;
  }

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
  String? addClassroom(AdminClassroomModel newClass) {
    if (_classrooms.any((c) => c.id == newClass.id))
      return 'Classroom ID already exists.';
    if ([
      ...newClass.assignedTeacherIds,
      if (newClass.leadTeacherId.isNotEmpty) newClass.leadTeacherId,
    ].any((id) => getStaffById(id) == null))
      return 'Assigned teachers must exist.';
    final duplicate = _classrooms.any(
      (c) =>
          c.name.toLowerCase() == newClass.name.toLowerCase() ||
          c.roomNumber.toLowerCase() == newClass.roomNumber.toLowerCase(),
    );
    if (duplicate) {
      return 'A classroom with this name or room number already exists.';
    }

    if (newClass.capacity <= 0) {
      return 'Classroom capacity must be greater than zero.';
    }

    _classrooms.add(newClass);
    _logAction('Created Classroom', 'Classroom', newClass.name);
    notifyListeners();
    return null;
  }

  /// Update classroom with referential integrity checks
  String? updateClassroom(AdminClassroomModel updatedClass) {
    if (updatedClass.capacity <= 0)
      return 'Classroom capacity must be greater than zero.';
    if (_classrooms.any(
      (c) =>
          c.id != updatedClass.id &&
          (c.name.toLowerCase() == updatedClass.name.toLowerCase() ||
              c.roomNumber.toLowerCase() ==
                  updatedClass.roomNumber.toLowerCase()),
    ))
      return 'Classroom name or room number already exists.';
    if ([
      ...updatedClass.assignedTeacherIds,
      if (updatedClass.leadTeacherId.isNotEmpty) updatedClass.leadTeacherId,
    ].any((id) => getStaffById(id) == null))
      return 'Assigned teachers must exist.';
    final index = _classrooms.indexWhere((c) => c.id == updatedClass.id);
    if (index == -1) return 'Classroom not found.';

    final currentEnrolled = getStudentCountInClassroom(updatedClass.id);
    if (updatedClass.capacity < currentEnrolled) {
      return 'Capacity (${updatedClass.capacity}) cannot be lower than current enrollment ($currentEnrolled students).';
    }

    final oldClass = _classrooms[index];
    _classrooms[index] = updatedClass;

    // Update students in this classroom if classroom name changed
    for (int i = 0; i < _students.length; i++) {
      if (_students[i].classroomId == updatedClass.id) {
        _students[i] = _students[i].copyWith(classroomName: updatedClass.name);
      }
    }

    // Sync teacher assignments if lead teacher changed
    if (oldClass.leadTeacherId != updatedClass.leadTeacherId) {
      // Remove room from old lead teacher if any
      if (oldClass.leadTeacherId.isNotEmpty) {
        final oldStaffIndex = _staff.indexWhere(
          (s) => s.id == oldClass.leadTeacherId,
        );
        if (oldStaffIndex != -1) {
          final oldStaff = _staff[oldStaffIndex];
          final updatedClassIds = oldStaff.assignedClassroomIds
              .where((cid) => cid != updatedClass.id)
              .toList();
          final updatedClassNames = updatedClassIds
              .map((cid) => getClassroomById(cid)?.name)
              .whereType<String>()
              .toList();
          _staff[oldStaffIndex] = oldStaff.copyWith(
            assignedClassroomIds: updatedClassIds,
            assignedClassroomNames: updatedClassNames,
          );
        }
      }

      // Add room to new lead teacher if any
      if (updatedClass.leadTeacherId.isNotEmpty) {
        final newStaffIndex = _staff.indexWhere(
          (s) => s.id == updatedClass.leadTeacherId,
        );
        if (newStaffIndex != -1) {
          final newStaff = _staff[newStaffIndex];
          final updatedClassIds = List<String>.from(
            newStaff.assignedClassroomIds,
          );
          if (!updatedClassIds.contains(updatedClass.id)) {
            updatedClassIds.add(updatedClass.id);
          }
          final updatedClassNames = updatedClassIds
              .map((cid) => getClassroomById(cid)?.name)
              .whereType<String>()
              .toList();
          _staff[newStaffIndex] = newStaff.copyWith(
            assignedClassroomIds: updatedClassIds,
            assignedClassroomNames: updatedClassNames,
          );
        }
      }
    }

    _logAction('Updated Classroom', 'Classroom', updatedClass.name);
    notifyListeners();
    return null;
  }

  /// Assign or change lead teacher for a classroom
  String? assignLeadTeacherToClassroom(
    String classroomId,
    String? teacherStaffId,
  ) {
    final index = _classrooms.indexWhere((c) => c.id == classroomId);
    if (index == -1) return 'Classroom not found.';
    final current = _classrooms[index];

    if (teacherStaffId == null ||
        teacherStaffId.isEmpty ||
        teacherStaffId == 'unassigned') {
      return updateClassroom(
        current.copyWith(leadTeacherId: '', leadTeacherName: 'Unassigned'),
      );
    }

    final staff = getStaffById(teacherStaffId);
    if (staff == null) return 'Selected teacher not found.';

    return updateClassroom(
      current.copyWith(
        leadTeacherId: staff.id,
        leadTeacherName: '${staff.title} ${staff.fullName}',
      ),
    );
  }

  /// Transfer student between classrooms with capacity verification
  String? transferStudent(String studentId, String targetClassroomId) {
    final studentIndex = _students.indexWhere((s) => s.id == studentId);
    if (studentIndex == -1) return 'Student not found.';
    final student = _students[studentIndex];

    if (student.classroomId == targetClassroomId) {
      return 'Student is already enrolled in this classroom.';
    }

    final targetClass = getClassroomById(targetClassroomId);
    if (targetClass == null) return 'Target classroom not found.';
    if (targetClass.status != ClassroomStatus.active) {
      return 'Target classroom "${targetClass.name}" is currently inactive.';
    }

    final enrolledInTarget = getStudentCountInClassroom(targetClassroomId);
    if (enrolledInTarget >= targetClass.capacity) {
      return 'Cannot transfer to "${targetClass.name}": Room is at full capacity (${targetClass.capacity} places).';
    }

    final oldRoomName = student.classroomName;
    _students[studentIndex] = student.copyWith(
      classroomId: targetClass.id,
      classroomName: targetClass.name,
    );

    _logAction(
      'Transferred Student',
      'Classroom',
      '${student.fullName}: $oldRoomName -> ${targetClass.name}',
    );
    notifyListeners();
    return null;
  }

  /// Assign student to classroom
  String? assignStudentToClassroom(String studentId, String classroomId) {
    return transferStudent(studentId, classroomId);
  }

  /// Remove student from classroom
  String? removeStudentFromClassroom(String studentId) {
    final studentIndex = _students.indexWhere((s) => s.id == studentId);
    if (studentIndex == -1) return 'Student not found.';
    final student = _students[studentIndex];
    final oldRoomName = student.classroomName;

    _students[studentIndex] = student.copyWith(
      classroomId: '',
      classroomName: 'Unassigned',
    );

    _logAction(
      'Unassigned Student from Room',
      'Classroom',
      '${student.fullName} (was in $oldRoomName)',
    );
    notifyListeners();
    return null;
  }

  /// Toggle classroom active / archived status
  void toggleClassroomStatus(String classroomId) {
    final index = _classrooms.indexWhere((c) => c.id == classroomId);
    if (index == -1) return;
    final current = _classrooms[index];
    final newStatus = current.status == ClassroomStatus.active
        ? ClassroomStatus.archived
        : ClassroomStatus.active;
    _classrooms[index] = current.copyWith(status: newStatus);
    _logAction(
      'Changed Classroom Status to ${newStatus.label}',
      'Classroom',
      current.name,
    );
    notifyListeners();
  }

  /// Delete classroom with strict referential integrity check
  String? deleteClassroom(String classroomId) {
    final index = _classrooms.indexWhere((c) => c.id == classroomId);
    if (index == -1) return 'Classroom not found.';

    final cls = _classrooms[index];
    final enrolled = getStudentCountInClassroom(classroomId);

    if (_students.any((s) => s.classroomId == classroomId) ||
        _staff.any((s) => s.assignedClassroomIds.contains(classroomId)) ||
        cls.assignedTeacherIds.isNotEmpty ||
        cls.leadTeacherId.isNotEmpty) {
      return 'Cannot delete classroom "${cls.name}": $enrolled student(s) currently assigned. Please reassign students to another classroom first.';
    }

    _classrooms.removeAt(index);
    _logAction('Deleted Classroom', 'Classroom', cls.name);
    notifyListeners();
    return null;
  }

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
  String nextFinancialId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${++_financialSequence}';

  AdminFeeModel? getFeeById(String id) {
    for (final fee in _fees) {
      if (fee.id == id) return fee;
    }
    return null;
  }

  String? _validateInvoice(AdminFeeModel fee, {AdminFeeModel? original}) {
    final student = getStudentById(fee.studentId);
    if (student == null) {
      return 'Invalid student ID. Student not found in directory.';
    }
    if ((original == null || original.studentId != fee.studentId) &&
        student.status != StudentEnrollmentStatus.active) {
      return 'Only active students can receive new invoices.';
    }
    if (fee.id.trim().isEmpty ||
        fee.invoiceNumber.trim().isEmpty ||
        fee.title.trim().isEmpty ||
        fee.billingPeriod.trim().isEmpty) {
      return 'Invoice reference, description and billing period are required.';
    }
    if (_fees.any(
      (f) =>
          f.id != original?.id &&
          (f.id == fee.id ||
              f.invoiceNumber.toLowerCase() == fee.invoiceNumber.toLowerCase()),
    )) {
      return 'Invoice ID or reference already exists.';
    }
    bool money(double value) =>
        value.isFinite &&
        value >= 0 &&
        (value * 100 - (value * 100).round()).abs() < 0.00001;
    if (!money(fee.amount) || fee.amount <= 0 || !money(fee.discount)) {
      return 'Fee amount must be greater than zero, with at most two decimal places.';
    }
    if (fee.lineItems.any(
      (item) =>
          item.title.trim().isEmpty ||
          !money(item.amount) ||
          item.amount <= 0 ||
          item.isDiscount,
    )) {
      return 'Line items need a description and positive amount.';
    }
    if (fee.discount >= fee.subtotal ||
        ((fee.subtotal - fee.discount) * 100).round() !=
            (fee.amount * 100).round()) {
      return 'Invoice total must equal line items less the discount.';
    }
    if (!money(fee.paidAmount) || fee.paidAmount > fee.amount) {
      return 'Total cannot be less than payments already recorded.';
    }
    if (original != null) {
      if (original.isVoided) return 'Voided invoices cannot be edited.';
      if (fee.invoiceNumber != original.invoiceNumber ||
          fee.isVoided != original.isVoided ||
          fee.paidAmount != original.paidAmount ||
          fee.transactions.length != original.transactions.length ||
          !List.generate(
            fee.transactions.length,
            (i) => identical(fee.transactions[i], original.transactions[i]),
          ).every((same) => same)) {
        return 'Payment history and invoice reference cannot be altered. Use Record Payment.';
      }
      if (original.paidAmount > 0 &&
          (fee.studentId != original.studentId ||
              fee.amount != original.amount ||
              fee.discount != original.discount ||
              fee.billingPeriod != original.billingPeriod ||
              fee.feeType != original.feeType ||
              fee.lineItems.length != original.lineItems.length ||
              !List.generate(
                fee.lineItems.length,
                (i) =>
                    fee.lineItems[i].title == original.lineItems[i].title &&
                    fee.lineItems[i].amount == original.lineItems[i].amount,
              ).every((same) => same))) {
        return 'Invoices with payments allow only description, notes and due-date edits. Create a separate adjustment invoice.';
      }
    } else if (fee.paidAmount != 0 ||
        fee.transactions.isNotEmpty ||
        fee.isVoided) {
      return 'Create an unpaid invoice, then use Record Payment.';
    }
    return null;
  }

  AdminFeeModel _freezeFee(AdminFeeModel fee) => fee.copyWith(
    transactions: List.unmodifiable(fee.transactions),
    lineItems: List.unmodifiable(fee.lineItems),
  );

  String? addFee(AdminFeeModel fee) {
    final error = _validateInvoice(fee);
    if (error != null) return error;
    _fees.insert(0, _freezeFee(fee));
    _logAction('Created Fee Invoice', 'Finance', fee.invoiceNumber);
    notifyListeners();
    return null;
  }

  String? updateFee(AdminFeeModel updatedFee) {
    final index = _fees.indexWhere((f) => f.id == updatedFee.id);
    if (index == -1) return 'Fee invoice not found.';
    final error = _validateInvoice(updatedFee, original: _fees[index]);
    if (error != null) return error;
    _fees[index] = _freezeFee(updatedFee);
    _logAction('Updated Invoice', 'Finance', updatedFee.invoiceNumber);
    notifyListeners();
    return null;
  }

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
  }) {
    final index = _fees.indexWhere((f) => f.id == feeId);
    if (index == -1) return 'Fee invoice not found.';
    final fee = _fees[index];
    if (fee.isVoided) return 'Cannot record payments on a voided invoice.';
    if (!paymentAmount.isFinite ||
        paymentAmount <= 0 ||
        (paymentAmount * 100 - (paymentAmount * 100).round()).abs() > 0.00001) {
      return 'Payment must be positive with at most two decimal places.';
    }
    if ((paymentAmount * 100).round() > (fee.outstandingAmount * 100).round()) {
      return 'Payment exceeds outstanding balance (${fee.outstandingAmount}).';
    }
    if (!paymentMethods.contains(paymentMethod)) {
      return 'Select a supported payment method.';
    }
    final date = paymentDate ?? DateTime.now();
    final now = DateTime.now();
    if (DateTime(
          date.year,
          date.month,
          date.day,
        ).isAfter(DateTime(now.year, now.month, now.day)) ||
        date.year < 2000) {
      return 'Payment date must be between 2000 and today.';
    }
    final transaction = AdminFeeTransaction(
      id: nextFinancialId('txn'),
      amount: paymentAmount,
      date: date,
      paymentMethod: paymentMethod,
      referenceNumber: referenceNumber.trim(),
      note: notes.trim(),
    );
    final transactions = [...fee.transactions, transaction];
    final paid =
        transactions.fold<int>(0, (sum, t) => sum + (t.amount * 100).round()) /
        100;
    _fees[index] = _freezeFee(
      fee.copyWith(
        paidAmount: paid,
        transactions: transactions,
        paymentMethod: paymentMethod,
        paidDate: paid == fee.amount ? date : null,
      ),
    );
    _logAction('Recorded Mock Payment', 'Finance', fee.invoiceNumber);
    notifyListeners();
    return null;
  }

  /// Void cancels the remaining charge; received money stays in the ledger.
  /// No refund is implied or processed by this demonstration workflow.
  String? voidFee(String feeId, String reason) {
    final index = _fees.indexWhere((f) => f.id == feeId);
    if (index == -1) return 'Invoice not found.';
    if (_fees[index].isVoided) return 'Invoice is already voided.';
    if (reason.trim().isEmpty) return 'A reason for voiding is required.';
    _fees[index] = _fees[index].copyWith(
      isVoided: true,
      voidReason: reason.trim(),
    );
    _logAction('Voided Invoice', 'Finance', _fees[index].invoiceNumber);
    notifyListeners();
    return null;
  }

  String? deleteFee(String feeId) {
    final index = _fees.indexWhere((f) => f.id == feeId);
    if (index == -1) return 'Invoice not found.';
    final fee = _fees[index];
    if (fee.paidAmount > 0 || fee.transactions.isNotEmpty) {
      return 'Cannot delete invoice with recorded payments. Void it to preserve history.';
    }
    _fees.removeAt(index);
    _logAction('Deleted Unpaid Invoice', 'Finance', fee.invoiceNumber);
    notifyListeners();
    return null;
  }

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
    (sum, c) =>
        sum +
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

  double get totalBilledAmount =>
      _fees.fold(0.0, (sum, f) => sum + (f.isVoided ? f.paidAmount : f.amount));
  double get totalOverdueAmount => _fees
      .where((f) => f.isOverdue)
      .fold(0.0, (sum, f) => sum + f.outstandingAmount);
  int get pendingInvoicesCount =>
      _fees.where((f) => !f.isVoided && f.outstandingAmount > 0).length;

  double get totalCollectedAmount =>
      _fees.fold(0.0, (sum, f) => sum + f.paidAmount);
  double get totalOutstandingAmount =>
      _fees.fold(0.0, (sum, f) => sum + f.outstandingAmount);
  int get overdueInvoicesCount => _fees.where((f) => f.isOverdue).length;

  double get collectionRatePercentage {
    if (totalBilledAmount == 0.0) return 100.0;
    return (totalCollectedAmount / totalBilledAmount) * 100.0;
  }

  double get averageDailyAttendancePercentage => 94.6;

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
      .fold(0.0, (sum, f) => sum + f.outstandingAmount);

  String get staffToChildRatio {
    final activeStaff = activeStaffCount;
    final activeKids = activeStudentsCount;
    if (activeStaff == 0) return 'N/A';
    final ratio = (activeKids / activeStaff).toStringAsFixed(1);
    return '1 : $ratio';
  }

  // --- DETERMINISTIC SIMULATED AI INSIGHTS ---

  List<AdminAiInsight> getAiInsights() => [
    AdminAiInsight(
      id: 'ai_1',
      category: 'Simulated capacity insight',
      title:
          '${overallOccupancyPercentage.toStringAsFixed(1)}% classroom occupancy',
      summary:
          '$availableClassroomPlaces places remain across active classrooms. Review room-level capacity before enrollment.',
      recommendedAction: 'Review classroom records',
      confidenceScore: 1,
      urgency: 'Informative',
    ),
    AdminAiInsight(
      id: 'ai_2',
      category: 'Simulated fee insight',
      title: '$overdueInvoicesCount overdue invoices',
      summary:
          'LKR ${totalOverdueAmount.toStringAsFixed(2)} is overdue. Current recorded collection rate is ${collectionRatePercentage.toStringAsFixed(1)}%.',
      recommendedAction: 'Review Fee Management',
      confidenceScore: 1,
      urgency: overdueInvoicesCount > 0 ? 'High' : 'Informative',
    ),
    AdminAiInsight(
      id: 'ai_3',
      category: 'Simulated staff insight',
      title: '$unassignedTeachersCount active teachers without classrooms',
      summary:
          'Current staff-to-child ratio is $staffToChildRatio. This descriptive figure does not certify regulatory compliance.',
      recommendedAction: 'Review staff assignments',
      confidenceScore: 1,
      urgency: 'Informative',
    ),
  ];

  // --- DYNAMIC IMPORTANT ADMINISTRATIVE ALERTS ---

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

  void _logAction(String action, String targetType, String targetName) {
    _auditLogs.insert(
      0,
      AdminAuditLog(
        id: 'log_${DateTime.now().millisecondsSinceEpoch}',
        action: action,
        targetType: targetType,
        targetName: targetName,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Reset to clean initial seed data (useful for test runs)
  void resetToDefaults() {
    _initializeSeedData();
    notifyListeners();
  }
}
