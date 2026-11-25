import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/config/dashboard_data_policy.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/auth_repository.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/presentation/navigation/ai_feature_pages.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_studio_screen.dart';

void main() {
  testWidgets('live AI routes never open sample family or classroom screens', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    AuthRepositoryProvider.setInstance(MockAuthRepository.instance);
    DashboardDataPolicy.disableFixtures();
    addTearDown(() {
      DashboardDataPolicy.enableFixtures();
      AuthRepositoryProvider.reset();
    });
    AiAccountSession.instance.useTrustedSession();
    AiAccountSession.instance.applyTrustedClaims(
      uid: 'teacher_live',
      roleClaim: 'teacher',
      nurseryClaim: 'nursery_a',
    );
    AIController.instance.reset();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  openAIFeaturePage(context, AIFeatureType.teacherCopilot),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(AIStudioScreen), findsOneWidget);
    expect(find.textContaining('Little Explorers'), findsNothing);
    expect(find.textContaining('Nethmi'), findsNothing);
    expect(find.textContaining('sample content'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
