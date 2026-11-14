import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/ai_insight_model.dart';
import 'package:smartnest/features/parent/data/dashboard/parent_dashboard_codec.dart';
import 'package:smartnest/features/parent/data/home/parent_home_activity_codec.dart';
import 'package:smartnest/features/parent/data/home/parent_home_activity_controller.dart';
import 'package:smartnest/features/parent/data/home/parent_home_activity_gateway.dart';
import 'package:smartnest/features/parent/data/models/parent_dashboard_subject.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/data/sources/directory_read.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_home_activity_suggestions_screen.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_scope.dart';

import 'support/memory_parent_directory.dart';

const _amayaId = 'stu_amaya';
const _kaelId = 'stu_kael';
const _noahId = 'stu_noah';
const _parentA = 'parent_a';
const _parentB = 'parent_b';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryParentHomeGateway gateway;
  late ParentHomeActivityController controller;

  setUp(() {
    ParentChildSessionBinding.debugReset();
    gateway = MemoryParentHomeGateway();
    controller = ParentHomeActivityController(
      gateway: gateway,
      authSession: FakeParentAuthSession(uid: _parentA),
    );
  });

  tearDown(() {
    controller.dispose();
    ParentChildSessionBinding.debugReset();
  });

  test('favorites and completion stay on this parent and this child', () async {
    controller.watch(_subject(_amayaId));
    gateway.emitSuggestions([
      _suggestion('garden', 'Garden pots'),
      _suggestion('noah', 'Noah lesson', targetChildId: _noahId),
    ]);
    gateway.emitProgress(_parentA, _amayaId, const []);

    expect(controller.snapshot.activities.map((item) => item.title), [
      'Garden pots',
    ]);

    final favorite = await controller.toggleFavorite('garden');
    expect(favorite?.favorite, isTrue);
    expect(controller.isFavorite('garden'), isTrue);
    expect(gateway.writes.single, '$_parentA|$_amayaId|garden|favorite');

    final completed = await controller.toggleCompleted('garden');
    expect(completed?.completed, isTrue);
    expect(completed?.favorite, isTrue);
    expect(controller.snapshot.activities.single.isCompleted, isTrue);

    final other = ParentHomeActivityController(
      gateway: gateway,
      authSession: FakeParentAuthSession(uid: _parentB),
    );
    addTearDown(other.dispose);
    other.watch(_subject(_amayaId));
    gateway.emitSuggestions([_suggestion('garden', 'Garden pots')]);
    gateway.emitProgress(_parentB, _amayaId, const []);
    expect(other.isFavorite('garden'), isFalse);
    expect(other.isCompleted('garden'), isFalse);

    controller.watch(_subject(_kaelId));
    expect(controller.snapshot.isLoading, isTrue);
    expect(controller.isFavorite('garden'), isFalse);
  });

  test('an offline toggle does not change saved progress', () async {
    controller.watch(_subject(_amayaId));
    gateway.emitSuggestions([_suggestion('garden', 'Garden pots')]);
    gateway.emitProgress(_parentA, _amayaId, const []);
    await controller.toggleFavorite('garden');
    expect(controller.isFavorite('garden'), isTrue);

    gateway.offline = true;
    final next = await controller.toggleFavorite('garden');
    expect(next, isNull);
    expect(controller.isFavorite('garden'), isTrue);
    expect(controller.notice, parentHomeActivityOfflineMessage);
    expect(gateway.stored('$_parentA|$_amayaId|garden')?.favorite, isTrue);
  });

  test('decoder drops drafts, unreviewed AI, and another child', () {
    expect(
      decodeParentHomeSuggestion(
        document: const ParentDashboardDocument(
          id: 'garden',
          data: {
            'publicationStatus': 'published',
            'nurseryId': 'nursery_a',
            'source': 'staff',
            'title': 'Garden pots',
            'description': 'Plant seeds.',
            'category': 'Nature',
            'isFavorite': true,
            'isCompleted': true,
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
      )?.activity.isFavorite,
      isFalse,
    );
    expect(
      decodeParentHomeSuggestion(
        document: const ParentDashboardDocument(
          id: 'draft',
          data: {
            'publicationStatus': 'draft',
            'nurseryId': 'nursery_a',
            'source': 'staff',
            'title': 'Staff draft',
            'description': 'Hidden.',
            'category': 'Nature',
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
      ),
      isNull,
    );
    expect(
      decodeParentHomeSuggestion(
        document: const ParentDashboardDocument(
          id: 'ai_pending',
          data: {
            'publicationStatus': 'published',
            'nurseryId': 'nursery_a',
            'source': 'ai',
            'reviewStatus': 'pending',
            'title': 'Unreviewed idea',
            'description': 'Hidden.',
            'category': 'Language',
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
      ),
      isNull,
    );
    final reviewed = decodeParentHomeSuggestion(
      document: const ParentDashboardDocument(
        id: 'ai_story',
        data: {
          'publicationStatus': 'published',
          'nurseryId': 'nursery_a',
          'source': 'ai',
          'reviewStatus': 'approved',
          'title': 'Reviewed story time',
          'description': 'Read together.',
          'category': 'Language',
          'studentIds': [_amayaId],
        },
      ),
      studentId: _amayaId,
      nurseryId: 'nursery_a',
    );
    expect(reviewed?.reviewedAi, isTrue);
    expect(
      decodeParentHomeSuggestion(
        document: const ParentDashboardDocument(
          id: 'sibling',
          data: {
            'publicationStatus': 'published',
            'nurseryId': 'nursery_a',
            'source': 'staff',
            'title': 'Noah only',
            'description': 'Hidden.',
            'category': 'Music',
            'studentIds': [_noahId],
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
      ),
      isNull,
    );
  });

  test('home activity writes touch only the signed-in progress document', () {
    final source = File(
      'lib/features/parent/data/home/firestore_parent_home_activity_gateway.dart',
    ).readAsStringSync();
    final rules = File('docs/backend/parent/firestore.rules.parent.proposal')
        .readAsStringSync();

    expect(source.contains("collection('home_activity_suggestions')"), isTrue);
    expect(source.contains("collection('home_activity_progress')"), isTrue);
    expect(source.contains("collection('items')"), isTrue);
    expect(source.contains('runTransaction'), isTrue);
    expect(source.contains('transaction.set(progressRef,'), isTrue);
    expect(source.contains('transaction.set(suggestionRef'), isFalse);
    expect(source.contains('.update('), isFalse);
    expect(source.contains('.delete('), isFalse);
    expect(
      rules.contains('match /home_activity_suggestions/{activityId}'),
      isTrue,
    );
    expect(
      rules.contains('home_activity_progress/{studentId}/items/{activityId}'),
      isTrue,
    );
    expect(rules.contains('request.auth.uid == uid'), isTrue);
    expect(rules.contains("reviewStatus == 'approved'"), isTrue);
    final suggestions = rules
        .split('match /home_activity_suggestions/{activityId}')
        .last;
    expect(suggestions.contains('allow write: if false'), isTrue);
  });

  testWidgets('home activities sync favorites and keep an offline toggle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repository = await _repository();
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: ParentChildScope(
          repository: repository,
          child: ParentHomeActivitySuggestionsScreen(
            homeActivities: controller,
          ),
        ),
      ),
    );
    expect(
      find.byKey(const Key('parent_home_activity_loading')),
      findsOneWidget,
    );

    gateway.emitSuggestions([
      _suggestion('garden', 'Garden pots', category: 'Nature'),
      _suggestion(
        'story',
        'Reviewed story time',
        category: 'Language',
        ai: true,
        reason: 'Approved for this child.',
      ),
      _suggestion('noah', 'Noah lesson', targetChildId: _noahId),
    ]);
    gateway.emitProgress(_parentA, _amayaId, const []);
    await tester.pump();

    expect(find.text('Garden pots'), findsWidgets);
    expect(find.text('Reviewed story time'), findsWidgets);
    expect(find.text('Approved for this child.'), findsOneWidget);
    expect(find.text('Noah lesson'), findsNothing);
    expect(
      find.textContaining('Amaya practiced identifying colors'),
      findsNothing,
    );
    expect(find.text('0 of 2 Completed (0%)'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('parent_home_favorite_garden')),
    );
    await tester.tap(find.byKey(const Key('parent_home_favorite_garden')));
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsWidgets);
    expect(find.text('1 Saved Favorites ❤️'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('parent_home_complete_garden')),
    );
    await tester.tap(find.byKey(const Key('parent_home_complete_garden')));
    await tester.pump();
    expect(find.text('1 of 2 Completed (50%)'), findsOneWidget);

    gateway.offline = true;
    await tester.ensureVisible(
      find.byKey(const Key('parent_home_favorite_garden')),
    );
    await tester.tap(find.byKey(const Key('parent_home_favorite_garden')));
    await tester.pump();
    expect(find.text(parentHomeActivityOfflineMessage), findsWidgets);
    expect(find.text('1 Saved Favorites ❤️'), findsOneWidget);
    expect(controller.isFavorite('garden'), isTrue);
  });
}

Future<FirebaseParentRepository> _repository() async {
  final repository = FirebaseParentRepository(
    gateway: MemoryParentDirectory(
      users: {
        _parentA: const ParentUserRecord(
          uid: _parentA,
          nurseryId: 'nursery_a',
          fullName: 'Mrs. Perera',
          linkedStudentIds: [_amayaId, _kaelId],
        ),
      },
      students: {
        _amayaId: studentRecord(
          id: _amayaId,
          guardianUids: const [_parentA],
          fullName: 'Amaya Perera',
        ),
        _kaelId: studentRecord(
          id: _kaelId,
          guardianUids: const [_parentA],
          fullName: 'Kael Perera',
          classroomId: 'class_sprouts',
        ),
      },
    ),
    authSession: FakeParentAuthSession(uid: _parentA),
  );
  await repository.loadAuthorizedChildren();
  return repository;
}

ParentDashboardSubject _subject(String studentId) {
  return ParentDashboardSubject(
    studentId: studentId,
    nurseryId: 'nursery_a',
    classroomId: 'class_explorers',
  );
}

ParentHomeSuggestion _suggestion(
  String id,
  String title, {
  String category = 'Creativity',
  bool ai = false,
  String reason = 'Published for your nursery.',
  String? targetChildId,
}) {
  return ParentHomeSuggestion(
    reviewedAi: ai,
    activity: HomeActivitySuggestion(
      id: id,
      title: title,
      description: 'A short home activity.',
      category: category,
      duration: '15 mins',
      materials: const ['Paper'],
      recommendationReason: reason,
      targetChildId: targetChildId,
    ),
  );
}

class MemoryParentHomeGateway implements ParentHomeActivityGateway {
  final Map<String, ParentActivityProgress> progress = {};
  final List<String> writes = [];
  final List<_Lane<List<ParentHomeSuggestion>>> _suggestionLanes = [];
  final Map<String, _Lane<List<ParentActivityProgress>>> _progressLanes = {};
  bool offline = false;

  void emitSuggestions(List<ParentHomeSuggestion> activities) {
    for (final lane in _suggestionLanes) {
      lane.emit(DirectoryHit(activities));
    }
  }

  void emitProgress(
    String uid,
    String studentId,
    List<ParentActivityProgress> items,
  ) {
    _progressLanes['$uid|$studentId']?.emit(DirectoryHit(items));
  }

  ParentActivityProgress? stored(String key) => progress[key];

  @override
  Stream<DirectoryRead<List<ParentHomeSuggestion>>> watchSuggestions({
    required ParentDashboardSubject subject,
  }) {
    final lane = _Lane<List<ParentHomeSuggestion>>();
    _suggestionLanes.add(lane);
    return lane.open();
  }

  @override
  Stream<DirectoryRead<List<ParentActivityProgress>>> watchProgress({
    required String uid,
    required ParentDashboardSubject subject,
  }) {
    final key = '$uid|${subject.studentId}';
    final lane = _progressLanes.putIfAbsent(
      key,
      _Lane<List<ParentActivityProgress>>.new,
    );
    return lane.open();
  }

  @override
  Future<DirectoryRead<ParentActivityProgress>> toggle({
    required String uid,
    required ParentDashboardSubject subject,
    required String activityId,
    required ParentActivityToggle field,
  }) async {
    writes.add('$uid|${subject.studentId}|$activityId|${field.name}');
    if (offline) {
      throw const ParentDirectoryException(parentHomeActivityOfflineMessage);
    }
    final key = '$uid|${subject.studentId}|$activityId';
    final current = progress[key];
    final next = ParentActivityProgress(
      activityId: activityId,
      studentId: subject.studentId,
      nurseryId: subject.nurseryId,
      favorite: field == ParentActivityToggle.favorite
          ? !(current?.favorite ?? false)
          : current?.favorite ?? false,
      completed: field == ParentActivityToggle.completed
          ? !(current?.completed ?? false)
          : current?.completed ?? false,
    );
    progress[key] = next;
    final prefix = '$uid|${subject.studentId}|';
    emitProgress(uid, subject.studentId, [
      for (final entry in progress.entries)
        if (entry.key.startsWith(prefix)) entry.value,
    ]);
    return DirectoryHit(next);
  }
}

class _Lane<T> {
  StreamController<DirectoryRead<T>>? active;

  Stream<DirectoryRead<T>> open() {
    late StreamController<DirectoryRead<T>> controller;
    controller = StreamController<DirectoryRead<T>>(
      sync: true,
      onListen: () {
        active?.close();
        active = controller;
      },
      onCancel: () {
        if (identical(active, controller)) active = null;
      },
    );
    return controller.stream;
  }

  void emit(DirectoryRead<T> value) {
    final current = active;
    if (current == null || current.isClosed) {
      throw StateError('No home activity listener');
    }
    current.add(value);
  }
}
