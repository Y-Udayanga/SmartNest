import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/development_models.dart';
import 'scoped_development_repository.dart';

/// Document store interface for approved home activity suggestions and reviewed AI results.
abstract interface class DevelopmentRecommendationDocumentStore {
  /// Reads pre-approved home activity suggestions in the nursery.
  Future<List<Map<String, dynamic>>> readApprovedHomeActivitySuggestions(
    VerifiedDevelopmentIdentity identity, {
    DevelopmentCategoryType? category,
  });

  /// Reads reviewed and approved AI-generated results for the student.
  Future<List<Map<String, dynamic>>> readReviewedAiResults(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  );

  /// Saves a reviewed or educator-edited recommendation.
  Future<Map<String, dynamic>> saveRecommendation(
    VerifiedDevelopmentIdentity identity,
    String recommendationId,
    Map<String, dynamic> data,
  );

  /// Reads saved recommendations for the student.
  Future<List<Map<String, dynamic>>> readSavedRecommendations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  );
}

/// Firestore implementation of [DevelopmentRecommendationDocumentStore].
class FirestoreDevelopmentRecommendationDocumentStore
    implements DevelopmentRecommendationDocumentStore {
  final FirebaseFirestore _firestore;

  FirestoreDevelopmentRecommendationDocumentStore({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<Map<String, dynamic>>> readApprovedHomeActivitySuggestions(
    VerifiedDevelopmentIdentity identity, {
    DevelopmentCategoryType? category,
  }) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('home_activity_suggestions')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('published', isEqualTo: true);

    if (category != null) {
      query = query.where('category', isEqualTo: category.name);
    }

    final snapshot = await query.get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readReviewedAiResults(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    final snapshot = await _firestore
        .collection('ai_results')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('studentId', isEqualTo: studentId)
        .where('reviewed', isEqualTo: true)
        .get();

    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  @override
  Future<Map<String, dynamic>> saveRecommendation(
    VerifiedDevelopmentIdentity identity,
    String recommendationId,
    Map<String, dynamic> data,
  ) async {
    final ref = _firestore.collection('recommendations').doc(recommendationId);
    await ref.set(data, SetOptions(merge: true));
    final snap = await ref.get();
    return {'id': snap.id, ...?snap.data()};
  }

  @override
  Future<List<Map<String, dynamic>>> readSavedRecommendations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('recommendations')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('studentId', isEqualTo: studentId);

    if (identity.role == DevelopmentAccessRole.parent) {
      query = query.where('isPublished', isEqualTo: true);
    }

    final snapshot = await query.get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }
}

/// Repository providing safe, deterministic, source-linked educational recommendation views.
class DevelopmentRecommendationRepository {
  final DevelopmentIdentityProvider identityProvider;
  final DevelopmentDocumentStore studentStore;
  final DevelopmentRecommendationDocumentStore recommendationStore;
  final bool recordedOnly;

  DevelopmentRecommendationRepository({
    required this.identityProvider,
    required this.studentStore,
    required this.recommendationStore,
    this.recordedOnly = false,
  });

  factory DevelopmentRecommendationRepository.firebase({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) {
    return DevelopmentRecommendationRepository(
      recordedOnly: true,
      identityProvider: FirebaseDevelopmentIdentityProvider(auth: auth),
      studentStore: FirestoreDevelopmentDocumentStore(firestore: firestore),
      recommendationStore: FirestoreDevelopmentRecommendationDocumentStore(
        firestore: firestore,
      ),
    );
  }

  /// Retrieves safe, source-linked educational recommendations for [studentId].
  ///
  /// Mappings are deterministic based on observed interests and active categories.
  /// Teacher-private internal notes are strictly omitted from parent-view explanations.
  Future<List<DevelopmentLearningRecommendation>> getRecommendations(
    String studentId,
  ) async {
    if (studentId.trim().isEmpty) {
      throw ArgumentError.value(studentId, 'studentId', 'must not be empty');
    }

    final identity = await identityProvider.verifiedIdentity();
    final student = await _findAuthorizedStudent(identity, studentId);
    final studentName =
        student['profile']?['fullName'] ?? student['fullName'] ?? 'Your child';

    // 1. Check for saved recommendations first
    final savedRecords = await recommendationStore.readSavedRecommendations(
      identity,
      studentId,
    );
    if (savedRecords.isNotEmpty) {
      return savedRecords
          .map((data) => DevelopmentLearningRecommendation.fromMap(data))
          .toList();
    }

    // 2. Read authorized observations
    final rawObservations = await studentStore.readAuthorizedObservations(
      identity,
      studentId,
    );

    // Filter for parent role: ONLY published observations can be used
    final validObservations = rawObservations.where((obs) {
      if (identity.role == DevelopmentAccessRole.parent) {
        return obs['reviewStatus'] == 'published';
      }
      return true;
    }).toList();

    // 3. Handle empty state gracefully with safe foundational recommendations
    if (validObservations.isEmpty) {
      if (recordedOnly) return const [];
      return _buildFoundationalRecommendations(
        studentId: studentId,
        nurseryId: identity.nurseryId,
        studentName: studentName,
      );
    }

    // 4. Extract observed categories and interests from source observations
    final categoryCounts = <DevelopmentCategoryType, int>{};
    final categoryToObsMap =
        <DevelopmentCategoryType, List<Map<String, dynamic>>>{};
    final interestToObsMap = <String, List<String>>{};

    for (final obs in validObservations) {
      final obsId = obs['id']?.toString() ?? '';
      final domain = obs['domain']?.toString() ?? obs['category']?.toString();
      final catList = _stringList(obs['categories']);
      final allCats = <String>[?domain, ...catList];

      for (final catStr in allCats) {
        final cat = DevelopmentCategoryType.fromString(catStr);
        categoryCounts[cat] = (categoryCounts[cat] ?? 0) + 1;
        categoryToObsMap.putIfAbsent(cat, () => []).add(obs);
      }

      final interests = _stringList(obs['observedInterests']);
      for (final interest in interests) {
        final clean = interest.toLowerCase().trim();
        if (clean.isNotEmpty) {
          interestToObsMap.putIfAbsent(clean, () => []).add(obsId);
        }
      }
    }

    // Sort active categories descending by observation count
    final sortedCategories = categoryCounts.keys.toList()
      ..sort((a, b) => categoryCounts[b]!.compareTo(categoryCounts[a]!));

    // 5. Query approved suggestions and reviewed AI results
    final suggestions = await recommendationStore
        .readApprovedHomeActivitySuggestions(identity);
    final aiResults = await recommendationStore.readReviewedAiResults(
      identity,
      studentId,
    );

    final recommendations = <DevelopmentLearningRecommendation>[];

    // Map AI results first if reviewed
    for (final ai in aiResults) {
      final text = ai['sanitizedOutput']?.toString() ?? '';
      // Safety filter check: verify no diagnostic terms
      if (!RecommendationSafetyValidator.isSafe(text)) continue;

      final cat = DevelopmentCategoryType.fromString(
        ai['category']?.toString() ?? '',
      );
      final matchingObs = categoryToObsMap[cat] ?? [];
      final sourceIds = matchingObs
          .map((o) => o['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .take(3)
          .toList();

      final firstObsTitle = matchingObs.isNotEmpty
          ? matchingObs.first['title']?.toString() ?? ''
          : '';

      final parentExplanation = firstObsTitle.isNotEmpty
          ? 'Suggested because $studentName explored ${cat.displayName} experiences such as "$firstObsTitle".'
          : 'Suggested to encourage playful exploration in ${cat.displayName}.';

      recommendations.add(
        DevelopmentLearningRecommendation(
          id: ai['id']?.toString() ?? 'ai-rec-${recommendations.length}',
          studentId: studentId,
          nurseryId: identity.nurseryId,
          title: ai['title']?.toString() ?? 'Classroom Growth Journey',
          description: text,
          homeFollowUpActivity:
              ai['homeFollowUpActivity']?.toString() ??
              'Try open-ended storytelling together at home.',
          category: cat,
          sourceObservationIds: sourceIds,
          supportingCategories: [cat],
          parentExplanation: parentExplanation,
          attribution: RecommendationAiAttribution(
            modelUsed: ai['modelUsed']?.toString() ?? 'gemini-3.8-flash',
            aiResultId: ai['id']?.toString(),
            reviewedBy: ai['reviewedBy']?.toString() ?? 'educator',
            reviewedAt: _parseDateTime(ai['reviewedAt']) ?? DateTime.now(),
            isEducatorEdited: ai['isEducatorEdited'] == true,
            originalAiText: ai['originalAiText']?.toString(),
          ),
          isApproved: true,
          isPublished: true,
        ),
      );
    }

    // Map approved suggestions from observed categories
    for (final cat in sortedCategories) {
      if (recommendations.length >= 4) break;

      final matchingObs = categoryToObsMap[cat] ?? [];
      final sourceObsIds = matchingObs
          .map((o) => o['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .take(3)
          .toList();

      final firstObsTitle = matchingObs.isNotEmpty
          ? matchingObs.first['title']?.toString() ?? ''
          : '';

      // Safe parent explanation: explains categories WITHOUT exposing internal notes!
      final parentExplanation = firstObsTitle.isNotEmpty
          ? 'Suggested because $studentName engaged in ${cat.displayName} experiences such as "$firstObsTitle".'
          : 'Suggested to celebrate $studentName\'s engagement in ${cat.displayName}.';

      // Find matching approved suggestion or default to template
      final matchingSuggestion = suggestions
          .cast<Map<String, dynamic>?>()
          .firstWhere((s) => s?['category'] == cat.name, orElse: () => null);

      if (recordedOnly && matchingSuggestion == null) continue;

      final title =
          matchingSuggestion?['title']?.toString() ?? _defaultTitleFor(cat);
      final followUp =
          matchingSuggestion?['followUp']?.toString() ??
          matchingSuggestion?['instructions']?.toString() ??
          _defaultFollowUpFor(cat);

      // Verify safety
      if (RecommendationSafetyValidator.isSafe(title) &&
          RecommendationSafetyValidator.isSafe(followUp)) {
        recommendations.add(
          DevelopmentLearningRecommendation(
            id: matchingSuggestion?['id']?.toString() ?? 'rec-${cat.name}',
            studentId: studentId,
            nurseryId: identity.nurseryId,
            title: title,
            description:
                matchingSuggestion?['description']?.toString() ??
                'Enjoy playful, relaxed exploration together at home.',
            homeFollowUpActivity: followUp,
            category: cat,
            durationMinutes:
                (matchingSuggestion?['durationMinutes'] as num?)?.toInt() ?? 15,
            materials: _stringList(matchingSuggestion?['materials']),
            steps: _stringList(matchingSuggestion?['steps']),
            sourceObservationIds: sourceObsIds,
            supportingCategories: [cat],
            parentExplanation: parentExplanation,
            isApproved: true,
            isPublished: true,
          ),
        );
      }
    }

    return recommendations;
  }

  /// Allows an authorized educator to edit an educational recommendation.
  ///
  /// Enforces diagnostic safety validation on the updated text and records educator attribution.
  Future<DevelopmentLearningRecommendation> editRecommendation({
    required String recommendationId,
    required String studentId,
    required String updatedTitle,
    required String updatedDescription,
    required String updatedFollowUp,
  }) async {
    final identity = await identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    await _findAuthorizedStudent(identity, studentId);

    // Validate diagnostic safety
    RecommendationSafetyValidator.ensureSafe(updatedTitle, fieldName: 'title');
    RecommendationSafetyValidator.ensureSafe(
      updatedDescription,
      fieldName: 'description',
    );
    RecommendationSafetyValidator.ensureSafe(
      updatedFollowUp,
      fieldName: 'homeFollowUpActivity',
    );

    final existingList = await recommendationStore.readSavedRecommendations(
      identity,
      studentId,
    );
    final existing = existingList.cast<Map<String, dynamic>?>().firstWhere(
      (r) => r?['id'] == recommendationId,
      orElse: () => null,
    );

    final now = DateTime.now();
    final updatedAttribution = RecommendationAiAttribution(
      modelUsed:
          existing?['attribution']?['modelUsed']?.toString() ??
          'gemini-3.8-flash',
      aiResultId: existing?['attribution']?['aiResultId']?.toString(),
      reviewedBy: identity.uid,
      reviewedAt: now,
      isEducatorEdited: true,
      originalAiText: existing?['description']?.toString(),
    );

    final updated = DevelopmentLearningRecommendation(
      id: recommendationId,
      studentId: studentId,
      nurseryId: identity.nurseryId,
      title: updatedTitle.trim(),
      description: updatedDescription.trim(),
      homeFollowUpActivity: updatedFollowUp.trim(),
      category: DevelopmentCategoryType.fromString(
        existing?['category']?.toString() ?? '',
      ),
      sourceObservationIds: _stringList(existing?['sourceObservationIds']),
      supportingCategories:
          (existing?['supportingCategories'] as List<dynamic>?)
              ?.map((e) => DevelopmentCategoryType.fromString(e.toString()))
              .toList() ??
          [],
      parentExplanation:
          existing?['parentExplanation']?.toString() ??
          'Curated by educator ${identity.uid}.',
      attribution: updatedAttribution,
      isApproved: true,
      isPublished: true,
      updatedAt: now,
    );

    final saved = await recommendationStore.saveRecommendation(
      identity,
      recommendationId,
      updated.toFirestoreMap(),
    );

    return DevelopmentLearningRecommendation.fromMap(saved);
  }

  /// Marks a recommendation as approved and published for parent viewing.
  Future<DevelopmentLearningRecommendation> approveRecommendation(
    String recommendationId,
    String studentId,
  ) async {
    final identity = await identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    await _findAuthorizedStudent(identity, studentId);

    final existingList = await recommendationStore.readSavedRecommendations(
      identity,
      studentId,
    );
    final existingData = existingList.cast<Map<String, dynamic>?>().firstWhere(
      (r) => r?['id'] == recommendationId,
      orElse: () => null,
    );

    if (existingData == null) {
      throw StateError('Recommendation $recommendationId was not found.');
    }

    final existing = DevelopmentLearningRecommendation.fromMap(existingData);
    final updated = existing.copyWith(
      isApproved: true,
      isPublished: true,
      updatedAt: DateTime.now(),
    );

    final saved = await recommendationStore.saveRecommendation(
      identity,
      recommendationId,
      updated.toFirestoreMap(),
    );

    return DevelopmentLearningRecommendation.fromMap(saved);
  }

  List<DevelopmentLearningRecommendation> _buildFoundationalRecommendations({
    required String studentId,
    required String nurseryId,
    required String studentName,
  }) {
    return [
      DevelopmentLearningRecommendation(
        id: 'foundational-art',
        studentId: studentId,
        nurseryId: nurseryId,
        title: 'Sensory Texture & Finger Paint Play',
        description: 'Encourage relaxed, hands-on exploration using paper, water, and washable finger paints.',
        homeFollowUpActivity: 'Mix primary colors together and talk about the new colors discovered.',
        category: DevelopmentCategoryType.creativityAndImagination,
        durationMinutes: 15,
        materials: const ['Paper', 'Washable Paints', 'Dabbers'],
        steps: const [
          'Lay out sheets of paper on a washable surface.',
          'Offer two paint colors and explore color mixing freely.',
          'Talk about how the paint feels cool and smooth.',
        ],
        sourceObservationIds: const [],
        supportingCategories: const [
          DevelopmentCategoryType.creativityAndImagination,
        ],
        parentExplanation: 'Foundational home activity to inspire open-ended creative exploration.',
        isApproved: true,
        isPublished: true,
      ),
      DevelopmentLearningRecommendation(
        id: 'foundational-reading',
        studentId: studentId,
        nurseryId: nurseryId,
        title: 'Cozy Picture Book Recount',
        description: 'Share a colorful storybook and encourage conversational turn-taking about the illustrations.',
        homeFollowUpActivity: 'Ask what might happen next on the next page and celebrate enthusiastic ideas.',
        category: DevelopmentCategoryType.communicationAndLanguage,
        durationMinutes: 10,
        materials: const ['Favorite Picture Book'],
        steps: const [
          'Choose a comfortable, quiet reading spot.',
          'Pause on illustrations and ask open-ended questions.',
          'Listen with joy as your child describes what they notice.',
        ],
        sourceObservationIds: const [],
        supportingCategories: const [
          DevelopmentCategoryType.communicationAndLanguage,
        ],
        parentExplanation: 'Foundational home activity to foster language and expressive storytelling.',
        isApproved: true,
        isPublished: true,
      ),
    ];
  }

  Future<Map<String, dynamic>> _findAuthorizedStudent(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    final students = await studentStore.readAuthorizedStudents(identity);
    final student = students.cast<Map<String, dynamic>?>().firstWhere(
      (s) => s?['id'] == studentId,
      orElse: () => null,
    );

    if (student == null) {
      throw StateError(
        'The signed-in user is not authorized for student $studentId.',
      );
    }
    return student;
  }

  Future<void> _requireTeacherOrAdmin(
    VerifiedDevelopmentIdentity identity,
  ) async {
    if (identity.role != DevelopmentAccessRole.teacher &&
        identity.role != DevelopmentAccessRole.admin) {
      throw StateError(
        'Only an authorized teacher or administrator may edit or approve recommendations.',
      );
    }
  }

  String _defaultTitleFor(DevelopmentCategoryType category) {
    switch (category) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return 'Bedtime Storytelling Adventure';
      case DevelopmentCategoryType.socialInteraction:
        return 'Turn-Taking Building Game';
      case DevelopmentCategoryType.emotionalExpression:
        return 'Emotion Puppets & Mirror Play';
      case DevelopmentCategoryType.physicalAndMotor:
        return 'Living Room Obstacle Trail';
      case DevelopmentCategoryType.cognitiveExploration:
        return 'Household Shape & Sorting Quest';
      case DevelopmentCategoryType.creativityAndImagination:
        return 'Nature Leaf & Crayon Rubbing';
      case DevelopmentCategoryType.independence:
        return 'Self-Care Habit Helpers';
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return 'Number Hop & Rhyme Explorer';
    }
  }

  String _defaultFollowUpFor(DevelopmentCategoryType category) {
    switch (category) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return 'Take turns describing what the story characters feel.';
      case DevelopmentCategoryType.socialInteraction:
        return 'Build a communal tower taking turns with blocks.';
      case DevelopmentCategoryType.emotionalExpression:
        return 'Name happy and calm feelings during relaxed moments.';
      case DevelopmentCategoryType.physicalAndMotor:
        return 'Practice gentle balance along a taped line on the carpet.';
      case DevelopmentCategoryType.cognitiveExploration:
        return 'Sort buttons, socks, or blocks by color or size.';
      case DevelopmentCategoryType.creativityAndImagination:
        return 'Make colorful texture prints using leaves collected outdoors.';
      case DevelopmentCategoryType.independence:
        return 'Practice putting on socks or zipping jackets together.';
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return 'Count steps aloud together while walking up stairs.';
    }
  }
}

List<String> _stringList(Object? value) => value is Iterable
    ? value.whereType<String>().where((item) => item.isNotEmpty).toList()
    : const [];

DateTime? _parseDateTime(Object? value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
