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
        dueDate: DateTime(2026, 11, 20),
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
      expect(find.text('Rooms'), findsOneWidget);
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

      expect(find.text('Fee Management'), findsOneWidget);
      expect(find.text('Total Invoiced'), findsOneWidget);
      expect(find.text('Collected'), findsOneWidget);
      expect(find.text('Outstanding'), findsOneWidget);
      expect(find.byType(FeeSummaryCard), findsWidgets);
      expect(find.byKey(const Key('create_invoice_fab')), findsOneWidget);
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
  });
}
