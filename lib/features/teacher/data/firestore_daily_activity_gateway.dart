import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
// The foundation already locks http through google_fonts. The coordinator owns pubspec.
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;

import 'firebase_daily_activity_repository.dart';

class FirestoreDailyActivityGateway
    implements DailyActivityGateway, DailyActivityLookup {
  const FirestoreDailyActivityGateway(
    this._auth,
    this._firestore, {
    required this._callable,
  });

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final Uri _callable;

  CollectionReference<Map<String, dynamic>> get _activities =>
      _firestore.collection('daily_activities');

  @override
  String newId() => _activities.doc().id;

  @override
  Future<List<DailyActivityDocument>> loadClassroom(String classId) async {
    final user = _auth.currentUser;
    final token = await user?.getIdTokenResult();
    final nursery = token?.claims?['nurseryId'];
    if (user == null ||
        token?.claims?['role'] != 'teacher' ||
        nursery is! String ||
        _auth.currentUser?.uid != user.uid) {
      throw FirebaseException(
        plugin: 'daily_activity',
        code: 'permission-denied',
      );
    }
    final snapshot = await _activities
        .where('nurseryId', isEqualTo: nursery)
        .where('classId', isEqualTo: classId)
        .where('authorUid', isEqualTo: user.uid)
        .orderBy('updatedAt', descending: true)
        .limit(50)
        .get(const GetOptions(source: Source.server));
    if (_auth.currentUser?.uid != user.uid) {
      throw FirebaseException(
        plugin: 'daily_activity',
        code: 'unauthenticated',
      );
    }
    return [for (final doc in snapshot.docs) (id: doc.id, data: doc.data())];
  }

  @override
  Future<DailyActivityDocument> loadOne(String id) async {
    final uid = _auth.currentUser?.uid;
    final snapshot = await _activities
        .doc(id)
        .get(const GetOptions(source: Source.server));
    final data = snapshot.data();
    if (uid == null ||
        _auth.currentUser?.uid != uid ||
        data == null ||
        data['authorUid'] != uid) {
      throw FirebaseException(
        plugin: 'daily_activity',
        code: 'permission-denied',
      );
    }
    return (id: id, data: data);
  }

  @override
  Future<void> mutate(Map<String, Object> command) =>
      callTeacherMutation(_auth, _callable, command, plugin: 'daily_activity');
}

Future<void> callTeacherMutation(
  FirebaseAuth auth,
  Uri callable,
  Map<String, Object> command, {
  required String plugin,
  String? expectedUid,
}) async {
  final user = auth.currentUser;
  final token = await user?.getIdToken();
  if (user == null ||
      token == null ||
      auth.currentUser?.uid != user.uid ||
      (expectedUid != null && user.uid != expectedUid)) {
    throw FirebaseException(plugin: plugin, code: 'unauthenticated');
  }
  final response = await http
      .post(
        callable,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'data': command}),
      )
      .timeout(const Duration(seconds: 30));
  if (auth.currentUser?.uid != user.uid) {
    throw FirebaseException(plugin: plugin, code: 'unauthenticated');
  }
  final Object? body = jsonDecode(response.body);
  if (body is Map && response.statusCode == 200 && body['result'] is Map) {
    return;
  }
  final error = body is Map ? body['error'] : null;
  throw FirebaseException(
    plugin: plugin,
    code: error is Map && error['status'] is String
        ? (error['status'] as String).toLowerCase().replaceAll('_', '-')
        : 'unavailable',
    message: error is Map ? error['message'] as String? : null,
  );
}
