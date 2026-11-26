import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../data/models/payment_model.dart';
import '../models/admin_models.dart';
import 'admin_firestore_source.dart';

NurseryModel mapAdminNursery(AdminDocument document) {
  final data = _Fields(document.data);
  final contact = data.map('contact');
  return NurseryModel(
    id: document.id,
    name: data.requiredString('name'),
    tagline: data.string('tagline'),
    address: contact.string('address'),
    phone: contact.string('phone'),
    email: contact.string('email'),
    website: contact.string('website'),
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
  final classroomId = data.string('classroomId');
  final guardians = data.strings('guardianUids');
  return AdminStudentModel(
    id: document.id,
    studentDisplayId: profile.string('studentDisplayId', fallback: document.id),
    fullName: profile.requiredString('fullName'),
    dateOfBirth: _calendarDate(profile.date('dateOfBirth')),
    gender: profile.string('gender'),
    parentGuardianId: guardians.firstOrNull ?? '',
    guardianUids: guardians,
    parentName: profile.string('parentName'),
    relationship: profile.string('relationship'),
    parentPhone: profile.string('parentPhone'),
    parentEmail: profile.string('parentEmail'),
    classroomId: classroomId,
    classroomName: rooms[classroomId] ?? '',
    enrollmentDate: _calendarDate(profile.date('enrollmentDate')),
    isArchived: data.string('status') == 'archived',
    status: data.enumeration(
      'status',
      StudentEnrollmentStatus.values,
      aliases: {'archived': StudentEnrollmentStatus.inactive},
    ),
    emergencyContact: profile.string('emergencyContact'),
    secondaryEmergencyContact: profile.string('secondaryEmergencyContact'),
    bloodGroup: profile.string('bloodGroup'),
    allergiesDietary: profile.strings('allergiesDietary'),
    emergencyNotes: profile.string('emergencyNotes'),
    notes: profile.string('notes'),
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
  final authUid = data.string('authUid');
  return AdminStaffModel(
    id: document.id,
    staffDisplayId: data.string('staffDisplayId', fallback: document.id),
    fullName: data.requiredString('fullName'),
    authUid: authUid.isEmpty ? null : authUid,
    nurseryId: data.requiredString('nurseryId'),
    jobTitle: data.string('jobTitle'),
    provisioningPending:
        data.map('provisioning').string('status') == 'requested',
    createdAt: data.optionalDate('createdAt'),
    updatedAt: data.optionalDate('updatedAt'),
    title: data.string('honorific', fallback: data.string('jobTitle')),
    jobRole: data.enumeration('jobRole', StaffJobRole.values),
    email: data.string('email'),
    phone: data.string('phone'),
    assignedClassroomIds: data.strings('assignedClassroomIds'),
    employmentStatus: data.enumeration(
      'status',
      StaffEmploymentStatus.values,
      aliases: {'deactivated': StaffEmploymentStatus.inactive},
    ),
    joiningDate: _calendarDate(data.date('joiningDate')),
    yearsOfExperience: data.integer('yearsOfExperience', fallback: 0),
    bio: data.string('bio'),
    qualifications: data.strings('qualifications'),
    notes: data.string('notes'),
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
    name: data.requiredString('name'),
    ageGroup: data.string('ageGroup'),
    roomNumber: data.string('roomNumber'),
    capacity: data.integer('capacity'),
    assignedTeacherIds: List.unmodifiable(
      staffUids.map(staffId).where((id) => id.isNotEmpty),
    ),
    leadTeacherId: leadId,
    leadTeacherName: namesByStaffId[leadId] ?? '',
    assistantTeacherId: assistantId,
    assistantTeacherName: namesByStaffId[assistantId] ?? '',
    schedule: data.string('schedule'),
    status: data.enumeration('status', ClassroomStatus.values),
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
  final studentId = data.requiredString('studentId');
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
  final amount = data.integer('amountMinor');
  final paid = data.integer('paidMinor');
  if (paid > amount || data.string('currency', fallback: 'LKR') != 'LKR') {
    throw const FormatException('Invalid LKR invoice');
  }
  final status = data.requiredString('status');
  final isVoided = status == 'void' || status == 'voided';
  if (!isVoided && !PaymentStatus.values.any((value) => value.name == status)) {
    throw const FormatException('Unknown invoice status');
  }
  return AdminFeeModel(
    id: document.id,
    invoiceNumber: data.string('invoiceNumber', fallback: document.id),
    studentId: studentId,
    studentName: student?.fullName ?? '',
    classroomId: classroomId,
    classroomName:
        classrooms[classroomId] ??
        (classroomId == student?.classroomId
            ? student?.classroomName ?? ''
            : ''),
    feeType: feeType,
    title: data.string('title', fallback: 'Invoice'),
    billingPeriod: data.string('billingPeriod'),
    amount: amount / 100,
    paidAmount: paid / 100,
    dueDate: _localBillingDate(data.date('dueAt')),
    paidDate: _optionalCalendarDate(data.optionalDate('paidAt')),
    billingMonth: _optionalCalendarDate(data.optionalDate('billingMonth')),
    discount: data.integer('discountMinor', fallback: 0) / 100,
    lineItems: List.unmodifiable(
      data
          .maps('lineItems')
          .map(
            (item) => FeeItem(
              title: item.requiredString('title'),
              amount: item.integer('amountMinor') / 100,
              category: feeType.label,
            ),
          ),
    ),
    status: PaymentStatus
        .pending, // The UI model derives status from totals and due date.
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
    amount: data.integer('amountMinor') / 100,
    date:
        _optionalCalendarDate(data.optionalDate('paymentAt')) ??
        data.date('createdAt'),
    paymentMethod: data.requiredString('paymentMethod'),
    recordedBy: data.requiredString('recordedBy'),
    referenceNumber: data.string('referenceNumber'),
    note: data.string('note'),
  );
}

class _Fields {
  const _Fields(this.data);
  final Map<String, dynamic> data;

  Never invalid(String key) =>
      throw FormatException('Invalid admin field: $key');

  _Fields map(String key) {
    final value = data[key];
    if (value == null) return const _Fields({});
    if (value is Map<String, dynamic>) return _Fields(value);
    return invalid(key);
  }

  List<_Fields> maps(String key) {
    final value = data[key];
    if (value == null) return const [];
    if (value is! List ||
        value.any((entry) => entry is! Map<String, dynamic>)) {
      return invalid(key);
    }
    return value.cast<Map<String, dynamic>>().map(_Fields.new).toList();
  }

  String requiredString(String key) {
    final value = string(key);
    if (value.trim().isEmpty) return invalid(key);
    return value;
  }

  String string(String key, {String fallback = ''}) {
    final value = data[key];
    if (value == null) return fallback;
    if (value is String) return value;
    return invalid(key);
  }

  List<String> strings(String key) {
    final value = data[key];
    if (value == null) return const [];
    if (value is List && value.every((item) => item is String)) {
      return List<String>.unmodifiable(value);
    }
    return invalid(key);
  }

  int integer(String key, {int? fallback}) {
    final value = data[key];
    if (value == null && fallback != null) return fallback;
    if (value is int && value >= 0) return value;
    return invalid(key);
  }

  DateTime date(String key) => optionalDate(key) ?? invalid(key);

  DateTime? optionalDate(String key) {
    final value = data[key];
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    return invalid(key);
  }

  T enumeration<T extends Enum>(
    String key,
    List<T> values, {
    T? fallback,
    Map<String, T> aliases = const {},
  }) {
    if (data[key] == null && fallback != null) return fallback;
    final name = requiredString(key);
    return aliases[name] ??
        values.where((value) => value.name == name).firstOrNull ??
        invalid(key);
  }
}
