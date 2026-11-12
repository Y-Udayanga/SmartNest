import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../data/models/child_observation_model.dart';
import '../models/development_models.dart';
import 'scoped_development_repository.dart';

/// Document store contract for monthly development reports and historical evidence.
abstract interface class DevelopmentReportDocumentStore {
  /// Reads a report document by its deterministic report ID (`studentId_yyyyMM`).
  Future<Map<String, dynamic>?> readReport(
    VerifiedDevelopmentIdentity identity,
    String reportId,
  );

  /// Saves or updates a report document.
  Future<Map<String, dynamic>> writeReport(
    VerifiedDevelopmentIdentity identity,
    String reportId,
    Map<String, dynamic> data,
  );

  /// Reads observations within the specified date range.
  Future<List<Map<String, dynamic>>> readObservationsForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  );

  /// Reads daily activity records for the student within the specified date range.
  Future<List<Map<String, dynamic>>> readActivitiesForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  );

  /// Reads growth passport milestone entries within the specified date range.
  Future<List<Map<String, dynamic>>> readPassportsForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  );
}

/// Firestore implementation of [DevelopmentReportDocumentStore].
class FirestoreDevelopmentReportDocumentStore
    implements DevelopmentReportDocumentStore {
  final FirebaseFirestore _firestore;

  FirestoreDevelopmentReportDocumentStore({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<Map<String, dynamic>?> readReport(
    VerifiedDevelopmentIdentity identity,
    String reportId,
  ) async {
    final snapshot = await _firestore
        .collection('development_reports')
        .doc(reportId)
        .get();

    if (!snapshot.exists) return null;
    final data = snapshot.data()!;

    // Cross-tenant protection
    if (data['nurseryId'] != identity.nurseryId) {
      return null;
    }

    // Direct path guessing protection for parents:
    // If caller is parent, draft or approved reports return null.
    final status =
        data['reportingStatus']?.toString() ?? data['status']?.toString();
    if (identity.role == DevelopmentAccessRole.parent &&
        status != DevelopmentReportStatus.published.name) {
      return null;
    }

    return {'id': snapshot.id, ...data};
  }

  @override
  Future<Map<String, dynamic>> writeReport(
    VerifiedDevelopmentIdentity identity,
    String reportId,
    Map<String, dynamic> data,
  ) async {
    final docRef = _firestore.collection('development_reports').doc(reportId);
    await docRef.set(data, SetOptions(merge: true));
    final updated = await docRef.get();
    return {'id': updated.id, ...?updated.data()};
  }

  @override
  Future<List<Map<String, dynamic>>> readObservationsForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('observations')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('studentId', isEqualTo: studentId)
        .where(
          'observedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(fromUtc),
        )
        .where('observedAt', isLessThanOrEqualTo: Timestamp.fromDate(toUtc));

    if (identity.role == DevelopmentAccessRole.parent) {
      query = query.where('reviewStatus', isEqualTo: 'published');
    } else if (identity.assignedClassroomIds.isNotEmpty) {
      query = query.where(
        'classId',
        whereIn: identity.assignedClassroomIds.take(30).toList(),
      );
    }

    final snapshot = await query.get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readActivitiesForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    final query = _firestore
        .collection('daily_activities')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(fromUtc))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(toUtc));

    final snapshot = await query.get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).where((
      activity,
    ) {
      final studentIds = activity['studentIds'];
      if (studentIds is List) {
        return studentIds.contains(studentId);
      }
      final singleId = activity['studentId'] ?? activity['childId'];
      return singleId == studentId;
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readPassportsForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('growth_passports')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('studentId', isEqualTo: studentId);

    if (identity.role == DevelopmentAccessRole.parent) {
      query = query.where('publicationState', isEqualTo: 'published');
    }

    final snapshot = await query.get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).where((
      item,
    ) {
      final rawDate = item['updatedAt'] ?? item['createdAt'];
      final date = _parseDateTime(rawDate);
      if (date == null) return false;
      final utc = date.toUtc();
      return !utc.isBefore(fromUtc.toUtc()) && !utc.isAfter(toUtc.toUtc());
    }).toList();
  }
}

/// Repository managing deterministic monthly development reports.
class DevelopmentMonthlyReportRepository {
  final DevelopmentIdentityProvider identityProvider;
  final DevelopmentDocumentStore studentStore;
  final DevelopmentReportDocumentStore reportStore;

  DevelopmentMonthlyReportRepository({
    required this.identityProvider,
    required this.studentStore,
    required this.reportStore,
  });

  factory DevelopmentMonthlyReportRepository.firebase({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) {
    return DevelopmentMonthlyReportRepository(
      identityProvider: FirebaseDevelopmentIdentityProvider(auth: auth),
      studentStore: FirestoreDevelopmentDocumentStore(firestore: firestore),
      reportStore: FirestoreDevelopmentReportDocumentStore(
        firestore: firestore,
      ),
    );
  }

  /// Compiles a deterministic month summary for the given scope without saving.
  ///
  /// Aggregates only authorized, published observations so that teacher-private
  /// observations are never incorporated into parent-view report fields.
  Future<DevelopmentMonthlyReportRecord> compileSummary(
    DevelopmentMonthScope scope,
  ) async {
    final identity = await identityProvider.verifiedIdentity();
    final student = await _findAuthorizedStudent(identity, scope.studentId);

    final rawObservations = await reportStore.readObservationsForPeriod(
      identity,
      scope.studentId,
      scope.fromUtc,
      scope.toUtc,
    );
    final rawActivities = await reportStore.readActivitiesForPeriod(
      identity,
      scope.studentId,
      scope.fromUtc,
      scope.toUtc,
    );
    final rawPassports = await reportStore.readPassportsForPeriod(
      identity,
      scope.studentId,
      scope.fromUtc,
      scope.toUtc,
    );

    return _buildRecordFromRawData(
      scope: scope,
      identity: identity,
      studentClassroomId: student['classroomId']?.toString() ?? '',
      rawObservations: rawObservations,
      rawActivities: rawActivities,
      rawPassports: rawPassports,
      status: DevelopmentReportStatus.draft,
      version: 1,
      teacherReflection: '',
      authorUid: identity.uid,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Saves an authored monthly report at `development_reports/{studentId_yyyyMM}`.
  ///
  /// Only an authorized teacher or administrator may save reports.
  /// If the report was already approved or published, saving content edits
  /// automatically resets its status to `draft` to ensure edits never bypass review.
  Future<DevelopmentMonthlyReportRecord> saveReport({
    required DevelopmentMonthScope scope,
    required String teacherReflection,
    DevelopmentReportStatus status = DevelopmentReportStatus.draft,
    int? expectedVersion,
    String? note,
  }) async {
    final identity = await identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    final student = await _findAuthorizedStudent(identity, scope.studentId);

    // Read existing report if present to preserve version, createdAt, and audit
    final existingData = await reportStore.readReport(identity, scope.reportId);
    final existingRecord = existingData != null
        ? DevelopmentMonthlyReportRecord.fromMap(existingData)
        : null;

    // Optimistic concurrency control check
    if (existingRecord != null && expectedVersion != null) {
      if (existingRecord.version != expectedVersion) {
        throw DevelopmentConcurrentUpdateException(
          reportId: scope.reportId,
          expectedVersion: expectedVersion,
          actualVersion: existingRecord.version,
        );
      }
    }

    final rawObservations = await reportStore.readObservationsForPeriod(
      identity,
      scope.studentId,
      scope.fromUtc,
      scope.toUtc,
    );
    final rawActivities = await reportStore.readActivitiesForPeriod(
      identity,
      scope.studentId,
      scope.fromUtc,
      scope.toUtc,
    );
    final rawPassports = await reportStore.readPassportsForPeriod(
      identity,
      scope.studentId,
      scope.fromUtc,
      scope.toUtc,
    );

    final now = DateTime.now();
    final newVersion = (existingRecord?.version ?? 0) + 1;
    final createdAt = existingRecord?.createdAt ?? now;
    final authorUid = existingRecord?.authorUid.isNotEmpty == true
        ? existingRecord!.authorUid
        : identity.uid;

    // Review boundary enforcement:
    // If an approved or published report is edited, it resets to draft to prevent bypassing review!
    DevelopmentReportStatus targetStatus = status;
    ReportRevisionAction action = existingRecord == null
        ? ReportRevisionAction.created
        : ReportRevisionAction.edited;
    String revisionComment =
        note ??
        (existingRecord == null ? 'Report created.' : 'Report content edited.');

    if (existingRecord != null &&
        (existingRecord.status == DevelopmentReportStatus.published ||
            existingRecord.status == DevelopmentReportStatus.approved)) {
      targetStatus = DevelopmentReportStatus.draft;
      revisionComment =
          note ?? 'Content modified after review; status reset to draft.';
    }

    final reviewedBy =
        (targetStatus == DevelopmentReportStatus.approved ||
            targetStatus == DevelopmentReportStatus.published)
        ? identity.uid
        : existingRecord?.reviewedBy;

    final reviewedAt =
        (targetStatus == DevelopmentReportStatus.approved ||
            targetStatus == DevelopmentReportStatus.published)
        ? (existingRecord?.reviewedAt ?? now)
        : null;

    final publishedAt = targetStatus == DevelopmentReportStatus.published
        ? (existingRecord?.publishedAt ?? now)
        : null;

    final revisionEntry = ReportRevisionEntry(
      version: newVersion,
      action: action,
      actorUid: identity.uid,
      actorRole: identity.role.name,
      timestamp: now,
      previousStatus: existingRecord?.status ?? DevelopmentReportStatus.draft,
      newStatus: targetStatus,
      comment: revisionComment,
    );

    final updatedHistory = <ReportRevisionEntry>[
      ...?existingRecord?.revisionHistory,
      revisionEntry,
    ];

    final record = _buildRecordFromRawData(
      scope: scope,
      identity: identity,
      studentClassroomId: student['classroomId']?.toString() ?? '',
      rawObservations: rawObservations,
      rawActivities: rawActivities,
      rawPassports: rawPassports,
      status: targetStatus,
      version: newVersion,
      teacherReflection: teacherReflection.trim(),
      authorUid: authorUid,
      reviewedBy: reviewedBy,
      reviewedAt: reviewedAt,
      revisionHistory: updatedHistory,
      createdAt: createdAt,
      updatedAt: now,
      publishedAt: publishedAt,
    );

    final saved = await reportStore.writeReport(
      identity,
      scope.reportId,
      record.toFirestoreMap(),
    );

    return DevelopmentMonthlyReportRecord.fromMap(saved);
  }

  /// Refreshes an existing report's derived summaries from updated evidence,
  /// incrementing its version. If the report was approved or published,
  /// refreshing new evidence resets status to `draft` to ensure review is not bypassed.
  Future<DevelopmentMonthlyReportRecord> refreshReport(
    DevelopmentMonthScope scope, {
    int? expectedVersion,
    String? note,
  }) async {
    final identity = await identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    await _findAuthorizedStudent(identity, scope.studentId);

    final existingData = await reportStore.readReport(identity, scope.reportId);
    if (existingData == null) {
      throw StateError(
        'Cannot refresh report: ${scope.reportId} does not exist.',
      );
    }
    final existing = DevelopmentMonthlyReportRecord.fromMap(existingData);

    // Optimistic concurrency check
    if (expectedVersion != null && existing.version != expectedVersion) {
      throw DevelopmentConcurrentUpdateException(
        reportId: scope.reportId,
        expectedVersion: expectedVersion,
        actualVersion: existing.version,
      );
    }

    final targetStatus =
        (existing.status == DevelopmentReportStatus.published ||
            existing.status == DevelopmentReportStatus.approved)
        ? DevelopmentReportStatus.draft
        : existing.status;

    final comment =
        note ??
        (targetStatus == DevelopmentReportStatus.draft &&
                existing.status != DevelopmentReportStatus.draft
            ? 'Refreshed with new evidence; status reset to draft.'
            : 'Refreshed month summaries with current evidence.');

    return saveReport(
      scope: scope,
      teacherReflection: existing.teacherReflection,
      status: targetStatus,
      expectedVersion: expectedVersion,
      note: comment,
    );
  }

  /// Submits and marks a report as approved for publication.
  Future<DevelopmentMonthlyReportRecord> submitForReview({
    required DevelopmentMonthScope scope,
    int? expectedVersion,
    String? note,
  }) async {
    final identity = await identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    await _findAuthorizedStudent(identity, scope.studentId);

    final existingData = await reportStore.readReport(identity, scope.reportId);
    if (existingData == null) {
      throw StateError(
        'Cannot submit for review: report ${scope.reportId} was not found.',
      );
    }
    final existing = DevelopmentMonthlyReportRecord.fromMap(existingData);

    if (expectedVersion != null && existing.version != expectedVersion) {
      throw DevelopmentConcurrentUpdateException(
        reportId: scope.reportId,
        expectedVersion: expectedVersion,
        actualVersion: existing.version,
      );
    }

    final now = DateTime.now();
    final newVersion = existing.version + 1;
    final entry = ReportRevisionEntry(
      version: newVersion,
      action: ReportRevisionAction.approved,
      actorUid: identity.uid,
      actorRole: identity.role.name,
      timestamp: now,
      previousStatus: existing.status,
      newStatus: DevelopmentReportStatus.approved,
      comment: note ?? 'Submitted and approved for review.',
    );

    final updated = existing.copyWith(
      status: DevelopmentReportStatus.approved,
      version: newVersion,
      reviewedBy: identity.uid,
      reviewedAt: now,
      updatedAt: now,
      revisionHistory: [...existing.revisionHistory, entry],
    );

    final saved = await reportStore.writeReport(
      identity,
      scope.reportId,
      updated.toFirestoreMap(),
    );
    return DevelopmentMonthlyReportRecord.fromMap(saved);
  }

  /// Formally publishes a reviewed report, making it parent-visible.
  Future<DevelopmentMonthlyReportRecord> publishReport({
    required DevelopmentMonthScope scope,
    int? expectedVersion,
    String? note,
  }) async {
    final identity = await identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    await _findAuthorizedStudent(identity, scope.studentId);

    final existingData = await reportStore.readReport(identity, scope.reportId);
    if (existingData == null) {
      throw StateError(
        'Cannot publish report: report ${scope.reportId} was not found.',
      );
    }
    final existing = DevelopmentMonthlyReportRecord.fromMap(existingData);

    if (expectedVersion != null && existing.version != expectedVersion) {
      throw DevelopmentConcurrentUpdateException(
        reportId: scope.reportId,
        expectedVersion: expectedVersion,
        actualVersion: existing.version,
      );
    }

    final now = DateTime.now();
    final newVersion = existing.version + 1;
    final entry = ReportRevisionEntry(
      version: newVersion,
      action: ReportRevisionAction.published,
      actorUid: identity.uid,
      actorRole: identity.role.name,
      timestamp: now,
      previousStatus: existing.status,
      newStatus: DevelopmentReportStatus.published,
      comment: note ?? 'Published to parent view.',
    );

    final updated = existing.copyWith(
      status: DevelopmentReportStatus.published,
      version: newVersion,
      reviewedBy: identity.uid,
      reviewedAt: now,
      publishedAt: now,
      updatedAt: now,
      revisionHistory: [...existing.revisionHistory, entry],
    );

    final saved = await reportStore.writeReport(
      identity,
      scope.reportId,
      updated.toFirestoreMap(),
    );
    return DevelopmentMonthlyReportRecord.fromMap(saved);
  }

  /// Revokes/retracts a published report, making it immediately invisible to parents.
  Future<DevelopmentMonthlyReportRecord> revokeReport({
    required DevelopmentMonthScope scope,
    int? expectedVersion,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError.value(
        reason,
        'reason',
        'Revocation reason must not be empty.',
      );
    }
    final identity = await identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    await _findAuthorizedStudent(identity, scope.studentId);

    final existingData = await reportStore.readReport(identity, scope.reportId);
    if (existingData == null) {
      throw StateError(
        'Cannot revoke report: report ${scope.reportId} was not found.',
      );
    }
    final existing = DevelopmentMonthlyReportRecord.fromMap(existingData);

    if (expectedVersion != null && existing.version != expectedVersion) {
      throw DevelopmentConcurrentUpdateException(
        reportId: scope.reportId,
        expectedVersion: expectedVersion,
        actualVersion: existing.version,
      );
    }

    final now = DateTime.now();
    final newVersion = existing.version + 1;
    final entry = ReportRevisionEntry(
      version: newVersion,
      action: ReportRevisionAction.revoked,
      actorUid: identity.uid,
      actorRole: identity.role.name,
      timestamp: now,
      previousStatus: existing.status,
      newStatus: DevelopmentReportStatus.retracted,
      comment: reason.trim(),
    );

    final updated = existing.copyWith(
      status: DevelopmentReportStatus.retracted,
      version: newVersion,
      revokedBy: identity.uid,
      revokedAt: now,
      updatedAt: now,
      revisionHistory: [...existing.revisionHistory, entry],
    );

    final saved = await reportStore.writeReport(
      identity,
      scope.reportId,
      updated.toFirestoreMap(),
    );
    return DevelopmentMonthlyReportRecord.fromMap(saved);
  }

  /// Re-opens a report back to `draft` for educator modifications.
  Future<DevelopmentMonthlyReportRecord> reopenReport({
    required DevelopmentMonthScope scope,
    int? expectedVersion,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError.value(
        reason,
        'reason',
        'Reopen reason must not be empty.',
      );
    }
    final identity = await identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    await _findAuthorizedStudent(identity, scope.studentId);

    final existingData = await reportStore.readReport(identity, scope.reportId);
    if (existingData == null) {
      throw StateError(
        'Cannot reopen report: report ${scope.reportId} was not found.',
      );
    }
    final existing = DevelopmentMonthlyReportRecord.fromMap(existingData);

    if (expectedVersion != null && existing.version != expectedVersion) {
      throw DevelopmentConcurrentUpdateException(
        reportId: scope.reportId,
        expectedVersion: expectedVersion,
        actualVersion: existing.version,
      );
    }

    final now = DateTime.now();
    final newVersion = existing.version + 1;
    final entry = ReportRevisionEntry(
      version: newVersion,
      action: ReportRevisionAction.reopened,
      actorUid: identity.uid,
      actorRole: identity.role.name,
      timestamp: now,
      previousStatus: existing.status,
      newStatus: DevelopmentReportStatus.draft,
      comment: reason.trim(),
    );

    final updated = existing.copyWith(
      status: DevelopmentReportStatus.draft,
      version: newVersion,
      reopenedBy: identity.uid,
      reopenedAt: now,
      updatedAt: now,
      revisionHistory: [...existing.revisionHistory, entry],
    );

    final saved = await reportStore.writeReport(
      identity,
      scope.reportId,
      updated.toFirestoreMap(),
    );
    return DevelopmentMonthlyReportRecord.fromMap(saved);
  }

  /// Updates the publication status (draft -> approved -> published -> retracted).
  Future<DevelopmentMonthlyReportRecord> updateStatus(
    DevelopmentMonthScope scope,
    DevelopmentReportStatus newStatus, {
    int? expectedVersion,
    String? note,
  }) async {
    switch (newStatus) {
      case DevelopmentReportStatus.approved:
        return submitForReview(
          scope: scope,
          expectedVersion: expectedVersion,
          note: note,
        );
      case DevelopmentReportStatus.published:
        return publishReport(
          scope: scope,
          expectedVersion: expectedVersion,
          note: note,
        );
      case DevelopmentReportStatus.retracted:
        return revokeReport(
          scope: scope,
          expectedVersion: expectedVersion,
          reason: note ?? 'Report revoked.',
        );
      case DevelopmentReportStatus.draft:
        return reopenReport(
          scope: scope,
          expectedVersion: expectedVersion,
          reason: note ?? 'Report re-opened.',
        );
    }
  }

  /// Reads a monthly report by scope, enforcing role visibility.
  ///
  /// Parents can only access reports in `published` state. Guessing draft
  /// or approved paths returns null.
  Future<DevelopmentMonthlyReportRecord?> getReport(
    DevelopmentMonthScope scope,
  ) async {
    final identity = await identityProvider.verifiedIdentity();
    await _findAuthorizedStudent(identity, scope.studentId);

    final data = await reportStore.readReport(identity, scope.reportId);
    if (data == null) return null;

    final record = DevelopmentMonthlyReportRecord.fromMap(data);

    // If caller is parent, only published reports are visible
    if (identity.role == DevelopmentAccessRole.parent &&
        !record.isParentVisible) {
      return null;
    }

    return record;
  }

  DevelopmentMonthlyReportRecord _buildRecordFromRawData({
    required DevelopmentMonthScope scope,
    required VerifiedDevelopmentIdentity identity,
    required String studentClassroomId,
    required List<Map<String, dynamic>> rawObservations,
    required List<Map<String, dynamic>> rawActivities,
    required List<Map<String, dynamic>> rawPassports,
    required DevelopmentReportStatus status,
    required int version,
    required String teacherReflection,
    required String authorUid,
    String? reviewedBy,
    DateTime? reviewedAt,
    List<ReportRevisionEntry> revisionHistory = const [],
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? publishedAt,
  }) {
    // Filter observations: ONLY include published observations in the report!
    // Teacher-private observations (reviewStatus != 'published') must NEVER
    // leak into parent-view report evidence, counts, or snippets.
    final publishedObservations = rawObservations.where((obs) {
      final reviewStatus = obs['reviewStatus']?.toString().toLowerCase();
      return reviewStatus == 'published';
    }).toList();

    // 1. Derive category summaries for all 8 core categories
    final categorySummaries = <MonthlyCategorySummary>[];
    for (final category in DevelopmentCategoryType.values) {
      final matchingObs = publishedObservations.where((obs) {
        final categories = _stringList(obs['categories']);
        final domain = obs['domain']?.toString() ?? obs['category']?.toString();
        final allCat = <String>[?domain, ...categories];
        return allCat.any(
          (c) => DevelopmentCategoryType.fromString(c) == category,
        );
      }).toList();

      // Sort matching observations descending by date
      matchingObs.sort((a, b) {
        final dateA = _parseDateTime(a['observedAt'] ?? a['date']);
        final dateB = _parseDateTime(b['observedAt'] ?? b['date']);
        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1;
        if (dateB == null) return -1;
        return dateB.compareTo(dateA);
      });

      final latestObs = matchingObs.isNotEmpty ? matchingObs.first : null;
      final latestIndicator = latestObs != null
          ? _parseIndicator(latestObs['indicator'])
          : LearningObservationIndicator.notObserved;

      final latestSnippet = latestObs != null
          ? (latestObs['title']?.toString() ??
                latestObs['description']?.toString() ??
                '')
          : '';

      final latestDate = latestObs != null
          ? _parseDateTime(latestObs['observedAt'] ?? latestObs['date'])
          : null;

      final obsIds = matchingObs
          .map((obs) => obs['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();

      categorySummaries.add(
        MonthlyCategorySummary(
          type: category,
          observationCount: matchingObs.length,
          latestIndicator: latestIndicator,
          latestObservationSnippet: latestSnippet,
          latestDate: latestDate,
          observationIds: obsIds,
        ),
      );
    }

    // 2. Derive activity counts and category breakdown
    final activityCountsByCategory = <String, int>{};
    final activityIds = <String>[];
    for (final act in rawActivities) {
      final actId = act['id']?.toString() ?? '';
      if (actId.isNotEmpty) activityIds.add(actId);
      final cat = act['category']?.toString().trim() ?? 'General';
      activityCountsByCategory[cat] = (activityCountsByCategory[cat] ?? 0) + 1;
    }

    final activitySummary = MonthlyActivitySummary(
      totalCount: rawActivities.length,
      categoryCounts: activityCountsByCategory,
      activityIds: activityIds,
    );

    // 3. Derive growth passport highlights (only published or authorized)
    final passportHighlights = <MonthlyPassportHighlight>[];
    for (final pass in rawPassports) {
      final passStatus = pass['publicationState']?.toString();
      // Only include published passport items in the report
      if (passStatus == 'published' ||
          identity.role == DevelopmentAccessRole.teacher) {
        passportHighlights.add(
          MonthlyPassportHighlight(
            id: pass['id']?.toString() ?? '',
            sourceObservationId: pass['sourceObservationId']?.toString() ?? '',
            category: DevelopmentCategoryType.fromString(
              pass['category']?.toString() ?? '',
            ),
            caption: pass['caption']?.toString() ?? '',
            assetRef: pass['assetRef']?.toString() ?? '',
            stampEmoji: _assetEmoji(pass['assetRef']?.toString() ?? ''),
            updatedAt:
                _parseDateTime(pass['updatedAt'] ?? pass['createdAt']) ??
                DateTime.now(),
          ),
        );
      }
    }

    final evidenceObservationIds = publishedObservations
        .map((obs) => obs['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();

    return DevelopmentMonthlyReportRecord(
      id: scope.reportId,
      studentId: scope.studentId,
      nurseryId: identity.nurseryId,
      classroomId: studentClassroomId,
      year: scope.year,
      month: scope.month,
      status: status,
      version: version,
      teacherReflection: teacherReflection,
      authorUid: authorUid,
      reviewedBy: reviewedBy,
      reviewedAt: reviewedAt,
      revisionHistory: revisionHistory,
      categorySummaries: categorySummaries,
      activitySummary: activitySummary,
      passportHighlights: passportHighlights,
      evidenceObservationIds: evidenceObservationIds,
      createdAt: createdAt,
      updatedAt: updatedAt,
      publishedAt: publishedAt,
    );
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
        'Only an authorized teacher or administrator may create, edit, or publish development reports.',
      );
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

LearningObservationIndicator _parseIndicator(Object? value) {
  final clean = value
      ?.toString()
      .toLowerCase()
      .replaceAll('-', '')
      .replaceAll('_', '');
  switch (clean) {
    case 'exploring':
      return LearningObservationIndicator.exploring;
    case 'practicing':
      return LearningObservationIndicator.practicing;
    case 'showingconfidence':
      return LearningObservationIndicator.showingConfidence;
    default:
      return LearningObservationIndicator.notObserved;
  }
}

String _assetEmoji(String assetRef) {
  if (assetRef.contains('star')) return '🌟';
  if (assetRef.contains('art')) return '🎨';
  if (assetRef.contains('book')) return '📚';
  return '🌱';
}
