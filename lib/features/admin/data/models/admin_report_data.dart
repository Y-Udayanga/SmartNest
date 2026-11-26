import 'admin_models.dart';
import '../repositories/admin_repository.dart';

/// A consistent capture of the session ledger for reports and report previews.
/// Current membership is a snapshot; enrollment dates are not attendance history.
class AdminReportData {
  final DateTime start;
  final DateTime end;
  final DateTime generatedAt;
  final NurseryModel nursery;
  final List<AdminStudentModel> students;
  final List<AdminStaffModel> staff;
  final List<AdminClassroomModel> classrooms;
  final List<AdminFeeModel> fees;
  final List<AdminAuditLog> activities;

  AdminReportData(AdminRepository repository, this.start, this.end)
    : generatedAt = DateTime.now(),
      nursery = repository.nursery,
      students = repository.students,
      staff = repository.staff,
      classrooms = repository.classrooms,
      fees = repository.fees,
      activities = repository.auditLogs;

  bool includes(DateTime date) =>
      !date.isBefore(start) &&
      date.isBefore(DateTime(end.year, end.month, end.day + 1));
  // Billing is month-granular. Custom ranges include overlapping billing months.
  List<AdminFeeModel> get invoices => fees.where((f) {
    final month = f.effectiveBillingMonth;
    return !month.isBefore(DateTime(start.year, start.month)) &&
        !month.isAfter(DateTime(end.year, end.month));
  }).toList();
  List<AdminFeeTransaction> get receipts => fees
      .expand((f) => f.transactions)
      .where((t) => includes(t.date))
      .toList();
  List<AdminStudentModel> get newStudents =>
      students.where((s) => includes(s.enrollmentDate)).toList();
  List<AdminAuditLog> get recentActivity =>
      activities.where((a) => includes(a.timestamp)).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  int get activeStudents =>
      students.where((s) => s.status == StudentEnrollmentStatus.active).length;
  int get inactiveStudents => students
      .where((s) => s.status == StudentEnrollmentStatus.inactive)
      .length;
  int get pendingStudents =>
      students.where((s) => s.status == StudentEnrollmentStatus.pending).length;
  List<AdminStaffModel> get activeStaff => staff
      .where((s) => s.employmentStatus == StaffEmploymentStatus.active)
      .toList();
  int get teachers => activeStaff.where((s) => s.jobRole.isTeacherRole).length;
  int get assistants =>
      activeStaff.where((s) => s.jobRole.isAssistantRole).length;
  int get assignedStaff => activeStaff
      .where(
        (s) => s.assignedClassroomIds.any(
          (id) => classrooms.any((c) => c.id == id),
        ),
      )
      .length;
  int get unassignedTeachers => activeStaff
      .where(
        (s) =>
            s.jobRole.isTeacherRole &&
            !s.assignedClassroomIds.any(
              (id) => classrooms.any((c) => c.id == id),
            ),
      )
      .length;
  int get activeClassrooms =>
      classrooms.where((c) => c.status == ClassroomStatus.active).length;
  int enrolled(String id) => students
      .where(
        (s) =>
            s.classroomId == id && s.status == StudentEnrollmentStatus.active,
      )
      .length;
  int capacity(AdminClassroomModel c) => c.capacity > 0 ? c.capacity : 0;
  int available(AdminClassroomModel c) =>
      (capacity(c) - enrolled(c.id)).clamp(0, capacity(c));
  double utilization(AdminClassroomModel c) =>
      capacity(c) == 0 ? 0 : enrolled(c.id) / capacity(c);
  List<AdminStaffModel> teachersFor(String id) => activeStaff
      .where(
        (s) =>
            s.jobRole.isTeacherRole &&
            (s.assignedClassroomIds.contains(id) ||
                classrooms.any(
                  (c) =>
                      c.id == id &&
                      (c.assignedTeacherIds.contains(s.id) ||
                          c.leadTeacherId == s.id),
                )),
      )
      .toList();
  double get occupancy {
    final rooms = classrooms.where((c) => c.status == ClassroomStatus.active);
    final total = rooms.fold(0, (sum, c) => sum + capacity(c));
    return total == 0
        ? 0
        : rooms.fold(0, (sum, c) => sum + enrolled(c.id)) / total;
  }

  double _sum(Iterable<double> values) =>
      values.fold<int>(0, (sum, value) => sum + (value * 100).round()) / 100;
  double get invoiced =>
      _sum(invoices.where((f) => !f.isVoided).map((f) => f.amount));
  double get collected => _sum(receipts.map((t) => t.amount));
  double get cohortCollected =>
      _sum(invoices.where((f) => !f.isVoided).map((f) => f.paidAmount));
  double get outstanding => _sum(invoices.map((f) => f.outstandingAmount));
  double get overdue =>
      _sum(invoices.where((f) => f.isOverdue).map((f) => f.outstandingAmount));
  double get collectionRate => invoiced == 0 ? 0 : cohortCollected / invoiced;
  int get voidedCount => invoices.where((f) => f.isVoided).length;
  List<String> get integrityNotes {
    final notes = <String>[];
    final missingStudents = fees
        .where((f) => !students.any((s) => s.id == f.studentId))
        .length;
    final missingRooms = students
        .where(
          (s) =>
              s.classroomId.isNotEmpty &&
              !classrooms.any((c) => c.id == s.classroomId),
        )
        .length;
    final invalidCapacity = classrooms.where((c) => c.capacity <= 0).length;
    if (missingStudents > 0)
      notes.add('$missingStudents invoice(s) reference a missing student.');
    if (missingRooms > 0)
      notes.add('$missingRooms student(s) reference a missing classroom.');
    if (invalidCapacity > 0)
      notes.add('$invalidCapacity classroom(s) have no valid capacity.');
    return notes;
  }
}
