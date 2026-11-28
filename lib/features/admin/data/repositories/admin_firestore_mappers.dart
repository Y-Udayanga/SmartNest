import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../data/models/payment_model.dart';
import '../models/admin_models.dart';
import 'admin_firestore_source.dart';

NurseryModel mapAdminNursery(AdminDocument document) {
  final data = _Fields(document.data);
  final contact = data.map('contact');
  final name = data.string('name');
  return NurseryModel(
    id: document.id,
    name: name.isNotEmpty
        ? name
        : data.string('nurseryName', fallback: 'SmartNest Nursery'),
    tagline: data.string('tagline'),
    address: contact.string('address', fallback: data.string('address')),
    phone: contact.string('phone', fallback: data.string('phone')),
    email: contact.string('email', fallback: data.string('email')),
    website: contact.string('website', fallback: data.string('website')),
    principalName: data.string('principalName'),
    licenseNumber: data.string('licenseNumber'),
    establishedYear: data.integer('establishedYear', fallback: 0),
  );
}

AdminStudentModel mapAdminStudent(
  AdminDocument document,
  Map<String, String> rooms,
) {
  final data = _Fields(document.data);
  final profile = data.map('profile');
  final classroomId = data.string('classroomId', fallback: profile.string('classroomId'));
  final guardians = data.strings('guardianUids');
  final fullName = profile.string(
    'fullName',
    fallback: profile.string(
      'name',
      fallback: data.string(
        'fullName',
        fallback: data.string('name', fallback: 'Student'),
      ),
    ),
  );
  final dob = profile.optionalDate('dateOfBirth') ??
      profile.optionalDate('birthDate') ??
      data.optionalDate('dateOfBirth') ??
      data.optionalDate('birthDate') ??
      DateTime(2022, 1, 1);
  final enrollment = profile.optionalDate('enrollmentDate') ??
      data.optionalDate('enrollmentDate') ??
      data.optionalDate('createdAt') ??
      DateTime.now();

  return AdminStudentModel(
    id: document.id,
    studentDisplayId: profile.string(
      'studentDisplayId',
      fallback: data.string('studentDisplayId', fallback: document.id),
    ),
    fullName: fullName,
    dateOfBirth: _calendarDate(dob),
    gender: profile.string('gender', fallback: data.string('gender')),
    parentGuardianId: guardians.firstOrNull ?? '',
    guardianUids: guardians,
    parentName: profile.string('parentName', fallback: data.string('parentName')),
    relationship: profile.string('relationship', fallback: data.string('relationship')),
    parentPhone: profile.string('parentPhone', fallback: data.string('parentPhone')),
    parentEmail: profile.string('parentEmail', fallback: data.string('parentEmail')),
    classroomId: classroomId,
    classroomName: rooms[classroomId] ?? '',
    enrollmentDate: _calendarDate(enrollment),
    isArchived: data.string('status') == 'archived',
    status: data.enumeration(
      'status',
      StudentEnrollmentStatus.values,
      fallback: StudentEnrollmentStatus.active,
      aliases: {
        'archived': StudentEnrollmentStatus.inactive,
        'enrolled': StudentEnrollmentStatus.active,
      },
    ),
    emergencyContact: profile.string('emergencyContact', fallback: data.string('emergencyContact')),
    secondaryEmergencyContact: profile.string('secondaryEmergencyContact', fallback: data.string('secondaryEmergencyContact')),
    bloodGroup: profile.string('bloodGroup', fallback: data.string('bloodGroup')),
    allergiesDietary: profile.strings('allergiesDietary').isNotEmpty
        ? profile.strings('allergiesDietary')
        : data.strings('allergiesDietary'),
    emergencyNotes: profile.string('emergencyNotes', fallback: data.string('emergencyNotes')),
    notes: profile.string('notes', fallback: data.string('notes')),
  );
}

// Admin writes date-only values at UTC midnight. Preserve the local date of
// legacy timestamps that used a different time of day.
DateTime _calendarDate(DateTime value) {
  final utc = value.toUtc();
  return utc == DateTime.utc(utc.year, utc.month, utc.day) ? utc : value;
}

AdminStaffModel mapAdminStaff(AdminDocument document) {
  final data = _Fields(document.data);
  final profile = data.map('profile');
  final authUid = data.string('authUid');
  final fullName = data.string(
    'fullName',
    fallback: data.string(
      'name',
      fallback: profile.string(
        'fullName',
        fallback: profile.string('name', fallback: 'Staff Member'),
      ),
    ),
  );
  final joining = data.optionalDate('joiningDate') ??
      profile.optionalDate('joiningDate') ??
      data.optionalDate('createdAt') ??
      DateTime(2024, 1, 1);

  return AdminStaffModel(
    id: document.id,
    staffDisplayId: data.string('staffDisplayId', fallback: document.id),
    fullName: fullName,
    authUid: authUid.isEmpty ? null : authUid,
    nurseryId: data.string('nurseryId', fallback: 'nursery_001'),
    jobTitle: data.string('jobTitle', fallback: profile.string('jobTitle')),
    provisioningPending:
        data.map('provisioning').string('status') == 'requested',
    createdAt: data.optionalDate('createdAt'),
    updatedAt: data.optionalDate('updatedAt'),
    title: data.string(
      'honorific',
      fallback: data.string('jobTitle', fallback: profile.string('honorific')),
    ),
    jobRole: data.enumeration(
      'jobRole',
      StaffJobRole.values,
      fallback: StaffJobRole.nurseryTeacher,
      aliases: {
        'teacher': StaffJobRole.nurseryTeacher,
        'lead_teacher': StaffJobRole.leadTeacher,
        'assistant_teacher': StaffJobRole.assistantTeacher,
      },
    ),
    email: data.string('email', fallback: profile.string('email')),
    phone: data.string('phone', fallback: profile.string('phone')),
    assignedClassroomIds: data.strings('assignedClassroomIds'),
    employmentStatus: data.enumeration(
      'status',
      StaffEmploymentStatus.values,
      fallback: StaffEmploymentStatus.active,
      aliases: {'deactivated': StaffEmploymentStatus.inactive},
    ),
    joiningDate: _calendarDate(joining),
    yearsOfExperience: data.integer('yearsOfExperience', fallback: 0),
    bio: data.string('bio', fallback: profile.string('bio')),
    qualifications: data.strings('qualifications').isNotEmpty
        ? data.strings('qualifications')
        : profile.strings('qualifications'),
    notes: data.string('notes', fallback: profile.string('notes')),
  );
}

AdminClassroomModel mapAdminClassroom(
  AdminDocument document,
  Map<String, String> staffByUid,
  Map<String, String> namesByStaffId,
) {
  final data = _Fields(document.data);
  final staffUids = data.strings('staffUids');
  String staffId(String uid) => staffByUid[uid] ?? '';
  final leadUid = data.string('leadTeacherUid');
  final leadId = staffUids.contains(leadUid) ? staffId(leadUid) : '';
  final assistantUid = data.string('assistantTeacherUid');
  final assistantId = staffUids.contains(assistantUid)
      ? staffId(assistantUid)
      : '';
  return AdminClassroomModel(
    id: document.id,
    name: data.string('name', fallback: 'Classroom'),
    ageGroup: data.string('ageGroup'),
    roomNumber: data.string('roomNumber'),
    capacity: data.integer('capacity', fallback: 20),
    assignedTeacherIds: List.unmodifiable(
      staffUids.map(staffId).where((id) => id.isNotEmpty),
    ),
    leadTeacherId: leadId,
    leadTeacherName: namesByStaffId[leadId] ?? '',
    assistantTeacherId: assistantId,
    assistantTeacherName: namesByStaffId[assistantId] ?? '',
    schedule: data.string('schedule'),
    status: data.enumeration('status', ClassroomStatus.values, fallback: ClassroomStatus.active),
    emoji: data.string('emoji', fallback: '🌱'),
    description: data.string('description'),
  );
}

AdminFeeModel mapAdminInvoice(
  AdminDocument document,
  Map<String, AdminStudentModel> students, {
  Map<String, String> classrooms = const {},
}) {
  final data = _Fields(document.data);
  final studentId = data.string('studentId');
  final student = students[studentId];
  final classroomId = data.string(
    'classroomId',
    fallback: student?.classroomId ?? '',
  );
  final feeType = data.enumeration(
    'feeType',
    AdminFeeType.values,
    fallback: AdminFeeType.tuition,
  );
  int amountMinor = data.integer('amountMinor', fallback: 0);
  if (amountMinor == 0 && data.data.containsKey('amount')) {
    final rawAmount = data.data['amount'];
    if (rawAmount is num) amountMinor = (rawAmount * 100).round();
  }
  int paidMinor = data.integer('paidMinor', fallback: 0);
  if (paidMinor == 0 && data.data.containsKey('paidAmount')) {
    final rawPaid = data.data['paidAmount'];
    if (rawPaid is num) paidMinor = (rawPaid * 100).round();
  }
  final status = data.string('status', fallback: 'pending');
  final isVoided = status == 'void' || status == 'voided';
  final dueDate = data.optionalDate('dueAt') ??
      data.optionalDate('dueDate') ??
      DateTime.now().add(const Duration(days: 14));

  return AdminFeeModel(
    id: document.id,
    invoiceNumber: data.string('invoiceNumber', fallback: document.id),
    studentId: studentId,
    studentName: student?.fullName ?? data.string('studentName', fallback: ''),
    classroomId: classroomId,
    classroomName:
        classrooms[classroomId] ??
        (classroomId == student?.classroomId
            ? student?.classroomName ?? ''
            : ''),
    feeType: feeType,
    title: data.string('title', fallback: 'Invoice'),
    billingPeriod: data.string('billingPeriod'),
    amount: amountMinor / 100,
    paidAmount: paidMinor / 100,
    dueDate: _localBillingDate(dueDate),
    paidDate: _optionalCalendarDate(data.optionalDate('paidAt') ?? data.optionalDate('paidDate')),
    billingMonth: _optionalCalendarDate(data.optionalDate('billingMonth')),
    discount: data.integer('discountMinor', fallback: 0) / 100,
    lineItems: List.unmodifiable(
      data
          .maps('lineItems')
          .map(
            (item) => FeeItem(
              title: item.string('title', fallback: 'Fee Item'),
              amount: item.integer('amountMinor', fallback: 0) / 100,
              category: feeType.label,
            ),
          ),
    ),
    status: PaymentStatus.pending,
    isVoided: isVoided,
    voidReason: data.string('voidReason'),
    paymentMethod: data.string('paymentMethod'),
    notes: data.string('notes'),
  );
}

DateTime _localBillingDate(DateTime value) {
  final calendar = _calendarDate(value);
  return calendar.isUtc
      ? DateTime(calendar.year, calendar.month, calendar.day)
      : calendar;
}

DateTime? _optionalCalendarDate(DateTime? value) =>
    value == null ? null : _localBillingDate(value);

AdminFeeTransaction mapAdminFeeTransaction(AdminDocument document) {
  final data = _Fields(document.data);
  return AdminFeeTransaction(
    id: document.id,
    amount: data.integer('amountMinor', fallback: 0) / 100,
    date:
        _optionalCalendarDate(data.optionalDate('paymentAt')) ??
        data.date('createdAt'),
    paymentMethod: data.string('paymentMethod', fallback: 'Cash'),
    recordedBy: data.string('recordedBy', fallback: 'Admin'),
    referenceNumber: data.string('referenceNumber'),
    note: data.string('note'),
  );
}

class _Fields {
  const _Fields(this.data);
  final Map<String, dynamic> data;

  _Fields map(String key) {
    final value = data[key];
    if (value == null) return const _Fields({});
    if (value is Map) return _Fields(Map<String, dynamic>.from(value));
    return const _Fields({});
  }

  List<_Fields> maps(String key) {
    final value = data[key];
    if (value == null) return const [];
    if (value is List) {
      return [
        for (final entry in value)
          if (entry is Map) _Fields(Map<String, dynamic>.from(entry)),
      ];
    }
    return const [];
  }

  String requiredString(String key, {String fallback = ''}) {
    final value = string(key, fallback: fallback);
    if (value.trim().isEmpty) return fallback;
    return value;
  }

  String string(String key, {String fallback = ''}) {
    final value = data[key];
    if (value == null) return fallback;
    if (value is String) return value;
    return value.toString();
  }

  List<String> strings(String key) {
    final value = data[key];
    if (value == null) return const [];
    if (value is List) {
      return List<String>.unmodifiable([
        for (final item in value)
          if (item != null) item.toString(),
      ]);
    }
    if (value is String && value.isNotEmpty) {
      return List<String>.unmodifiable([value]);
    }
    return const [];
  }

  int integer(String key, {int fallback = 0}) {
    final value = data[key];
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) {
      final parsed = int.tryParse(value) ?? double.tryParse(value)?.round();
      if (parsed != null) return parsed;
    }
    return fallback;
  }

  DateTime date(String key, {DateTime? fallback}) =>
      optionalDate(key) ?? fallback ?? DateTime.now();

  DateTime? optionalDate(String key) {
    final value = data[key];
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    return null;
  }

  T enumeration<T extends Enum>(
    String key,
    List<T> values, {
    T? fallback,
    Map<String, T> aliases = const {},
  }) {
    final raw = data[key];
    if (raw == null) return fallback ?? values.first;
    final name = raw.toString().trim();
    if (aliases.containsKey(name)) return aliases[name]!;
    final lowerName = name.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
    for (final v in values) {
      if (v.name == name) return v;
      if (v.name.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '') == lowerName) {
        return v;
      }
    }
    return fallback ?? values.first;
  }
}
