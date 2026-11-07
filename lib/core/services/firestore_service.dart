import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Centralized Cloud Firestore NoSQL Database Service for SmartNest.
/// Provides real-time snapshot streams and CRUD methods for:
/// - Students
/// - Classrooms
/// - Staff / Teachers
/// - Fee Management & Invoices
/// - AI Lesson Plans & Daily Summaries
/// - Activity logs
class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // ---------------------------------------------------------------------------
  // Collections Reference
  // ---------------------------------------------------------------------------
  CollectionReference<Map<String, dynamic>> get usersRef =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get studentsRef =>
      _firestore.collection('students');
  CollectionReference<Map<String, dynamic>> get classroomsRef =>
      _firestore.collection('classrooms');
  CollectionReference<Map<String, dynamic>> get staffRef =>
      _firestore.collection('staff');
  CollectionReference<Map<String, dynamic>> get feesRef =>
      _firestore.collection('fees');
  CollectionReference<Map<String, dynamic>> get lessonPlansRef =>
      _firestore.collection('lesson_plans');
  CollectionReference<Map<String, dynamic>> get dailySummariesRef =>
      _firestore.collection('daily_summaries');
  CollectionReference<Map<String, dynamic>> get activitiesRef =>
      _firestore.collection('activities');

  // ---------------------------------------------------------------------------
  // Students CRUD & Realtime Streams
  // ---------------------------------------------------------------------------

  /// Real-time stream of all students
  Stream<List<Map<String, dynamic>>> streamStudents({String? classroomId}) {
    Query<Map<String, dynamic>> query = studentsRef.orderBy('createdAt', descending: true);
    if (classroomId != null && classroomId.isNotEmpty) {
      query = query.where('classroomId', isEqualTo: classroomId);
    }
    return query.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList());
  }

  /// Get student by ID
  Future<Map<String, dynamic>?> getStudent(String id) async {
    final doc = await studentsRef.doc(id).get();
    if (!doc.exists) return null;
    return {'id': doc.id, ...?doc.data()};
  }

  /// Add new student record
  Future<String> addStudent(Map<String, dynamic> studentData) async {
    final docRef = await studentsRef.add({
      ...studentData,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Update existing student record
  Future<void> updateStudent(String id, Map<String, dynamic> data) async {
    await studentsRef.doc(id).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete or archive student record
  Future<void> deleteStudent(String id) async {
    await studentsRef.doc(id).delete();
  }

  // ---------------------------------------------------------------------------
  // Classrooms CRUD & Realtime Streams
  // ---------------------------------------------------------------------------

  /// Real-time stream of classrooms
  Stream<List<Map<String, dynamic>>> streamClassrooms() {
    return classroomsRef.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList());
  }

  /// Add classroom
  Future<String> addClassroom(Map<String, dynamic> classroomData) async {
    final docRef = await classroomsRef.add({
      ...classroomData,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Update classroom
  Future<void> updateClassroom(String id, Map<String, dynamic> data) async {
    await classroomsRef.doc(id).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete classroom
  Future<void> deleteClassroom(String id) async {
    await classroomsRef.doc(id).delete();
  }

  // ---------------------------------------------------------------------------
  // Staff CRUD & Realtime Streams
  // ---------------------------------------------------------------------------

  /// Real-time stream of staff & teachers
  Stream<List<Map<String, dynamic>>> streamStaff() {
    return staffRef.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList());
  }

  /// Add staff member
  Future<String> addStaff(Map<String, dynamic> staffData) async {
    final docRef = await staffRef.add({
      ...staffData,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Update staff member
  Future<void> updateStaff(String id, Map<String, dynamic> data) async {
    await staffRef.doc(id).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete staff member
  Future<void> deleteStaff(String id) async {
    await staffRef.doc(id).delete();
  }

  // ---------------------------------------------------------------------------
  // Fees & Transactions CRUD & Realtime Streams
  // ---------------------------------------------------------------------------

  /// Real-time stream of fee invoices
  Stream<List<Map<String, dynamic>>> streamFees() {
    return feesRef.orderBy('createdAt', descending: true).snapshots().map(
        (snapshot) =>
            snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList());
  }

  /// Add fee invoice
  Future<String> addFeeInvoice(Map<String, dynamic> feeData) async {
    final docRef = await feesRef.add({
      ...feeData,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Record a payment against an invoice
  Future<void> recordFeePayment({
    required String feeId,
    required double paymentAmount,
    required String paymentMethod,
    String? note,
  }) async {
    final docRef = feesRef.doc(feeId);
    final snapshot = await docRef.get();
    if (!snapshot.exists) return;

    final data = snapshot.data() ?? {};
    final double currentPaid = (data['amountPaid'] as num?)?.toDouble() ?? 0.0;
    final double totalAmount = (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final double updatedPaid = currentPaid + paymentAmount;
    final String status = updatedPaid >= totalAmount ? 'Paid' : 'Partial';

    final transaction = {
      'transactionId': 'TXN-${DateTime.now().millisecondsSinceEpoch}',
      'amount': paymentAmount,
      'paymentMethod': paymentMethod,
      'note': note ?? 'Payment recorded',
      'timestamp': DateTime.now().toIso8601String(),
    };

    await docRef.update({
      'amountPaid': updatedPaid,
      'status': status,
      'transactions': FieldValue.arrayUnion([transaction]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------------------------------------------
  // AI Generated Content Persistence (Lesson Plans, Summaries, Activities)
  // ---------------------------------------------------------------------------

  /// Save an AI-generated lesson plan
  Future<String> saveLessonPlan(Map<String, dynamic> planData) async {
    final docRef = await lessonPlansRef.add({
      ...planData,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Stream lesson plans
  Stream<List<Map<String, dynamic>>> streamLessonPlans() {
    return lessonPlansRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList());
  }

  /// Save daily summary for a child
  Future<String> saveDailySummary(Map<String, dynamic> summaryData) async {
    final docRef = await dailySummariesRef.add({
      ...summaryData,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Stream daily summaries for a child
  Stream<List<Map<String, dynamic>>> streamDailySummaries({required String childId}) {
    return dailySummariesRef
        .where('childId', isEqualTo: childId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList());
  }

  /// Save activity suggestion
  Future<String> saveActivity(Map<String, dynamic> activityData) async {
    final docRef = await activitiesRef.add({
      ...activityData,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Stream activities
  Stream<List<Map<String, dynamic>>> streamActivities() {
    return activitiesRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList());
  }
}

