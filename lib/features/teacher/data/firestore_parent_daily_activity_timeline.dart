import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../../../data/models/activity_model.dart';
import '../../../data/models/classroom_activity_model.dart';
import 'firebase_daily_activity_repository.dart';

/// Integration seam for the parent feature's daily timeline.
class FirestoreParentDailyActivityTimeline {
  const FirestoreParentDailyActivityTimeline(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<List<ActivityModel>> loadForDate(
    String studentId,
    DateTime date,
  ) async {
    final user = _auth.currentUser;
    final token = await user?.getIdTokenResult();
    final nursery = token?.claims?['nurseryId'];
    if (user == null ||
        token?.claims?['role'] != 'parent' ||
        nursery is! String ||
        _auth.currentUser?.uid != user.uid) {
      throw FirebaseException(
        plugin: 'daily_activity',
        code: 'permission-denied',
      );
    }
    final start = dailyActivityInstant(date, 0, 0);
    final rows = await _firestore
        .collection('students')
        .doc(studentId)
        .collection('daily_activity_timeline')
        .where('nurseryId', isEqualTo: nursery)
        .where('startsAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where(
          'startsAt',
          isLessThan: Timestamp.fromDate(start.add(const Duration(days: 1))),
        )
        .orderBy('startsAt')
        .get(const GetOptions(source: Source.server));
    if (_auth.currentUser?.uid != user.uid) {
      throw FirebaseException(
        plugin: 'daily_activity',
        code: 'unauthenticated',
      );
    }
    return rows.docs
        .map((doc) => parentDailyActivityModel(doc.id, doc.data()))
        .toList();
  }
}

ActivityModel parentDailyActivityModel(String id, Map<String, dynamic> data) {
  final start = dailyActivityWallTime((data['startsAt'] as Timestamp).toDate());
  final end = dailyActivityWallTime((data['endsAt'] as Timestamp).toDate());
  final time = DateFormat('h:mm a', 'en_US');
  final objectives = List<String>.from(data['learningObjectives'] as List);
  final (category, icon, emoji) = switch (data['category']) {
    'Creative Arts' => ('Creative', 'palette', '🎨'),
    'Music' => ('Creative', 'music_note', '🎵'),
    'Outdoor Play' => ('Physical', 'nature_people', '🌳'),
    'Physical Activity' => ('Physical', 'sports_gymnastics', '🏃'),
    'Social Skills' => ('Social', 'handshake', '🤝'),
    'Rest' => ('Rest', 'bedtime', '💤'),
    'Storytelling' => ('Learning', 'auto_stories', '📚'),
    _ => ('Learning', 'lightbulb', '🧠'),
  };
  return ActivityModel(
    id: id,
    childId: data['studentId'] as String,
    date: DateTime(start.year, start.month, start.day),
    title: data['title'] as String,
    category: category,
    description: data['description'] as String,
    time: time.format(start),
    startTime: time.format(start),
    endTime: time.format(end),
    durationMinutes: end.difference(start).inMinutes,
    teacherNotes: '',
    mood: '',
    participationStatus: StudentParticipationStatus.values
        .byName(data['participationStatus'] as String)
        .label,
    learningObjective: objectives.join(', '),
    skillsPracticed: objectives,
    learningDomains: const [],
    iconName: icon,
    illustrationEmoji: emoji,
  );
}
