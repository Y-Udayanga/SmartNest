import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/main.dart';

void main() {
  testWidgets('SmartNest parent app smoke test', (WidgetTester tester) async {
    // Build our app and trigger frames.
    await tester.pumpWidget(const SmartNestApp(home: ParentMainScaffold()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify that SmartNest branding and greeting are rendered.
    expect(find.text('SmartNest'), findsWidgets);
    expect(find.textContaining('Amaya'), findsWidgets);
  });
}
