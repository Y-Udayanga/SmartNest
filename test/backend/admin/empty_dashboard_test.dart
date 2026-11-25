import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_account_repository.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:smartnest/features/admin/presentation/widgets/admin_scope.dart';

class _EmptyAdmin extends AdminRepository {}
class _Account extends AdminAccountRepository {
  @override
  AdminIdentity get identity => const AdminIdentity(uid: 'real-admin', fullName: 'Nursery Owner', email: 'owner@example.com');
  @override
  Future<void> signOut() async {}
}

void main() {
  testWidgets('an empty nursery never shows a perfect collection rate or seeded people', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _EmptyAdmin();
    final account = _Account();
    addTearDown(repository.dispose);
    addTearDown(account.dispose);
    expect(repository.collectionRatePercentage, 0);
    await tester.pumpWidget(MaterialApp(home: AdminScope(
      repository: repository, account: account,
      child: const Scaffold(body: AdminDashboardScreen()),
    )));
    await tester.pumpAndSettle();
    expect(find.text('No invoices recorded'), findsOneWidget);
    expect(find.text('No staff recorded'), findsOneWidget);
    expect(find.text('100% Collection Rate'), findsNothing);
    expect(find.text('Welcome, Nursery Owner'), findsOneWidget);
    expect(find.textContaining('Sarah Jenkins'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
