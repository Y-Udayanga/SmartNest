import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_result.dart';
import 'package:smartnest/features/ai/presentation/widgets/ai_result_presentation.dart';

void main() {
  testWidgets('lesson overview shows labeled details instead of raw json', (
    tester,
  ) async {
    const content =
        '{"title":"Floor Cushion Color Path","ageRange":"3-4 years","durationMinutes":15,"objectives":["Recognize and name primary colors"],"materials":["Large colorful floor cushions"],"steps":["Arrange large floor cushions across the rug."],"adaptation":"Children who prefer sitting can roll a ball.","safety":"An adult supervises the activity."}';
    final result = AIResult(
      id: 'ai_res_1',
      requestId: 'ai_req_1',
      type: AIFeatureType.teacherCopilot,
      title: 'Floor Cushion Color Path',
      content: content,
      sections: const [
        AIResultSection(heading: 'Age group', body: '3-4 years'),
      ],
      createdAt: DateTime(2026, 11, 21),
      mockStatus: AIMockStatus.generated,
      isSaved: false,
      ownerUserId: 'teacher_1',
      promptSnapshot: 'colors',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AIResultPresentation(result: result),
          ),
        ),
      ),
    );

    expect(find.textContaining('durationMinutes'), findsNothing);
    expect(find.textContaining('{'), findsNothing);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Age group · 3-4 years'), findsOneWidget);
    expect(find.text('Duration · 15 minutes'), findsOneWidget);
    expect(find.text('Recognize and name primary colors'), findsOneWidget);
    expect(find.text('Large colorful floor cushions'), findsOneWidget);
    expect(
      find.text('Arrange large floor cushions across the rug.'),
      findsOneWidget,
    );
    expect(find.text('An adult supervises the activity.'), findsOneWidget);
  });
}
