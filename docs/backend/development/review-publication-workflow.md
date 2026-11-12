# Review and Publication Workflow Contract

**Module:** `lib/features/development`  
**Related Models:** `lib/features/development/data/models/development_monthly_report_models.dart`, `growth_passport_repository.dart`  
**Related Repositories:** `development_monthly_report_repository.dart`, `growth_passport_repository.dart`  
**Tests:** `test/backend/development/review_publication_workflow_test.dart`

---

## 1. Overview and Review Boundaries

Child development reports (`development_reports/{studentId_yyyyMM}`) and growth passport milestones (`growth_passports/{id}`) capture sensitive early childhood developmental evidence. Strict review boundaries ensure that:
1. **Parents cannot author, publish, approve, revoke, or re-open records.**
2. **Edits never bypass review:** Modifying the content of an approved or published report or milestone automatically resets its status to `draft`, immediately revoking parent visibility until re-reviewed and re-published.
3. **Audited Lifecycle:** Every state change and edit appends an immutable entry to `revisionHistory` capturing `version`, `action`, `actorUid`, `actorRole`, `timestamp`, `comment`, `previousStatus`, and `newStatus`.
4. **Optimistic Concurrency Control:** Updates can supply an `expectedVersion`. If another educator or administrator concurrently updated the document, a `DevelopmentConcurrentUpdateException` is thrown, preventing silent overwrites.

---

## 2. Review Lifecycle State Machine

```
               [saveReport / create]
                         │
                         ▼
                     ┌───────┐
      ┌─────────────►│ DRAFT │◄───────────────────────┐
      │              └───────┘                        │
      │                  │                            │
      │         [submitForReview]                [reopenReport]
      │                  │                            │
      │                  ▼                            │
      │             ┌──────────┐                      │
[saveReport(edit)]  │ APPROVED │──────────────────────┤
[refreshReport]     └──────────┘                      │
      │                  │                            │
      │           [publishReport]                     │
      │                  │                            │
      │                  ▼                            │
      │            ┌───────────┐                      │
      └────────────│ PUBLISHED │                      │
                   └───────────┘                      │
                         │                            │
                   [revokeReport]                     │
                         │                            │
                         ▼                            │
                   ┌───────────┐                      │
                   │ RETRACTED │──────────────────────┘
                   └───────────┘
```

### Review Invariants:
- **`draft`**: Visible only to assigned teachers and nursery administrators. Content can be authored and refreshed.
- **`approved`**: Verified by lead educator/administrator. Remains internal and hidden from parents.
- **`published`**: Verified and signed off. Exposed to authorized parents.
- **`retracted`**: Revoked by educator/admin (e.g. for audits or errors). Immediately hidden from parents.
- **Edits reset status:** Any content edit or evidence refresh executed on an `approved` or `published` document immediately reverts the state to `draft`.

---

## 3. Privileged Callables vs. Client Writes Constrained by Rules

To preserve security, performance, and auditability, operations are partitioned between client Firestore operations and privileged backend callable Cloud Functions:

| Operation | Implementation Path | Justification & Security Rules Constraint |
|---|---|---|
| **Draft Creation & Edits** (`draft` status) | Client write constrained by Rules | Constrained to assigned classroom teachers: `request.auth.token.role == 'teacher' && resource.data.classroomId in request.auth.token.assignedClassroomIds`. Allows responsive authoring and drafting. |
| **Evidence Summary Compilation** | Client read constrained by Rules | Bounded reads of authorized observations (`reviewStatus == 'published'`), activities, and milestones within exact UTC month bounds. |
| **Submit for Review** (`draft` $\to$ `approved`) | Client write constrained by Rules | Updates `reportingStatus` to `approved` and records `reviewedBy` and `reviewedAt`. Caller must be assigned teacher or admin. |
| **Single Report Publish** (`approved` $\to$ `published`) | Client write or Callable | Allowed by client write if caller is assigned teacher/admin and report is approved. If nursery notification triggers are required, a callable executes publication + notification atomically. |
| **Report Revocation / Retraction** (`published` $\to$ `retracted`) | Client write or Callable | Permitted to assigned teacher/admin with mandatory audit `reason`. Immediately removes document from parent read queries. |
| **Cross-Classroom / Admin Batch Publication** | **Privileged Callable Function** | Publishing all classroom reports at month-end requires privileged Admin SDK to verify nursery scope, validate all child links, and batch update without client rule explosion. |
| **Audit Ledger Export & Guardian Notifications** | **Privileged Callable Function** | Dispatches Firebase Cloud Messaging (FCM) notifications to verified parents upon publication. Client rules cannot write to other users' notification feeds. |
| **Parent Report View** | Client read constrained by Rules | Enforced strictly at the rules query level: `request.auth.uid in student.guardianUids && resource.data.reportingStatus == 'published'`. |

---

## 4. Firestore Security Rules Proposal

```javascript
match /development_reports/{reportId} {
  // Parent read: only published reports for their authorized children
  // Teacher/Admin read: assigned classroom or nursery scope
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

  // Authoring: teachers and admins may write drafts and update review states
  // Rules enforce that parents NEVER have write access
  allow write: if request.auth != null && (
    (request.auth.token.role == 'teacher' &&
     request.auth.token.nurseryId == request.resource.data.nurseryId &&
     request.resource.data.classroomId in request.auth.token.assignedClassroomIds) ||
    (request.auth.token.role == 'admin' &&
     request.auth.token.nurseryId == request.resource.data.nurseryId)
  ) && (
    // Immutable identity keys
    request.resource.data.studentId == resource.data.studentId &&
    request.resource.data.nurseryId == resource.data.nurseryId
  );
}
```

