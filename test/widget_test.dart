import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/main.dart';

void main() {
  testWidgets('SmartNest parent app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SmartNestApp());
    await tester.pumpAndSettle();

    // Verify that the greeting or parent name is rendered.
    expect(find.text('Mr. & Mrs. Perera'), findsOneWidget);
  });
}
