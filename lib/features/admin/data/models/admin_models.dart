import 'package:intl/intl.dart';

import '../../../../data/models/child_model.dart';
import '../../../../data/models/classroom_model.dart';
import '../../../../data/models/payment_model.dart';
import '../../../../data/models/teacher_model.dart';

// --- NURSERY PROFILE MODEL ---

class NurseryModel {
  final String id;
  final String name;
  final String tagline;
  final String address;
  final String phone;
  final String email;
  final String website;
  final String principalName;
  final String licenseNumber;
  final int establishedYear;

  const NurseryModel({
    required this.id,
    required this.name,
    required this.tagline,
    required this.address,
    required this.phone,
    required this.email,
    required this.website,
    required this.principalName,
    required this.licenseNumber,
    this.establishedYear = 2018,
  });

  NurseryModel copyWith({
    String? id,
    String? name,
    String? tagline,
    String? address,
    String? phone,
    String? email,
    String? website,
    String? principalName,
    String? licenseNumber,
    int? establishedYear,
  }) {
    return NurseryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      website: website ?? this.website,
      principalName: principalName ?? this.principalName,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      establishedYear: establishedYear ?? this.establishedYear,
    );
  }
}

// --- STUDENT MODEL & ENUMS ---

enum StudentEnrollmentStatus { active, pending, inactive }

extension StudentEnrollmentStatusExtension on StudentEnrollmentStatus {
  String get label {
    switch (this) {
      case StudentEnrollmentStatus.active:
        return 'Active';
      case StudentEnrollmentStatus.pending:
        return 'Pending';
      case StudentEnrollmentStatus.inactive:
        return 'Inactive / Archived';
    }
  }
}

class AdminStudentModel {
  final String id;
  final String studentDisplayId;
  final String fullName;
  final DateTime dateOfBirth;
  final String gender;
  final String parentGuardianId;
  final List<String> guardianUids;
  final String parentName;
  final String relationship;
  final String parentPhone;
  final String parentEmail;
  final String classroomId;
  final String classroomName;
  final DateTime enrollmentDate;
  final StudentEnrollmentStatus status;
  final bool isArchived;
  final String emergencyContact;
  final String secondaryEmergencyContact;
  final String bloodGroup;
  final List<String> allergiesDietary;
  final String avatarEmoji;
  final String emergencyNotes;
  final String notes;

  const AdminStudentModel({
    required this.id,
    required this.studentDisplayId,
    required this.fullName,
    required this.dateOfBirth,
    this.gender = 'Girl',
    required this.parentGuardianId,
    this.guardianUids = const [],
    required this.parentName,
    this.relationship = 'Mother',
    required this.parentPhone,
    this.parentEmail = '',
    required this.classroomId,
    required this.classroomName,
    required this.enrollmentDate,
    this.status = StudentEnrollmentStatus.active,
    this.isArchived = false,
    required this.emergencyContact,
    this.secondaryEmergencyContact = '',
    this.bloodGroup = 'A+',
    this.allergiesDietary = const [],
    this.avatarEmoji = '🧒',
    this.emergencyNotes = '',
    this.notes = '',
  });

  int get age {
    final now = DateTime.now();
    int computedAge = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      computedAge--;
    }
    return computedAge < 0 ? 0 : computedAge;
  }

  String get formattedDOB => DateFormat('MMM d, yyyy').format(dateOfBirth);
  String get formattedEnrollmentDate =>
      DateFormat('MMM d, yyyy').format(enrollmentDate);

  ChildModel toChildModel() {
    return ChildModel(
      id: id,
      name: fullName,
      age: age,
      birthDate: formattedDOB,
      className: classroomName,
      teacherName: '',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: avatarEmoji,
      bloodGroup: bloodGroup,
      allergies: allergiesDietary.isEmpty ? ['None'] : allergiesDietary,
      emergencyContact: emergencyContact,
      parentName: parentName,
      studentId: studentDisplayId,
      enrollmentDate: formattedEnrollmentDate,
    );
  }

  AdminStudentModel copyWith({
    String? id,
    String? studentDisplayId,
    String? fullName,
    DateTime? dateOfBirth,
    String? gender,
    String? parentGuardianId,
    List<String>? guardianUids,
    String? parentName,
    String? relationship,
    String? parentPhone,
    String? parentEmail,
    String? classroomId,
    String? classroomName,
    DateTime? enrollmentDate,
    StudentEnrollmentStatus? status,
    bool? isArchived,
    String? emergencyContact,
    String? secondaryEmergencyContact,
    String? bloodGroup,
    List<String>? allergiesDietary,
    String? avatarEmoji,
    String? emergencyNotes,
    String? notes,
  }) {
    return AdminStudentModel(
      id: id ?? this.id,
      studentDisplayId: studentDisplayId ?? this.studentDisplayId,
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      parentGuardianId: parentGuardianId ?? this.parentGuardianId,
      guardianUids: guardianUids ?? this.guardianUids,
      parentName: parentName ?? this.parentName,
      relationship: relationship ?? this.relationship,
      parentPhone: parentPhone ?? this.parentPhone,
      parentEmail: parentEmail ?? this.parentEmail,
      classroomId: classroomId ?? this.classroomId,
      classroomName: classroomName ?? this.classroomName,
      enrollmentDate: enrollmentDate ?? this.enrollmentDate,
      status: status ?? this.status,
      isArchived: isArchived ?? this.isArchived,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      secondaryEmergencyContact:
          secondaryEmergencyContact ?? this.secondaryEmergencyContact,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergiesDietary: allergiesDietary ?? this.allergiesDietary,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      emergencyNotes: emergencyNotes ?? this.emergencyNotes,
      notes: notes ?? this.notes,
    );
  }
}

// --- STAFF / TEACHER MODEL & ENUMS ---

enum StaffJobRole {
  leadTeacher,
  nurseryTeacher,
  assistantTeacher,
  classroomAssistant,
  nurseryCoordinator,
  supportStaff,
  earlyYearsEducator,
  nurseryNurse,
  administrator,
  specialNeedsAide,
}

extension StaffJobRoleExtension on StaffJobRole {
  String get label {
    switch (this) {
      case StaffJobRole.leadTeacher:
        return 'Lead Teacher';
      case StaffJobRole.nurseryTeacher:
        return 'Nursery Teacher';
      case StaffJobRole.assistantTeacher:
        return 'Assistant Teacher';
      case StaffJobRole.classroomAssistant:
        return 'Classroom Assistant';
      case StaffJobRole.nurseryCoordinator:
        return 'Nursery Coordinator';
      case StaffJobRole.supportStaff:
        return 'Support Staff';
      case StaffJobRole.earlyYearsEducator:
        return 'Early Years Educator';
      case StaffJobRole.nurseryNurse:
        return 'Nursery Nurse';
      case StaffJobRole.administrator:
        return 'Administrator';
      case StaffJobRole.specialNeedsAide:
        return 'Special Needs Aide';
    }
  }

  bool get isTeacherRole =>
      this == StaffJobRole.leadTeacher ||
      this == StaffJobRole.nurseryTeacher ||
      this == StaffJobRole.assistantTeacher ||
      this == StaffJobRole.classroomAssistant ||
      this == StaffJobRole.earlyYearsEducator;

  bool get isAssistantRole =>
      this == StaffJobRole.assistantTeacher ||
      this == StaffJobRole.classroomAssistant;
}

enum StaffEmploymentStatus { active, onLeave, inactive }

extension StaffEmploymentStatusExtension on StaffEmploymentStatus {
  String get label {
    switch (this) {
      case StaffEmploymentStatus.active:
        return 'Active';
      case StaffEmploymentStatus.onLeave:
        return 'On Leave';
      case StaffEmploymentStatus.inactive:
        return 'Inactive';
    }
  }
}

class AdminStaffModel {
  final String id;
  final String staffDisplayId;
  final String? authUid;
  final String nurseryId;
  final String jobTitle;
  final bool provisioningPending;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String fullName;
  final String title;
  final StaffJobRole jobRole;
  final String email;
  final String phone;
  final List<String> assignedClassroomIds;
  final List<String> assignedClassroomNames;
  final StaffEmploymentStatus employmentStatus;
  final DateTime joiningDate;
  final String avatarEmoji;
  final int yearsOfExperience;
  final String bio;
  final List<String> qualifications;
  final String notes;

  const AdminStaffModel({
    required this.id,
    required this.staffDisplayId,
    this.authUid,
    this.nurseryId = '',
    this.jobTitle = '',
    this.provisioningPending = false,
    this.createdAt,
    this.updatedAt,
    required this.fullName,
    required this.title,
    required this.jobRole,
    required this.email,
    required this.phone,
    this.assignedClassroomIds = const [],
    this.assignedClassroomNames = const [],
    this.employmentStatus = StaffEmploymentStatus.active,
    required this.joiningDate,
    this.avatarEmoji = '👩‍🏫',
    this.yearsOfExperience = 5,
    this.bio = '',
    this.qualifications = const [],
    this.notes = '',
  });

  String get primaryClassroomId =>
      assignedClassroomIds.isNotEmpty ? assignedClassroomIds.first : '';
  String get primaryClassroomName => assignedClassroomNames.isNotEmpty
      ? assignedClassroomNames.first
      : 'Unassigned';

  String get formattedJoiningDate =>
      DateFormat('MMM d, yyyy').format(joiningDate);

  TeacherModel toTeacherModel() {
    return TeacherModel(
      id: id,
      name: fullName,
      title: '$title $fullName',
      nurseryName: 'SmartNest Preschool',
      primaryClassId: assignedClassroomIds.isNotEmpty
          ? assignedClassroomIds.first
          : '',
      primaryClassName: assignedClassroomNames.isNotEmpty
          ? assignedClassroomNames.first
          : '',
      assignedClassIds: assignedClassroomIds,
      avatarEmoji: avatarEmoji,
      email: email,
      phone: phone,
      bio: bio,
      yearsOfExperience: yearsOfExperience,
    );
  }

  AdminStaffModel copyWith({
    String? id,
    String? staffDisplayId,
    String? fullName,
    String? title,
    StaffJobRole? jobRole,
    String? email,
    String? phone,
    List<String>? assignedClassroomIds,
    List<String>? assignedClassroomNames,
    StaffEmploymentStatus? employmentStatus,
    DateTime? joiningDate,
    String? avatarEmoji,
    int? yearsOfExperience,
    String? bio,
    List<String>? qualifications,
    String? notes,
  }) {
    return AdminStaffModel(
      id: id ?? this.id,
      staffDisplayId: staffDisplayId ?? this.staffDisplayId,
      authUid: authUid,
      nurseryId: nurseryId,
      jobTitle: jobTitle,
      provisioningPending: provisioningPending,
      createdAt: createdAt,
      updatedAt: updatedAt,
      fullName: fullName ?? this.fullName,
      title: title ?? this.title,
      jobRole: jobRole ?? this.jobRole,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      assignedClassroomIds: assignedClassroomIds ?? this.assignedClassroomIds,
      assignedClassroomNames:
          assignedClassroomNames ?? this.assignedClassroomNames,
      employmentStatus: employmentStatus ?? this.employmentStatus,
      joiningDate: joiningDate ?? this.joiningDate,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      bio: bio ?? this.bio,
      qualifications: qualifications ?? this.qualifications,
      notes: notes ?? this.notes,
    );
  }
}

// --- CLASSROOM MODEL & ENUMS ---

enum ClassroomStatus { active, maintenance, archived }

extension ClassroomStatusExtension on ClassroomStatus {
  String get label {
    switch (this) {
      case ClassroomStatus.active:
        return 'Active';
      case ClassroomStatus.maintenance:
        return 'Maintenance';
      case ClassroomStatus.archived:
        return 'Archived';
    }
  }
}

class AdminClassroomModel {
  final String id;
  final String name;
  final String ageGroup;
  final String roomNumber;
  final int capacity;
  final List<String> assignedTeacherIds;
  final String leadTeacherId;
  final String leadTeacherName;
  final String assistantTeacherName;
  final String assistantTeacherId;
  final String schedule;
  final ClassroomStatus status;
  final String emoji;
  final String description;

  const AdminClassroomModel({
    required this.id,
    required this.name,
    required this.ageGroup,
    required this.roomNumber,
    required this.capacity,
    this.assignedTeacherIds = const [],
    required this.leadTeacherId,
    required this.leadTeacherName,
    required this.assistantTeacherName,
    this.assistantTeacherId = '',
    this.schedule = 'Mon - Fri, 8:00 AM - 1:00 PM',
    this.status = ClassroomStatus.active,
    this.emoji = '🌱',
    this.description = '',
  });

  ClassroomModel toClassroomModel() {
    return ClassroomModel(
      id: id,
      name: name,
      ageGroup: ageGroup,
      roomNumber: roomNumber,
      totalCapacity: capacity,
      leadTeacherId: leadTeacherId,
      leadTeacherName: leadTeacherName,
      assistantTeacherName: assistantTeacherName,
      emoji: emoji,
      description: description,
    );
  }

  AdminClassroomModel copyWith({
    String? id,
    String? name,
    String? ageGroup,
    String? roomNumber,
    int? capacity,
    List<String>? assignedTeacherIds,
    String? leadTeacherId,
    String? leadTeacherName,
    String? assistantTeacherName,
    String? assistantTeacherId,
    String? schedule,
    ClassroomStatus? status,
    String? emoji,
    String? description,
  }) {
    return AdminClassroomModel(
      id: id ?? this.id,
      name: name ?? this.name,
      ageGroup: ageGroup ?? this.ageGroup,
      roomNumber: roomNumber ?? this.roomNumber,
      capacity: capacity ?? this.capacity,
      assignedTeacherIds: assignedTeacherIds ?? this.assignedTeacherIds,
      leadTeacherId: leadTeacherId ?? this.leadTeacherId,
      leadTeacherName: leadTeacherName ?? this.leadTeacherName,
      assistantTeacherName: assistantTeacherName ?? this.assistantTeacherName,
      assistantTeacherId: assistantTeacherId ?? this.assistantTeacherId,
      schedule: schedule ?? this.schedule,
      status: status ?? this.status,
      emoji: emoji ?? this.emoji,
      description: description ?? this.description,
    );
  }
}

// --- FEE & FINANCIAL MODEL & ENUMS ---

enum AdminFeeType {
  tuition,
  meals,
  activity,
  transport,
  enrollment,
  uniformsAndSupplies,
}

extension AdminFeeTypeExtension on AdminFeeType {
  String get label {
    switch (this) {
      case AdminFeeType.tuition:
        return 'Tuition Fee';
      case AdminFeeType.meals:
        return 'Nutrition & Meals';
      case AdminFeeType.activity:
        return 'Activity / Excursion';
      case AdminFeeType.transport:
        return 'Transport Shuttle';
      case AdminFeeType.enrollment:
        return 'Annual Enrollment';
      case AdminFeeType.uniformsAndSupplies:
        return 'Supplies & Uniforms';
    }
  }
}

class AdminFeeTransaction {
  final String id;
  final double amount;
  final DateTime date;
  final String paymentMethod;
  final String referenceNumber;
  final String recordedBy;
  final String note;

  const AdminFeeTransaction({
    required this.id,
    required this.amount,
    required this.date,
    required this.paymentMethod,
    required this.referenceNumber,
    this.recordedBy = 'Admin Desk',
    this.note = '',
  });

  String get formattedDate => DateFormat('MMM d, yyyy h:mm a').format(date);
}

class AdminFeeModel {
  final String id;
  final String invoiceNumber;
  final String studentId;
  final String studentName;
  final String classroomId;
  final String classroomName;
  final AdminFeeType feeType;
  final String title;
  final String billingPeriod;
  final double amount;
  final double paidAmount;
  final DateTime dueDate;
  final DateTime? paidDate;
  final List<FeeItem> lineItems;
  final double discount;
  final bool isVoided;
  final String voidReason;
  final DateTime? billingMonth;

  PaymentStatus get status {
    if (outstandingAmount == 0) return PaymentStatus.paid;
    if (isOverdue) return PaymentStatus.overdue;
    return paidAmount > 0 ? PaymentStatus.partiallyPaid : PaymentStatus.pending;
  }

  double get subtotal => lineItems.isEmpty
      ? amount + discount
      : lineItems.fold(0.0, (sum, item) => sum + item.amount);

  DateTime get effectiveBillingMonth =>
      billingMonth ?? DateTime(dueDate.year, dueDate.month);
  final String paymentMethod;
  final String notes;
  final List<AdminFeeTransaction> transactions;

  const AdminFeeModel({
    required this.id,
    required this.invoiceNumber,
    required this.studentId,
    required this.studentName,
    required this.classroomId,
    required this.classroomName,
    required this.feeType,
    required this.title,
    required this.billingPeriod,
    required this.amount,
    this.paidAmount = 0.0,
    required this.dueDate,
    this.paidDate,
    required PaymentStatus status,
    this.lineItems = const [],
    this.discount = 0,
    this.isVoided = false,
    this.voidReason = '',
    this.billingMonth,
    this.paymentMethod = 'Bank Transfer',
    this.notes = '',
    this.transactions = const [],
  });

  double get outstandingAmount {
    if (isVoided) return 0;
    final diff = ((amount * 100).round() - (paidAmount * 100).round()) / 100;
    return diff > 0 ? diff : 0.0;
  }

  String get statusLabel {
    if (isVoided) return 'Void';
    switch (status) {
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.pending:
        return 'Pending';
      case PaymentStatus.overdue:
        return 'Overdue';
      case PaymentStatus.partiallyPaid:
        return 'Partially Paid';
    }
  }

  bool get isOverdue {
    if (isVoided || paidAmount >= amount) return false;
    final now = DateTime.now();
    return dueDate.isBefore(DateTime(now.year, now.month, now.day));
  }

  String get formattedDueDate => DateFormat('MMM d, yyyy').format(dueDate);
  String? get formattedPaidDate =>
      paidDate != null ? DateFormat('MMM d, yyyy').format(paidDate!) : null;

  /// Parent-facing payment history projection; invoice and student IDs stay stable.
  List<PaymentTransaction> toPaymentTransactions() => List.unmodifiable(
    transactions.map((transaction) => PaymentTransaction(
      id: transaction.id,
      reference: transaction.referenceNumber,
      invoiceId: id,
      invoiceNumber: invoiceNumber,
      childId: studentId,
      title: title,
      amount: transaction.amount,
      date: transaction.date,
      paymentMethod: transaction.paymentMethod,
      methodType: transaction.paymentMethod == 'Cash'
          ? PaymentMethodType.cash
          : transaction.paymentMethod.contains('Card')
              ? PaymentMethodType.creditDebitCard
              : PaymentMethodType.bankTransfer,
      status: PaymentStatus.paid,
      receiptNumber: transaction.id,
      items: lineItems,
      notes: transaction.note,
    )),
  );

  FeeInvoice toFeeInvoice() {
    return FeeInvoice(
      id: id,
      invoiceNumber: invoiceNumber,
      childId: studentId,
      title: title,
      term: billingPeriod,
      amount: amount,
      paidAmount: paidAmount,
      dueDate: dueDate,
      paidDate: paidDate,
      status: status,
      paymentMethod: paymentMethod,
      notes: notes,
      items: [
        ...lineItems,
        if (discount > 0)
          FeeItem(
            title: 'Discount',
            amount: discount,
            category: 'Discount',
            isDiscount: true,
          ),
      ],
    );
  }

  AdminFeeModel copyWith({
    String? id,
    String? invoiceNumber,
    String? studentId,
    String? studentName,
    String? classroomId,
    String? classroomName,
    AdminFeeType? feeType,
    String? title,
    String? billingPeriod,
    double? amount,
    double? paidAmount,
    DateTime? dueDate,
    DateTime? paidDate,
    PaymentStatus? status,
    String? paymentMethod,
    String? notes,
    List<AdminFeeTransaction>? transactions,
    List<FeeItem>? lineItems,
    double? discount,
    bool? isVoided,
    String? voidReason,
    DateTime? billingMonth,
  }) {
    return AdminFeeModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      classroomId: classroomId ?? this.classroomId,
      classroomName: classroomName ?? this.classroomName,
      feeType: feeType ?? this.feeType,
      title: title ?? this.title,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      dueDate: dueDate ?? this.dueDate,
      paidDate: paidDate ?? this.paidDate,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      transactions: transactions ?? this.transactions,
      lineItems: lineItems ?? this.lineItems,
      discount: discount ?? this.discount,
      isVoided: isVoided ?? this.isVoided,
      voidReason: voidReason ?? this.voidReason,
      billingMonth: billingMonth ?? this.billingMonth,
    );
  }
}

// --- MOCK AI INSIGHT MODEL ---

class AdminAiInsight {
  final String id;
  final String category;
  final String title;
  final String summary;
  final String recommendedAction;
  final double confidenceScore;
  final bool isSimulated;
  final String urgency; // 'High', 'Moderate', 'Informative'

  const AdminAiInsight({
    required this.id,
    required this.category,
    required this.title,
    required this.summary,
    required this.recommendedAction,
    this.confidenceScore = 0.92,
    this.isSimulated = true,
    this.urgency = 'Moderate',
  });
}

// --- AUDIT LOG MODEL ---

class AdminAuditLog {
  final String id;
  final String action;
  final String targetType;
  final String targetName;
  final DateTime timestamp;
  final String actor;

  const AdminAuditLog({
    required this.id,
    required this.action,
    required this.targetType,
    required this.targetName,
    required this.timestamp,
    this.actor = 'Administrator',
  });

  String get formattedTime => DateFormat('h:mm a').format(timestamp);
}

// --- ADMINISTRATIVE ALERT MODEL ---

class AdminAlertItem {
  final String id;
  final String title;
  final String message;
  final String urgency; // 'High', 'Moderate', 'Informational'
  final String category;

  const AdminAlertItem({
    required this.id,
    required this.title,
    required this.message,
    required this.urgency,
    required this.category,
  });
}
