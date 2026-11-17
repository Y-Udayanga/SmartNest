import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/admin/data/repositories/admin_account_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/presentation/screens/classroom_management_screen.dart';
import 'package:smartnest/features/admin/presentation/screens/staff_management_screen.dart';
import 'package:smartnest/features/admin/presentation/screens/student_management_screen.dart';
import 'package:smartnest/features/admin/presentation/widgets/admin_scope.dart';

void main() {
  testWidgets(
    'classroom and staff summary cards open the corresponding filtered live lists',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = MockAdminRepository(),
          account = DemoAdminAccountRepository();
      Future<void> pump(Widget child) async {
        await tester.pumpWidget(
          MaterialApp(
            home: AdminScope(repository: repo, account: account, child: child),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pump(const ClassroomManagementScreen());
      await tester.tap(find.text('Active Classrooms'));
      await tester.pumpAndSettle();
      expect(
        find.text('Showing ${repo.activeClassroomsCount} classrooms'),
        findsOneWidget,
      );
      await pump(const StaffManagementScreen());
      await tester.tap(find.text('Active Teachers'));
      await tester.pumpAndSettle();
      final count = repo.activeTeachersCount;
      expect(
        find.text('Showing $count staff member${count == 1 ? '' : 's'}'),
        findsOneWidget,
      );
      await pump(const StudentManagementScreen());
      await tester.tap(find.text('Active Enrollments'));
      await tester.pumpAndSettle();
      final students = repo.activeStudentsCount;
      expect(
        find.text('Showing $students student${students == 1 ? '' : 's'}'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      account.dispose();
      repo.dispose();
    },
  );
}
