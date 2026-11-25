import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/data/models/payment_model.dart';
import 'package:smartnest/features/admin/data/models/admin_models.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_main_scaffold.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_reports_screen.dart';
import 'package:smartnest/features/admin/presentation/screens/classroom_management_screen.dart';
import 'package:smartnest/features/admin/presentation/screens/fee_management_screen.dart';
import 'package:smartnest/features/admin/presentation/screens/staff_management_screen.dart';
import 'package:smartnest/features/admin/presentation/screens/student_management_screen.dart';
import 'package:smartnest/features/admin/presentation/widgets/classroom_card.dart';
import 'package:smartnest/features/admin/presentation/widgets/fee_summary_card.dart';
import 'package:smartnest/features/admin/presentation/widgets/staff_management_card.dart';
import 'package:smartnest/features/admin/presentation/widgets/student_management_card.dart';

void main() {
  setUp(() {
    AdminRepository.instance.resetToDefaults();
  });

  group('AdminRepository - Seed Data & Referential Integrity Unit Tests', () {
    test('Initial seed data is properly populated', () {
      final repo = AdminRepository.instance;
      expect(repo.classrooms.isNotEmpty, isTrue);
      expect(repo.students.isNotEmpty, isTrue);
      expect(repo.staff.isNotEmpty, isTrue);
      expect(repo.fees.isNotEmpty, isTrue);
      expect(repo.totalCapacity, greaterThan(0));
      expect(repo.activeStudentsCount, greaterThan(0));
      expect(repo.activeStaffCount, greaterThan(0));
    });

    test('Classroom capacity constraint prevents over-enrollment', () {
      final repo = AdminRepository.instance;
      // Create a micro-classroom with capacity 1
      final microClass = AdminClassroomModel(
        id: 'micro_class_1',
        name: 'Micro Classroom',
        ageGroup: '3 - 4 Years',
        roomNumber: 'Room 999',
        capacity: 1,
        leadTeacherId: repo.staff.first.id,
        leadTeacherName: repo.staff.first.fullName,
        assistantTeacherName: '',
      );
      final addErr = repo.addClassroom(microClass);
      expect(addErr, isNull);

      // Add 1st student - should succeed
      final s1 = AdminStudentModel(
        id: 'test_s1',
        studentDisplayId: 'SN-901',
        fullName: 'Test Child One',
        dateOfBirth: DateTime(2022, 1, 1),
        parentGuardianId: 'g_1',
        parentName: 'Parent One',
        parentPhone: '+94 77 111 2222',
        classroomId: 'micro_class_1',
        classroomName: 'Micro Classroom',
        enrollmentDate: DateTime.now(),
        emergencyContact: '+94 77 111 2222',
      );
      expect(repo.addStudent(s1), isNull);

      // Add 2nd student to full classroom - should fail referential integrity check
      final s2 = AdminStudentModel(
        id: 'test_s2',
        studentDisplayId: 'SN-902',
        fullName: 'Test Child Two',
        dateOfBirth: DateTime(2022, 1, 1),
        parentGuardianId: 'g_2',
        parentName: 'Parent Two',
        parentPhone: '+94 77 111 3333',
        classroomId: 'micro_class_1',
        classroomName: 'Micro Classroom',
        enrollmentDate: DateTime.now(),
        emergencyContact: '+94 77 111 3333',
      );
      final err = repo.addStudent(s2);
      expect(err, isNotNull);
      expect(err, contains('full capacity'));
    });

    test('Cannot delete a classroom while students are enrolled', () {
      final repo = AdminRepository.instance;
      // class_1 has students enrolled
      final enrolled = repo.getStudentCountInClassroom('class_1');
      expect(enrolled, greaterThan(0));

      final err = repo.deleteClassroom('class_1');
      expect(err, isNotNull);
      expect(err, contains('Cannot delete classroom'));
    });

    test('Staff with active lead teacher assignments are safely deactivated instead of deleted', () {
      final repo = AdminRepository.instance;
      // staff_1 is lead teacher in class_1
      final err = repo.deleteStaff('staff_1', archiveInstead: true);
      expect(err, isNull); // Archived safely
      final staffMember = repo.getStaffById('staff_1');
      expect(staffMember?.employmentStatus, StaffEmploymentStatus.inactive);
    });

    test('Recording payment updates status to paid and registers transaction', () {
      final repo = AdminRepository.instance;
      final pendingFee = repo.fees.firstWhere(
        (f) => f.status == PaymentStatus.pending || f.status == PaymentStatus.overdue,
      );

      final outstanding = pendingFee.outstandingAmount;
      expect(outstanding, greaterThan(0));

      final err = repo.recordPayment(
        pendingFee.id,
        outstanding,
        'Bank Transfer',
        notes: 'Full settlement',
      );
      expect(err, isNull);

      final updatedFee = repo.fees.firstWhere((f) => f.id == pendingFee.id);
      expect(updatedFee.status, PaymentStatus.paid);
      expect(updatedFee.outstandingAmount, 0.0);
      expect(updatedFee.transactions.isNotEmpty, isTrue);
    });

    test('Recording partial payment updates status to partiallyPaid', () {
      final repo = AdminRepository.instance;
      // Add fresh fee
      final newFee = AdminFeeModel(
        id: 'partial_test_fee',
        invoiceNumber: 'SN-TEST-PARTIAL',
        studentId: repo.students.first.id,
        studentName: repo.students.first.fullName,
        classroomId: repo.students.first.classroomId,
        classroomName: repo.students.first.classroomName,
        feeType: AdminFeeType.tuition,
        title: 'Partial Test Invoice',
        billingPeriod: 'Nov 2026',
        amount: 20000.0,
        paidAmount: 0.0,
        dueDate: DateTime.now().add(const Duration(days: 20)),
        status: PaymentStatus.pending,
      );
      repo.addFee(newFee);

      final err = repo.recordPayment('partial_test_fee', 8000.0, 'Cash');
      expect(err, isNull);

      final updated = repo.fees.firstWhere((f) => f.id == 'partial_test_fee');
      expect(updated.status, PaymentStatus.partiallyPaid);
      expect(updated.paidAmount, 8000.0);
      expect(updated.outstandingAmount, 12000.0);
    });

    test('Payment cannot exceed invoice outstanding balance', () {
      final repo = AdminRepository.instance;
      final fee = repo.fees.first;
      final err = repo.recordPayment(fee.id, fee.outstandingAmount + 10000.0, 'Cash');
      expect(err, isNotNull);
      expect(err, contains('exceeds outstanding balance'));
    });

    test('Cannot delete fee invoice that already has recorded payments', () {
      final repo = AdminRepository.instance;
      final paidFee = repo.fees.firstWhere((f) => f.paidAmount > 0);
      final err = repo.deleteFee(paidFee.id);
      expect(err, isNotNull);
      expect(err, contains('Cannot delete invoice'));
    });

    test('Dynamic simulated AI insights reflect current operational statistics', () {
      final repo = AdminRepository.instance;
      final insights = repo.getAiInsights();
      expect(insights.length, greaterThanOrEqualTo(3));
      for (final insight in insights) {
        expect(insight.title.isNotEmpty, isTrue);
        expect(insight.summary.isNotEmpty, isTrue);
        expect(insight.isSimulated, isTrue);
      }
    });

    test('Register student creates typed record and updates stats', () {
      final repo = AdminRepository.instance;
      final initialCount = repo.totalStudentsCount;
      final initialRoomCount = repo.getStudentCountInClassroom('class_1');

      final newStudent = AdminStudentModel(
        id: 'new_student_crud_1',
        studentDisplayId: 'SN-777',
        fullName: 'Kavisha Senanayake',
        dateOfBirth: DateTime(2022, 4, 15),
        gender: 'Girl',
        parentGuardianId: 'guardian_777',
        parentName: 'Mrs. Priyanthi Senanayake',
        relationship: 'Mother',
        parentPhone: '+94 77 999 8888',
        parentEmail: 'priyanthi@example.com',
        classroomId: 'class_1',
        classroomName: 'Little Explorers',
        enrollmentDate: DateTime.now(),
        status: StudentEnrollmentStatus.active,
        emergencyContact: '+94 77 999 8888',
        secondaryEmergencyContact: '+94 11 222 3333',
        bloodGroup: 'B+',
        allergiesDietary: const ['Peanuts'],
        avatarEmoji: '👧',
        emergencyNotes: 'Carry EpiPen in nursery bag',
        notes: 'Enjoys finger painting',
      );

      final err = repo.addStudent(newStudent);
      expect(err, isNull);
      expect(repo.totalStudentsCount, initialCount + 1);
      expect(repo.getStudentCountInClassroom('class_1'), initialRoomCount + 1);

      // Verify Read / lookup
      final retrieved = repo.getStudentById('new_student_crud_1');
      expect(retrieved, isNotNull);
      expect(retrieved!.fullName, 'Kavisha Senanayake');
      expect(retrieved.relationship, 'Mother');
      expect(retrieved.allergiesDietary, contains('Peanuts'));
    });

    test('Edit student updates details and preserves student ID', () {
      final repo = AdminRepository.instance;
      final existing = repo.students.first;

      final updated = existing.copyWith(
        fullName: 'Amaya Updated Perera',
        relationship: 'Father',
        parentPhone: '+94 77 555 4444',
      );

      final err = repo.updateStudent(updated);
      expect(err, isNull);

      final retrieved = repo.getStudentById(existing.id);
      expect(retrieved?.fullName, 'Amaya Updated Perera');
      expect(retrieved?.studentDisplayId, existing.studentDisplayId);
      expect(retrieved?.relationship, 'Father');
    });

    test('Changing classroom recalculates room occupancy across both classrooms', () {
      final repo = AdminRepository.instance;
      final student = repo.students.firstWhere((s) => s.classroomId == 'class_1');
      final c1Before = repo.getStudentCountInClassroom('class_1');
      final c2Before = repo.getStudentCountInClassroom('class_2');

      final transferred = student.copyWith(
        classroomId: 'class_2',
        classroomName: 'Tiny Sprouts',
      );
      final err = repo.updateStudent(transferred);
      expect(err, isNull);

      expect(repo.getStudentCountInClassroom('class_1'), c1Before - 1);
      expect(repo.getStudentCountInClassroom('class_2'), c2Before + 1);
    });

    test('Search and filter students works across name, ID, and classroom', () {
      final repo = AdminRepository.instance;
      final all = repo.getFilteredStudents();
      expect(all.length, repo.totalStudentsCount);

      // Search by partial name
      final searchByName = repo.getFilteredStudents(query: repo.students.first.fullName.substring(0, 3));
      expect(searchByName.isNotEmpty, isTrue);

      // Search by display ID
      final searchById = repo.getFilteredStudents(query: repo.students.first.studentDisplayId);
      expect(searchById.any((s) => s.id == repo.students.first.id), isTrue);

      // Filter by classroom
      final roomFiltered = repo.getFilteredStudents(classroomId: 'class_1');
      for (final s in roomFiltered) {
        expect(s.classroomId, 'class_1');
      }

      // Filter by inactive status
      final inactiveOnly = repo.getFilteredStudents(status: StudentEnrollmentStatus.inactive);
      for (final s in inactiveOnly) {
        expect(s.status, StudentEnrollmentStatus.inactive);
      }
    });

    test('Safely archives student when outstanding fee records exist', () {
      final repo = AdminRepository.instance;
      // Find or assign fee with outstanding balance
      final student = repo.students.first;
      final fee = AdminFeeModel(
        id: 'test_student_outstanding_inv',
        invoiceNumber: 'SN-TEST-OUT-01',
        studentId: student.id,
        studentName: student.fullName,
        classroomId: student.classroomId,
        classroomName: student.classroomName,
        feeType: AdminFeeType.tuition,
        title: 'Outstanding Fee For Integrity Test',
        billingPeriod: 'Nov 2026',
        amount: 25000.0,
        paidAmount: 5000.0,
        dueDate: DateTime(2026, 11, 25),
        status: PaymentStatus.partiallyPaid,
      );
      expect(repo.addFee(fee.copyWith(paidAmount: 0)), isNull);
      expect(repo.recordPayment(fee.id, 5000, 'Cash'), isNull);

      // Deleting with archiveIfHasHistory = true
      final err = repo.deleteStudent(student.id, archiveIfHasHistory: true);
      expect(err, isNull);

      // Student is still in repository, but status is now inactive/archived
      final archived = repo.getStudentById(student.id);
      expect(archived, isNotNull);
      expect(archived?.status, StudentEnrollmentStatus.inactive);

      // Attempting destructive delete should be rejected to protect ledger integrity
      final rejectErr = repo.deleteStudent(student.id, archiveIfHasHistory: false);
      expect(rejectErr, isNotNull);
      expect(rejectErr, contains('outstanding invoice'));
    });

    test('Add staff creates typed record, updates counts, and prevents duplicates', () {
      final repo = AdminRepository.instance;
      final initialStaffCount = repo.totalStaffCount;

      final newStaff = AdminStaffModel(
        id: 'new_staff_crud_1',
        staffDisplayId: 'STF-888',
        fullName: 'Manjula Wickramasinghe',
        title: 'Mrs.',
        jobRole: StaffJobRole.nurseryTeacher,
        email: 'manjula.w@smartnest.lk',
        phone: '+94 77 444 3322',
        joiningDate: DateTime.now(),
        employmentStatus: StaffEmploymentStatus.active,
        avatarEmoji: '👩‍🏫',
        yearsOfExperience: 6,
        bio: 'Montessori early literacy coach.',
        qualifications: const ['Diploma in Early Childhood', 'First Aid Certified'],
      );

      final err = repo.addStaff(newStaff);
      expect(err, isNull);
      expect(repo.totalStaffCount, initialStaffCount + 1);

      // Verify Read lookup
      final retrieved = repo.getStaffById('new_staff_crud_1');
      expect(retrieved, isNotNull);
      expect(retrieved?.fullName, 'Manjula Wickramasinghe');
      expect(retrieved?.jobRole, StaffJobRole.nurseryTeacher);

      // Duplicate email rejection check
      final duplicateStaff = AdminStaffModel(
        id: 'duplicate_staff_test',
        staffDisplayId: 'STF-889',
        fullName: 'Duplicate Person',
        title: 'Mr.',
        jobRole: StaffJobRole.supportStaff,
        email: 'manjula.w@smartnest.lk',
        phone: '+94 77 000 0000',
        joiningDate: DateTime.now(),
      );
      final dupErr = repo.addStaff(duplicateStaff);
      expect(dupErr, isNotNull);
      expect(dupErr, contains('already exists'));
    });

    test('Edit staff updates profile and preserves staff ID', () {
      final repo = AdminRepository.instance;
      final staff = repo.staff.first;

      final updated = staff.copyWith(
        fullName: 'Dr. Sarah Updated Jenkins',
        phone: '+94 11 999 8888',
        yearsOfExperience: 16,
      );
      final err = repo.updateStaff(updated);
      expect(err, isNull);

      final retrieved = repo.getStaffById(staff.id);
      expect(retrieved?.fullName, 'Dr. Sarah Updated Jenkins');
      expect(retrieved?.staffDisplayId, staff.staffDisplayId);
      expect(retrieved?.yearsOfExperience, 16);
    });

    test('Assigning and reassigning staff classrooms updates classroom lead relations', () {
      final repo = AdminRepository.instance;
      final staff = repo.staff.firstWhere((s) => s.jobRole == StaffJobRole.leadTeacher);

      // Reassign to class_2 as primary
      final assignErr = repo.assignStaffClassrooms(
        staff.id,
        ['class_2', 'class_3'],
        primaryClassroomId: 'class_2',
      );
      expect(assignErr, isNull);

      final updatedStaff = repo.getStaffById(staff.id);
      expect(updatedStaff?.assignedClassroomIds, contains('class_2'));
      expect(updatedStaff?.assignedClassroomIds, contains('class_3'));

      // Check classroom lead teacher was updated
      final class2 = repo.getClassroomById('class_2');
      expect(class2?.leadTeacherId, staff.id);
    });

    test('Search and filter staff works across name, ID, role, and category', () {
      final repo = AdminRepository.instance;
      final all = repo.getFilteredStaff();
      expect(all.length, repo.totalStaffCount);

      // Filter by role
      final teachersOnly = repo.getFilteredStaff(categoryFilter: 'teachers');
      for (final t in teachersOnly) {
        expect(t.jobRole.isTeacherRole, isTrue);
      }

      // Filter by active status
      final activeOnly = repo.getFilteredStaff(categoryFilter: 'active');
      for (final s in activeOnly) {
        expect(s.employmentStatus, StaffEmploymentStatus.active);
      }

      // Search by partial name
      final searchResult = repo.getFilteredStaff(query: repo.staff.first.fullName.substring(0, 3));
      expect(searchResult.isNotEmpty, isTrue);
    });
  });

  group('Admin Module - Presentation & Widget Tests', () {
    testWidgets('AdminMainScaffold renders dashboard and 5 navigation tabs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScaffold(),
        ),
      );
      await tester.pumpAndSettle();

      // Top App Bar
      expect(find.text('Nursery Administration'), findsOneWidget);
      expect(find.byKey(const Key('admin_profile_button')), findsOneWidget);
      expect(find.byKey(const Key('admin_logout_button')), findsOneWidget);

      // Bottom Navigation items
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Students'), findsOneWidget);
      expect(find.text('Staff'), findsOneWidget);
      expect(find.text('Rooms'), findsWidgets);
      expect(find.text('Reports'), findsOneWidget);

      // Dashboard content rendered
      expect(find.byType(AdminDashboardScreen), findsOneWidget);
      expect(find.text('Nursery Operations Overview'), findsOneWidget);
      expect(find.text('Enrolled Students'), findsOneWidget);
      expect(find.text('Teaching Staff'), findsOneWidget);
    });

    testWidgets('Tab navigation switches to Student Management cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScaffold(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Students tab
      await tester.tap(find.text('Students'));
      await tester.pumpAndSettle();

      expect(find.byType(StudentManagementScreen), findsOneWidget);
      expect(find.byType(StudentManagementCard), findsWidgets);
      expect(find.byKey(const Key('register_student_fab')), findsOneWidget);
    });

    testWidgets('Tab navigation switches to Staff Management cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScaffold(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Staff'));
      await tester.pumpAndSettle();

      expect(find.byType(StaffManagementScreen), findsOneWidget);
      expect(find.byType(StaffManagementCard), findsWidgets);
      expect(find.byKey(const Key('add_staff_fab')), findsOneWidget);
    });

    testWidgets('Tab navigation switches to Classroom Management cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScaffold(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rooms'));
      await tester.pumpAndSettle();

      expect(find.byType(ClassroomManagementScreen), findsOneWidget);
      expect(find.byType(ClassroomCard), findsWidgets);
      expect(find.byKey(const Key('create_classroom_fab')), findsOneWidget);
    });

    testWidgets('Tab navigation switches to Admin Reports Overview', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScaffold(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();

      expect(find.byType(AdminReportsScreen), findsOneWidget);
      expect(find.text('Enrollment'), findsOneWidget);
      expect(find.text('Staff & Ratios'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('AI Summary & Localized'), findsOneWidget);
    });

    testWidgets('Fee Management screen renders summary cards and fee list', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const FeeManagementScreen(showBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fee Management'), findsWidgets);
      expect(find.text('Total Invoiced'), findsOneWidget);
      expect(find.text('Total Collected'), findsOneWidget);
      expect(find.text('Outstanding Balance'), findsOneWidget);
      await tester.scrollUntilVisible(find.byType(FeeSummaryCard), 300, scrollable: find.byType(Scrollable).first);
      expect(find.byType(FeeSummaryCard), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Reports screen renders localized Sinhala and Tamil sections', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: AdminReportsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Tap AI Summary & Localized tab
      await tester.tap(find.text('AI Summary & Localized'));
      await tester.pumpAndSettle();

      expect(find.text('AI Nursery Executive Forecast'), findsOneWidget);
      expect(find.text('Localized Administrative Notices'), findsOneWidget);
      expect(find.text('සිංහල (Sinhala Official Notice)'), findsOneWidget);
      expect(find.text('தமிழ் (Tamil Official Notice)'), findsOneWidget);
    });

    testWidgets('Admin screens render on compact 320x568 screen with 0 overflows', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScaffold(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('StudentManagementScreen renders header, overview cards, and opens registration form', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: StudentManagementScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Screen Header
      expect(find.text('Student Management'), findsOneWidget);
      expect(find.text("Every child's journey starts here! Track registrations, classroom rosters, and nursery profiles."), findsOneWidget);
      expect(find.text('Add Student'), findsOneWidget);

      // Overview Summary Cards
      expect(find.text('Total Students'), findsOneWidget);
      expect(find.text('Active Enrollments'), findsOneWidget);
      expect(find.text('New This Month'), findsOneWidget);
      expect(find.text('Inactive / Archived'), findsOneWidget);

      // Floating Action Button
      expect(find.byKey(const Key('register_student_fab')), findsOneWidget);

      // Tap Register Student FAB to open bottom sheet
      await tester.tap(find.byKey(const Key('register_student_fab')));
      await tester.pumpAndSettle();

      // Modal sections
      expect(find.text('Register New Student'), findsOneWidget);
      expect(find.text('1. Personal Information'), findsOneWidget);
      expect(find.text('2. Guardian Information'), findsOneWidget);
      expect(find.text('3. Nursery Information'), findsOneWidget);
      expect(find.text('4. Health & Additional Notes'), findsOneWidget);
      expect(find.text('Complete Registration'), findsOneWidget);
    });

    testWidgets('StaffManagementScreen renders header, overview cards, and opens staff registration form', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: StaffManagementScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Screen Header
      expect(find.text('Teachers & Staff'), findsOneWidget);
      expect(find.text('Meet the people who make learning special! Manage nursery educators, classroom allocations, and staff records.'), findsOneWidget);
      expect(find.text('Add Staff'), findsWidgets);

      // Overview Cards
      expect(find.text('Total Staff'), findsOneWidget);
      expect(find.text('Active Teachers'), findsOneWidget);
      expect(find.text('Other Staff'), findsOneWidget);
      expect(find.text('Unassigned Teachers'), findsOneWidget);

      // Floating Action Button
      expect(find.byKey(const Key('add_staff_fab')), findsOneWidget);

      // Tap Add Staff FAB to open form
      await tester.tap(find.byKey(const Key('add_staff_fab')));
      await tester.pumpAndSettle();

      // Modal sections
      expect(find.text('Add Staff Member'), findsOneWidget);
      expect(find.text('1. Personal Information'), findsOneWidget);
      expect(find.text('2. Employment Information'), findsOneWidget);
      expect(find.text('3. Classroom Assignment'), findsOneWidget);
      expect(find.text('4. Qualifications & Notes'), findsOneWidget);
      expect(find.text('Complete Staff Registration'), findsOneWidget);
    });

    testWidgets('ClassroomManagementScreen renders header, overview cards, and opens classroom creation form', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ClassroomManagementScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Screen Header
      expect(find.text('Classroom Management'), findsOneWidget);
      expect(find.text("A happy place for every little learner! Organize learning environments, balance student-teacher ratios, and track room capacities."), findsOneWidget);
      expect(find.text('Add Classroom'), findsWidgets);

      // Overview Summary Cards
      expect(find.text('Total Classrooms'), findsOneWidget);
      expect(find.text('Active Classrooms'), findsOneWidget);
      expect(find.text('Total Available Places'), findsOneWidget);
      expect(find.text('Unassigned Classrooms'), findsOneWidget);

      // FAB
      expect(find.byKey(const Key('add_classroom_fab')), findsOneWidget);

      // Tap FAB to open Create Classroom form
      await tester.tap(find.byKey(const Key('add_classroom_fab')));
      await tester.pumpAndSettle();

      expect(find.text('Create Classroom'), findsWidgets);
      expect(find.text('Classroom Icon'), findsOneWidget);
      expect(find.text('Classroom Name'), findsOneWidget);
      expect(find.text('Room Number'), findsOneWidget);
      expect(find.text('Total Capacity'), findsOneWidget);
    });

    testWidgets('ClassroomManagementScreen renders on 320x568 without overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ClassroomManagementScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    test('Classroom student transfer verifies capacity and updates associations', () {
      final repo = AdminRepository.instance;
      // Get a student in class_1
      final student = repo.students.firstWhere((s) => s.classroomId == 'class_1');
      expect(student.classroomId, 'class_1');

      // Transfer to class_2
      final err = repo.transferStudent(student.id, 'class_2');
      expect(err, isNull);

      final updatedStudent = repo.getStudentById(student.id);
      expect(updatedStudent?.classroomId, 'class_2');
      expect(updatedStudent?.classroomName, 'Tiny Sprouts');
    });

    test('Assigning lead teacher synchronizes teacher record', () {
      final repo = AdminRepository.instance;
      // Assign staff_3 as lead in class_1
      final err = repo.assignLeadTeacherToClassroom('class_1', 'staff_3');
      expect(err, isNull);

      final cls = repo.getClassroomById('class_1');
      expect(cls?.leadTeacherId, 'staff_3');

      final staff3 = repo.getStaffById('staff_3');
      expect(staff3?.assignedClassroomIds.contains('class_1'), isTrue);
    });

    test('Classroom filtering by category works as expected', () {
      final repo = AdminRepository.instance;
      final activeRooms = repo.getFilteredClassrooms(categoryFilter: 'active');
      expect(activeRooms.every((c) => c.status == ClassroomStatus.active), isTrue);

      final placesRooms = repo.getFilteredClassrooms(categoryFilter: 'availablePlaces');
      expect(placesRooms.every((c) => repo.getAvailableSpotsInClassroom(c.id) > 0), isTrue);
    });
  });
}
