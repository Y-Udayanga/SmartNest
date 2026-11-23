import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../data/models/meal_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_meal_codec.dart';
import 'parent_meal_gateway.dart';

/// Live read adapter for staff-owned `meals`.
///
/// The query always includes the nursery, the selected student, the published
/// status, and the calendar day. A meal type is an extra equality when the
/// caller asks for one slot. This class has no write path.
class FirestoreParentMealGateway implements ParentMealGateway {
  FirestoreParentMealGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<DirectoryRead<List<ParentMealLog>>> watchMeals({
    required ParentDashboardSubject subject,
    required String day,
    MealType? mealType,
  }) {
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    Query<Map<String, dynamic>> query = _firestore
        .collection('meals')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('studentId', isEqualTo: studentId)
        .where('publicationStatus', isEqualTo: 'published')
        .where('date', isEqualTo: day);
    if (mealType != null) {
      query = query.where('mealType', isEqualTo: parentMealTypeName(mealType));
    }
    query = query.limit(parentMealReadLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final meals = <ParentMealLog>[];
          final seen = <String>{};
          for (final doc in snapshot.docs) {
            if (!seen.add(doc.id)) continue;
            final decoded = decodeParentMeal(
              document: ParentDashboardDocument(
                id: doc.id,
                data: _plainMap(doc.data()),
              ),
              studentId: studentId,
              nurseryId: nurseryId,
              day: day,
              mealType: mealType,
            );
            if (decoded != null) meals.add(decoded);
          }
          sink.add(
            DirectoryHit(
              keepParentMeals(
                meals,
                studentId: studentId,
                day: day,
                mealType: mealType,
              ),
            ),
          );
        },
        handleError: (error, stack, sink) {
          if (error is FirebaseException &&
              (error.code == 'permission-denied' ||
                  error.code == 'unauthenticated')) {
            sink.add(DirectoryDenied<List<ParentMealLog>>());
            return;
          }
          sink.addError(
            const ParentDirectoryException('Meal records could not be loaded.'),
          );
        },
      ),
    );
  }

  Map<String, dynamic> _plainMap(Map<String, dynamic> data) {
    return data.map((key, value) => MapEntry(key, _plainValue(value)));
  }

  dynamic _plainValue(dynamic value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is Map) {
      return value.map(
        (key, nested) => MapEntry(key.toString(), _plainValue(nested)),
      );
    }
    if (value is List) return value.map(_plainValue).toList();
    return value;
  }
}
