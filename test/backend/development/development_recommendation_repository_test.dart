import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';
import 'package:smartnest/features/development/data/repositories/development_recommendation_repository.dart';
import 'package:smartnest/features/development/data/repositories/scoped_development_repository.dart';

void main() {
  group('RecommendationSafetyValidator', () {
    test('identifies prohibited diagnostic and clinical terms with word boundaries', () {
      expect(
        RecommendationSafetyValidator.isSafe('Child shows severe autism signs'),
        isFalse,
      );
      expect(
        RecommendationSafetyValidator.isSafe('May have ADHD deficit'),
        isFalse,
      );
      expect(
        RecommendationSafetyValidator.isSafe('Development is delayed'),
        isFalse,
      );
      expect(
        RecommendationSafetyValidator.isSafe('Clinical disorder observed'),
        isFalse,
      );
      expect(
        RecommendationSafetyValidator.isSafe('Shows atypical development'),
        isFalse,
      );
      expect(
        RecommendationSafetyValidator.isSafe('Suspected dyslexia or dyspraxia'),
        isFalse,
      );
      expect(
        RecommendationSafetyValidator.isSafe('Assessing mental age and iq'),
        isFalse,
      );
      expect(
        RecommendationSafetyValidator.isSafe(
          'Behavior problem during group circle',
        ),
        isFalse,
      );

      // Safe, strengths-based phrases
      expect(
        RecommendationSafetyValidator.isSafe(
          'Enjoys exploring vibrant water colors',
        ),
        isTrue,
      );
      expect(
        RecommendationSafetyValidator.isSafe(
          'Building tall wooden towers with friends',
        ),
        isTrue,
      );
      expect(
        RecommendationSafetyValidator.isSafe(
          'Expanding vocabulary during storytime',
        ),
        isTrue,
      );
      expect(
        RecommendationSafetyValidator.isSafe(
          'Practicing gross motor coordination',
        ),
        isTrue,
      );
    });

    test(
      'ensureSafe throws RecommendationSafetyException on prohibited terms',
      () {
        expect(
          () => RecommendationSafetyValidator.ensureSafe(
            'Diagnosis indicates delay',
          ),
          throwsA(
            isA<RecommendationSafetyException>().having(
              (e) => e.prohibitedTerm,
              'prohibitedTerm',
              anyOf('diagnosis', 'delay'),
            ),
          ),
        );
      },
    );

    test('model constructor validates diagnostic safety on creation', () {
      expect(
        () => DevelopmentLearningRecommendation(
          id: 'rec-test',
          studentId: 'student-1',
          nurseryId: 'nursery-1',
          title: 'Managing ADHD in Classroom',
          description: 'Safe description',
          homeFollowUpActivity: 'Safe activity',
          category: DevelopmentCategoryType.cognitiveExploration,
          parentExplanation: 'Safe explanation',
        ),
        throwsA(isA<RecommendationSafetyException>()),
      );

      expect(
        () => DevelopmentLearningRecommendation(
          id: 'rec-test-2',
          studentId: 'student-1',
          nurseryId: 'nursery-1',
          title: 'Color Exploration Quest',
          description: 'Child shows delayed speech patterns',
          homeFollowUpActivity: 'Safe activity',
          category: DevelopmentCategoryType.communicationAndLanguage,
          parentExplanation: 'Safe explanation',
        ),
        throwsA(isA<RecommendationSafetyException>()),
      );
    });
  });

  group('DevelopmentRecommendationRepository - Source Mapping & Determinism', () {
    late _FakeStudentStore studentStore;
    late _FakeRecommendationStore recommendationStore;

    setUp(() {
      studentStore = _FakeStudentStore(
        students: [
          {
            'id': 'student-1',
            'nurseryId': 'nursery-1',
            'classroomId': 'class-1',
            'guardianUids': ['parent-uid'],
            'profile': {'fullName': 'Amaya Perera'},
          },
        ],
        observations: [
          {
            'id': 'obs-1',
            'studentId': 'student-1',
            'nurseryId': 'nursery-1',
            'title': 'Leaves & Clay Modeling',
            'domain': 'Creativity & Imagination',
            'categories': ['Creativity & Imagination'],
            'observedInterests': ['Clay', 'Nature leaves'],
            'observationNotes':
                'CONFIDENTIAL: Teacher internal evaluation notes',
            'reviewStatus': 'published',
            'observedAt': '2026-03-01T10:00:00Z',
          },
          {
            'id': 'obs-2',
            'studentId': 'student-1',
            'nurseryId': 'nursery-1',
            'title': 'Expressive Puppet Conversation',
            'domain': 'Communication & Language',
            'categories': ['Communication & Language'],
            'observedInterests': ['Puppets', 'Storytelling'],
            'observationNotes': 'INTERNAL NOTE: Needs quiet corner reassurance',
            'reviewStatus': 'published',
            'observedAt': '2026-03-02T11:00:00Z',
          },
        ],
      );

      recommendationStore = _FakeRecommendationStore(
        homeActivitySuggestions: [
          {
            'id': 'sugg-art-1',
            'nurseryId': 'nursery-1',
            'category': 'creativityAndImagination',
            'title': 'Clay Nature Sculpting at Home',
            'description':
                'Continue sculpting natural forms using playdough or clay.',
            'followUp':
                'Collect leaves and press them into clay tiles together.',
            'materials': ['Playdough or non-toxic clay', 'Fallen leaves'],
            'steps': [
              'Roll clay flat',
              'Press leaf texture gently',
              'Admire the leaf pattern',
            ],
            'durationMinutes': 20,
            'published': true,
          },
          {
            'id': 'sugg-comm-1',
            'nurseryId': 'nursery-1',
            'category': 'communicationAndLanguage',
            'title': 'Family Puppet Dialogues',
            'description':
                'Use sock puppets to act out daily routines and emotions.',
            'followUp':
                'Create simple paper bag or sock puppets for bedtime stories.',
            'materials': ['Clean socks', 'Buttons or markers'],
            'steps': [
              'Draw puppet faces',
              'Take turns speaking in playful puppet voices',
            ],
            'durationMinutes': 15,
            'published': true,
          },
        ],
        aiResults: [
          {
            'id': 'ai-result-101',
            'nurseryId': 'nursery-1',
            'studentId': 'student-1',
            'title': 'Imaginative Story World Explorer',
            'sanitizedOutput': 'Amaya displays rich curiosity during creative arts and storytelling.',
            'homeFollowUpActivity':
                'Create a shared mini comic book using crayons.',
            'category': 'creativityAndImagination',
            'modelUsed': 'gemini-3.8-flash',
            'reviewed': true,
            'reviewedBy': 'teacher-uid',
            'reviewedAt': '2026-03-05T12:00:00Z',
            'isEducatorEdited': false,
          },
        ],
      );
    });

    test('deterministically maps observed interests to approved suggestions and reviewed AI results', () async {
      final repo = DevelopmentRecommendationRepository(
        identityProvider: _FakeIdentityProvider(
          VerifiedDevelopmentIdentity(
            uid: 'teacher-uid',
            nurseryId: 'nursery-1',
            role: DevelopmentAccessRole.teacher,
            assignedClassroomIds: ['class-1'],
          ),
        ),
        studentStore: studentStore,
        recommendationStore: recommendationStore,
      );

      final recommendations = await repo.getRecommendations('student-1');
      expect(recommendations, isNotEmpty);

      // Verify AI result mapping
      final aiRec = recommendations.firstWhere(
        (r) => r.attribution?.aiResultId == 'ai-result-101',
      );
      expect(aiRec.title, equals('Imaginative Story World Explorer'));
      expect(aiRec.attribution?.modelUsed, equals('gemini-3.8-flash'));
      expect(aiRec.attribution?.reviewedBy, equals('teacher-uid'));
      expect(aiRec.sourceObservationIds, contains('obs-1'));
      expect(
        aiRec.supportingCategories,
        contains(DevelopmentCategoryType.creativityAndImagination),
      );

      // Verify home activity suggestion mapping
      final suggRec = recommendations.firstWhere((r) => r.id == 'sugg-art-1');
      expect(suggRec.title, equals('Clay Nature Sculpting at Home'));
      expect(
        suggRec.category,
        equals(DevelopmentCategoryType.creativityAndImagination),
      );
      expect(suggRec.sourceObservationIds, contains('obs-1'));
    });

    test('excludes unreviewed or unsafe AI results automatically', () async {
      recommendationStore.aiResults.add({
        'id': 'ai-unsafe-1',
        'nurseryId': 'nursery-1',
        'studentId': 'student-1',
        'title': 'Behavioral Deficit Assessment',
        'sanitizedOutput':
            'Child exhibits severe attention deficit and delayed coordination.',
        'homeFollowUpActivity': 'Clinical referral recommended.',
        'category': 'cognitiveExploration',
        'reviewed': true,
      });

      final repo = DevelopmentRecommendationRepository(
        identityProvider: _FakeIdentityProvider(
          VerifiedDevelopmentIdentity(
            uid: 'teacher-uid',
            nurseryId: 'nursery-1',
            role: DevelopmentAccessRole.teacher,
            assignedClassroomIds: ['class-1'],
          ),
        ),
        studentStore: studentStore,
        recommendationStore: recommendationStore,
      );

      final recs = await repo.getRecommendations('student-1');
      final hasUnsafe = recs.any(
        (r) => r.id == 'ai-unsafe-1' || r.description.contains('deficit'),
      );
      expect(hasUnsafe, isFalse);
    });
  });

  group('DevelopmentRecommendationRepository - Parent Privacy & Empty State', () {
    late _FakeStudentStore studentStore;
    late _FakeRecommendationStore recommendationStore;

    setUp(() {
      studentStore = _FakeStudentStore(
        students: [
          {
            'id': 'student-1',
            'nurseryId': 'nursery-1',
            'classroomId': 'class-1',
            'guardianUids': ['parent-uid'],
            'profile': {'fullName': 'Amaya Perera'},
          },
        ],
        observations: [
          {
            'id': 'obs-draft-1',
            'studentId': 'student-1',
            'nurseryId': 'nursery-1',
            'title': 'Private sensory note',
            'domain': 'Emotional Expression',
            'categories': ['Emotional Expression'],
            'observedInterests': ['Quiet corner'],
            'observationNotes': 'INTERNAL NOTE: Child experienced emotional tantrum during transition',
            'reviewStatus': 'draft',
            'observedAt': '2026-03-01T09:00:00Z',
          },
        ],
      );

      recommendationStore = _FakeRecommendationStore();
    });

    test(
      'hides internal educator notes and unpublished observations from parents',
      () async {
        final parentRepo = DevelopmentRecommendationRepository(
          identityProvider: _FakeIdentityProvider(
            VerifiedDevelopmentIdentity(
              uid: 'parent-uid',
              nurseryId: 'nursery-1',
              role: DevelopmentAccessRole.parent,
            ),
          ),
          studentStore: studentStore,
          recommendationStore: recommendationStore,
        );

        final recs = await parentRepo.getRecommendations('student-1');
        expect(recs, isNotEmpty);

        for (final rec in recs) {
          // Must never leak teacher private notes
          expect(rec.description.contains('tantrum'), isFalse);
          expect(rec.parentExplanation.contains('tantrum'), isFalse);
          expect(rec.parentExplanation.contains('INTERNAL NOTE'), isFalse);
          expect(rec.description.contains('INTERNAL NOTE'), isFalse);
        }
      },
    );

    test('returns safe foundational recommendations when observation set is empty or draft-only', () async {
      final parentRepo = DevelopmentRecommendationRepository(
        identityProvider: _FakeIdentityProvider(
          VerifiedDevelopmentIdentity(
            uid: 'parent-uid',
            nurseryId: 'nursery-1',
            role: DevelopmentAccessRole.parent,
          ),
        ),
        studentStore: studentStore,
        recommendationStore: recommendationStore,
      );

      final recs = await parentRepo.getRecommendations('student-1');
      expect(recs.length, greaterThanOrEqualTo(2));
      expect(recs.first.id, equals('foundational-art'));
      expect(recs[1].id, equals('foundational-reading'));
      expect(recs.first.sourceObservationIds, isEmpty);
      expect(recs.first.isPublished, isTrue);
    });

    test('parent explanation articulates supporting categories without leaking observation notes', () async {
      studentStore.observations.add({
        'id': 'obs-pub-1',
        'studentId': 'student-1',
        'nurseryId': 'nursery-1',
        'title': 'Block Castle Construction',
        'domain': 'Cognitive Exploration',
        'categories': ['Cognitive Exploration'],
        'observedInterests': ['Geometry', 'Blocks'],
        'observationNotes':
            'STRICTLY CONFIDENTIAL: Struggled with sharing blue cylinder',
        'reviewStatus': 'published',
        'observedAt': '2026-03-03T10:00:00Z',
      });

      final parentRepo = DevelopmentRecommendationRepository(
        identityProvider: _FakeIdentityProvider(
          VerifiedDevelopmentIdentity(
            uid: 'parent-uid',
            nurseryId: 'nursery-1',
            role: DevelopmentAccessRole.parent,
          ),
        ),
        studentStore: studentStore,
        recommendationStore: recommendationStore,
      );

      final recs = await parentRepo.getRecommendations('student-1');
      final blockRec = recs.firstWhere(
        (r) => r.category == DevelopmentCategoryType.cognitiveExploration,
      );

      expect(blockRec.parentExplanation, contains('Cognitive Exploration'));
      expect(blockRec.parentExplanation, contains('Block Castle Construction'));
      expect(blockRec.parentExplanation.contains('CONFIDENTIAL'), isFalse);
      expect(
        blockRec.parentExplanation.contains('Struggled with sharing'),
        isFalse,
      );
      expect(blockRec.description.contains('CONFIDENTIAL'), isFalse);
    });
  });

  group(
    'DevelopmentRecommendationRepository - Educator Editing & Attribution',
    () {
      late _FakeStudentStore studentStore;
      late _FakeRecommendationStore recommendationStore;

      setUp(() {
        studentStore = _FakeStudentStore(
          students: [
            {
              'id': 'student-1',
              'nurseryId': 'nursery-1',
              'classroomId': 'class-1',
              'guardianUids': ['parent-uid'],
              'profile': {'fullName': 'Amaya Perera'},
            },
          ],
          observations: [],
        );

        recommendationStore = _FakeRecommendationStore(
          savedRecommendations: {
            'rec-ai-1': {
              'id': 'rec-ai-1',
              'studentId': 'student-1',
              'nurseryId': 'nursery-1',
              'title': 'Original AI Story Journey',
              'description':
                  'AI generated preliminary text about sensory play.',
              'homeFollowUpActivity': 'Try drawing shapes at home.',
              'category': 'creativityAndImagination',
              'attribution': {
                'modelUsed': 'gemini-3.8-flash',
                'aiResultId': 'ai-orig-1',
                'reviewedBy': 'ai-system',
                'reviewedAt': '2026-03-01T10:00:00Z',
                'isEducatorEdited': false,
              },
              'isApproved': false,
              'isPublished': false,
            },
          },
        );
      });

      test(
        'authorized educator can edit recommendation and records attribution',
        () async {
          final teacherRepo = DevelopmentRecommendationRepository(
            identityProvider: _FakeIdentityProvider(
              VerifiedDevelopmentIdentity(
                uid: 'teacher-uid',
                nurseryId: 'nursery-1',
                role: DevelopmentAccessRole.teacher,
                assignedClassroomIds: ['class-1'],
              ),
            ),
            studentStore: studentStore,
            recommendationStore: recommendationStore,
          );

          final edited = await teacherRepo.editRecommendation(
            recommendationId: 'rec-ai-1',
            studentId: 'student-1',
            updatedTitle: 'Curated Sensory Clay Adventure',
            updatedDescription:
                'Teacher personalized reflection celebrating clay exploration.',
            updatedFollowUp: 'Roll coils together to form animal shapes.',
          );

          expect(edited.title, equals('Curated Sensory Clay Adventure'));
          expect(
            edited.description,
            equals(
              'Teacher personalized reflection celebrating clay exploration.',
            ),
          );
          expect(edited.attribution?.isEducatorEdited, isTrue);
          expect(edited.attribution?.reviewedBy, equals('teacher-uid'));
          expect(
            edited.attribution?.originalAiText,
            equals('AI generated preliminary text about sensory play.'),
          );
        },
      );

      test('educator editing rejects prohibited diagnostic terms', () async {
        final teacherRepo = DevelopmentRecommendationRepository(
          identityProvider: _FakeIdentityProvider(
            VerifiedDevelopmentIdentity(
              uid: 'teacher-uid',
              nurseryId: 'nursery-1',
              role: DevelopmentAccessRole.teacher,
              assignedClassroomIds: ['class-1'],
            ),
          ),
          studentStore: studentStore,
          recommendationStore: recommendationStore,
        );

        expect(
          () => teacherRepo.editRecommendation(
            recommendationId: 'rec-ai-1',
            studentId: 'student-1',
            updatedTitle: 'Addressing Motor Impairment & Delay',
            updatedDescription: 'Sensory activities for motor deficit.',
            updatedFollowUp: 'Safe follow up',
          ),
          throwsA(isA<RecommendationSafetyException>()),
        );
      });

      test(
        'parent is unauthorized to edit or approve recommendations',
        () async {
          final parentRepo = DevelopmentRecommendationRepository(
            identityProvider: _FakeIdentityProvider(
              VerifiedDevelopmentIdentity(
                uid: 'parent-uid',
                nurseryId: 'nursery-1',
                role: DevelopmentAccessRole.parent,
              ),
            ),
            studentStore: studentStore,
            recommendationStore: recommendationStore,
          );

          expect(
            () => parentRepo.editRecommendation(
              recommendationId: 'rec-ai-1',
              studentId: 'student-1',
              updatedTitle: 'Parent attempt to edit',
              updatedDescription: 'Parent description',
              updatedFollowUp: 'Parent follow up',
            ),
            throwsA(isA<StateError>()),
          );

          expect(
            () => parentRepo.approveRecommendation('rec-ai-1', 'student-1'),
            throwsA(isA<StateError>()),
          );
        },
      );

      test(
        'approving recommendation sets isApproved and isPublished to true',
        () async {
          final teacherRepo = DevelopmentRecommendationRepository(
            identityProvider: _FakeIdentityProvider(
              VerifiedDevelopmentIdentity(
                uid: 'teacher-uid',
                nurseryId: 'nursery-1',
                role: DevelopmentAccessRole.teacher,
                assignedClassroomIds: ['class-1'],
              ),
            ),
            studentStore: studentStore,
            recommendationStore: recommendationStore,
          );

          final approved = await teacherRepo.approveRecommendation(
            'rec-ai-1',
            'student-1',
          );
          expect(approved.isApproved, isTrue);
          expect(approved.isPublished, isTrue);
        },
      );
    },
  );

  group(
    'DevelopmentRecommendationRepository - Input Validation & Authorization',
    () {
      test('throws ArgumentError on empty studentId', () async {
        final repo = DevelopmentRecommendationRepository(
          identityProvider: _FakeIdentityProvider(
            VerifiedDevelopmentIdentity(
              uid: 'teacher-1',
              nurseryId: 'nursery-1',
              role: DevelopmentAccessRole.teacher,
              assignedClassroomIds: ['class-1'],
            ),
          ),
          studentStore: _FakeStudentStore(students: []),
          recommendationStore: _FakeRecommendationStore(),
        );

        expect(() => repo.getRecommendations(''), throwsArgumentError);
        expect(() => repo.getRecommendations('   '), throwsArgumentError);
      });

      test('throws StateError when user is unauthorized for student', () async {
        final repo = DevelopmentRecommendationRepository(
          identityProvider: _FakeIdentityProvider(
            VerifiedDevelopmentIdentity(
              uid: 'teacher-1',
              nurseryId: 'nursery-1',
              role: DevelopmentAccessRole.teacher,
              assignedClassroomIds: ['class-1'],
            ),
          ),
          studentStore: _FakeStudentStore(
            students: [
              {
                'id': 'student-diff-class',
                'nurseryId': 'nursery-1',
                'classroomId': 'class-999', // Teacher not in class-999
                'guardianUids': [],
              },
            ],
          ),
          recommendationStore: _FakeRecommendationStore(),
        );

        expect(
          () => repo.getRecommendations('student-diff-class'),
          throwsA(isA<StateError>()),
        );
      });
    },
  );
}

// ---------------------------------------------------------------------------
// Test Fakes
// ---------------------------------------------------------------------------

class _FakeIdentityProvider implements DevelopmentIdentityProvider {
  final VerifiedDevelopmentIdentity _identity;

  _FakeIdentityProvider(this._identity);

  @override
  Future<VerifiedDevelopmentIdentity> verifiedIdentity() async => _identity;
}

class _FakeStudentStore implements DevelopmentDocumentStore {
  final List<Map<String, dynamic>> students;
  final List<Map<String, dynamic>> observations;

  _FakeStudentStore({this.students = const [], this.observations = const []});

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedStudents(
    VerifiedDevelopmentIdentity identity,
  ) async {
    return students.where((s) {
      if (s['nurseryId'] != identity.nurseryId) return false;
      if (identity.role == DevelopmentAccessRole.parent) {
        final guardians = s['guardianUids'] as List<dynamic>? ?? [];
        return guardians.contains(identity.uid);
      }
      if (identity.role == DevelopmentAccessRole.teacher) {
        final classId = s['classroomId']?.toString() ?? '';
        return identity.assignedClassroomIds.contains(classId);
      }
      return identity.role == DevelopmentAccessRole.admin;
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedObservations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    return observations.where((obs) {
      if (obs['studentId'] != studentId) return false;
      if (obs['nurseryId'] != identity.nurseryId) return false;
      return true;
    }).toList();
  }

  @override
  Future<DevelopmentObservationPage> readObservationPage(
    VerifiedDevelopmentIdentity identity,
    DevelopmentObservationQuery query,
  ) async {
    return const DevelopmentObservationPage(records: [], nextCursor: null);
  }
}

class _FakeRecommendationStore
    implements DevelopmentRecommendationDocumentStore {
  final List<Map<String, dynamic>> homeActivitySuggestions;
  final List<Map<String, dynamic>> aiResults;
  final Map<String, Map<String, dynamic>> savedRecommendations;

  _FakeRecommendationStore({
    List<Map<String, dynamic>>? homeActivitySuggestions,
    List<Map<String, dynamic>>? aiResults,
    Map<String, Map<String, dynamic>>? savedRecommendations,
  }) : homeActivitySuggestions = homeActivitySuggestions ?? [],
       aiResults = aiResults ?? [],
       savedRecommendations = savedRecommendations ?? {};

  @override
  Future<List<Map<String, dynamic>>> readApprovedHomeActivitySuggestions(
    VerifiedDevelopmentIdentity identity, {
    DevelopmentCategoryType? category,
  }) async {
    return homeActivitySuggestions.where((sugg) {
      if (sugg['nurseryId'] != identity.nurseryId) return false;
      if (sugg['published'] != true) return false;
      if (category != null && sugg['category'] != category.name) return false;
      return true;
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readReviewedAiResults(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    return aiResults.where((ai) {
      if (ai['nurseryId'] != identity.nurseryId) return false;
      if (ai['studentId'] != studentId) return false;
      if (ai['reviewed'] != true) return false;
      return true;
    }).toList();
  }

  @override
  Future<Map<String, dynamic>> saveRecommendation(
    VerifiedDevelopmentIdentity identity,
    String recommendationId,
    Map<String, dynamic> data,
  ) async {
    savedRecommendations[recommendationId] = Map<String, dynamic>.from(data);
    return Map<String, dynamic>.from(savedRecommendations[recommendationId]!);
  }

  @override
  Future<List<Map<String, dynamic>>> readSavedRecommendations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    return savedRecommendations.values.where((r) {
      if (r['studentId'] != studentId) return false;
      if (r['nurseryId'] != identity.nurseryId) return false;
      if (identity.role == DevelopmentAccessRole.parent &&
          r['isPublished'] != true) {
        return false;
      }
      return true;
    }).toList();
  }
}
