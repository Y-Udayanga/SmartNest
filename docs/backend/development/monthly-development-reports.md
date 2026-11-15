# Monthly Development Reports — Architecture & Security Contract

**Path:** `development_reports/{studentId_yyyyMM}`  
**Owner Module:** `lib/features/development`  
**Related Models:** `lib/features/development/data/models/development_monthly_report_models.dart`  
**Related Repository:** `lib/features/development/data/repositories/development_monthly_report_repository.dart`  
**Tests:** `test/backend/development/development_monthly_report_repository_test.dart`

---

## 1. Overview and Functional Objective

The monthly development report provides a deterministic, evidence-based monthly summary
of a child's learning journey across the 8 early-childhood development categories,
school activity participation counts, and growth passport milestones.

Key design principles:
- **No Numerical or Diagnostic Scoring:** Reports focus entirely on qualitative evidence,
  observed indicators (`exploring`, `practicing`, `showingConfidence`), snippets, and
  supportive teacher narrative reflections.
- **Deterministic Keying:** Document IDs are formed as `${studentId}_${year}${month}`,
  for example `student-1_202601`.
- **Review Lifecycle:** Reports progress through `draft` -> `approved` -> `published`.
- **Teacher-Private Notes Privacy:** Internal educator observations (`reviewStatus != 'published'`)
  are strictly excluded during compilation. Even if a parent directly inspects the raw
  published Firestore document, no teacher-private notes or unpublished observations exist within it.

---

## 2. Frozen v1 Schema Contract

```json
{
  "id": "student-1_202601",
  "studentId": "student-1",
  "nurseryId": "nursery-1",
  "classroomId": "class-1",
  "year": 2026,
  "month": 1,
  "reportingStatus": "published",
  "version": 2,
  "teacherReflection": "Amaya demonstrated joyful engagement this month across creative arts...",
  "authorUid": "teacher-uid-123",
  "reviewedBy": "lead-teacher-uid-456",
  "categorySummaries": [
    {
      "category": "creativityAndImagination",
      "categoryDisplayName": "Creativity & Imagination",
      "observationCount": 4,
      "latestIndicator": "showingConfidence",
      "latestObservationSnippet": "Spontaneous Finger Painting & Color Blending",
      "latestDate": "2026-01-28T10:30:00.000Z",
      "observationIds": ["obs-101", "obs-104", "obs-108", "obs-112"]
    }
  ],
  "activitySummary": {
    "totalCount": 12,
    "categoryCounts": {
      "Creative Arts": 5,
      "Circle Time": 4,
      "Outdoor Exploration": 3
    },
    "activityIds": ["act-1", "act-2", "act-3"]
  },
  "passportHighlights": [
    {
      "id": "pass-001",
      "sourceObservationId": "obs-101",
      "category": "creativityAndImagination",
      "caption": "Color blending mastery",
      "assetRef": "assets/development/art.png",
      "stampEmoji": "🎨",
      "updatedAt": "2026-01-29T14:00:00.000Z"
    }
  ],
  "evidenceObservationIds": ["obs-101", "obs-104", "obs-108", "obs-112"],
  "createdAt": "2026-01-31T18:00:00.000Z",
  "updatedAt": "2026-02-01T09:30:00.000Z",
  "publishedAt": "2026-02-01T09:30:00.000Z"
}
```

---

## 3. Month Boundaries & Timezone Calculation

Month boundaries are computed via `DevelopmentMonthScope`:
- Standard months start at `DateTime.utc(year, month, 1, 0, 0, 0, 0)` and end at
  `DateTime.utc(year, month + 1, 1).subtract(Duration(milliseconds: 1))`.
- End-of-year rollover (December -> January) shifts `year + 1` seamlessly.
- Leap years (February 29 vs February 28) are handled deterministically.
- Timezone offsets shift both `fromUtc` and `toUtc` uniformly relative to nursery local time:
  $$\text{fromUtc} = \text{localStart} - \text{timeZoneOffset}$$
  $$\text{toUtc} = \text{localEnd} - \text{timeZoneOffset}$$

---

## 4. Role Visibility & Path Guessing Defense

1. **Parent Path Guessing:**
   Even if a parent guesses the document ID `development_reports/student-1_202601`:
   - Firestore rules require `resource.data.reportingStatus == 'published'`.
   - The repository's `getReport` and `readReport` explicitly check that parents cannot
     read reports whose status is `draft` or `approved`.
2. **Teacher Authorization:**
   Teachers can only create or edit reports for students enrolled in classrooms assigned
   to them (`identity.assignedClassroomIds.contains(student.classroomId)`).
3. **Report-Version Refresh:**
   Calling `refreshReport` or re-saving an existing report increments the `version` counter
   and updates `updatedAt`, preserving original authorship and initial creation dates.

---

## 5. Security Rules & Indexes Proposal (for Coordinator)

### Firestore Rules Proposal:
```javascript
match /development_reports/{reportId} {
  // Parents can only read published reports for their authorized children
  allow read: if request.auth != null && (
    (request.auth.token.role == 'parent' &&
     request.auth.token.nurseryId == resource.data.nurseryId &&
     request.auth.uid in get(/databases/$(database)/documents/students/$(resource.data.studentId)).data.guardianUids &&
     resource.data.reportingStatus == 'published') ||
    (request.auth.token.role == 'teacher' &&
     request.auth.token.nurseryId == resource.data.nurseryId &&
     resource.data.classroomId in request.auth.token.assignedClassroomIds) ||
    (request.auth.token.role == 'admin' &&
     request.auth.token.nurseryId == resource.data.nurseryId)
  );

  // Only authorized teachers or admins can create or update reports
  allow write: if request.auth != null && (
    (request.auth.token.role == 'teacher' &&
     request.auth.token.nurseryId == request.resource.data.nurseryId &&
     request.resource.data.classroomId in request.auth.token.assignedClassroomIds) ||
    (request.auth.token.role == 'admin' &&
     request.auth.token.nurseryId == request.resource.data.nurseryId)
  );
}
```

### Composite Indexes Proposal:
- `development_reports`:
  - `(nurseryId ASC, studentId ASC, reportingStatus ASC, year DESC, month DESC)`

