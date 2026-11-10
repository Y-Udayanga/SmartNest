import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/communication/data/repositories/mock_communication_repository.dart';
import 'package:smartnest/features/communication/presentation/screens/conversation_inbox_screen.dart';

void main() {
  setUp(() {
    MockCommunicationRepository.instance.resetToDefault();
  });

  testWidgets('parent inbox hides students outside the demo guardian scope', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ConversationInboxScreen(initialRole: UserRole.parent),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const Key('conversation_card_conv_amaya_nethmi')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('conversation_card_conv_kael_sarah')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('conversation_card_conv_liam_nethmi')),
      findsNothing,
    );
    expect(find.text('Liam Silva'), findsNothing);
  });

  testWidgets('teacher inbox hides students outside the assigned classroom', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ConversationInboxScreen(initialRole: UserRole.teacher),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const Key('conversation_card_conv_amaya_nethmi')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('conversation_card_conv_liam_nethmi')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('conversation_card_conv_kael_sarah')),
      findsNothing,
    );
    expect(find.text('Kael Perera'), findsNothing);
  });
}
