# Communication backend — role- and classroom-aware nursery announcements

Task 3 persists role- and classroom-aware nursery announcements using the frozen v1 schema `announcements/{id}`.

## Schema

`announcements/{id}`
- `nurseryId`: verified tenant ID from token claim.
- `title`: announcement headline.
- `description`: announcement content / body.
- `category`: `general | events | holidays | classroomUpdates | reminders | importantNotices`.
- `audience`: `everyone | allParents | allTeachers | classroomParents | classroomTeachers`.
- `classroomIds`: list of targeted classroom IDs (e.g. `['classroom_explorers']`).
- `classroomId`: optional single classroom ID for UI compatibility.
- `publicationStatus` / `state`: `draft | published | archived`.
- `importance`: `normal | important`.
- `publicationDate` / `publishedAt`: timestamp of publication.
- `createdAt`: creation timestamp.
- `updatedAt`: modification timestamp.
- `authorUid` / `publisherId`: verified Auth UID of author/publisher.
- `imageUrl`: optional illustration reference.

## Access control model

1. **Publication service (Admin / Authorized Staff)**:
   - Admin in the caller's nursery can create, publish, and archive announcements across any audience (`everyone`, `allParents`, `allTeachers`, or any classroom).
   - Staff/teachers can only create drafts and publish announcements for their assigned classrooms (`classroomParents` or `classroomTeachers`). They cannot publish nursery-wide notices or target unassigned classrooms.
   - Parents cannot create drafts, publish, or archive announcements under any circumstances.
   - Any attempt by clients to rewrite `audience`, `classroomIds`, or supply forbidden tenant/author fields during publication is strictly blocked with `permission-denied`.
   - Publishing or archiving a non-existent announcement ID throws `not-found`.

2. **Scoped reading**:
   - Tenant isolation: records from other nurseries are never returned.
   - **Parents**:
     - See **only** published records (`publicationStatus == 'published'`). Drafts and archived records are strictly hidden.
     - Can view notices targeted to `everyone` or `allParents`.
     - Can view notices targeted to `classroomParents` **only** if they have a linked child enrolled in the targeted classroom.
     - Teacher-targeted notices (`allTeachers`, `classroomTeachers`) are strictly hidden from parents.
   - **Teachers**:
     - Can view published notices targeted to `everyone` and `allTeachers`.
     - Can view notices targeted to their assigned classroom(s).
     - Can view their own drafts, but cannot view other teachers' drafts or archived notices.
   - **Admins**:
     - Can view all announcements (draft, published, archived) within their nursery.

## Callable exports

Server callable endpoints for publication and archiving:
- `communicationCreateAnnouncementDraft`: `{ title, description, category, audience, classroomIds?, classroomId?, importance?, imageUrl? }`
- `communicationPublishAnnouncement`: `{ announcementId, clientOverrides? }`
- `communicationArchiveAnnouncement`: `{ announcementId }`

## Live backend wiring

The Flutter application connects via `CommunicationLiveBackend.announcements`:
```dart
final repo = CommunicationLiveBackend.announcements(
  commands: publicationService,
  directory: directoryPort,
  readClaims: () => authService.getIdTokenClaims(),
  firestore: firestore,
);
```

## Outstanding coordinator contracts

1. Merge `docs/backend/communication/firestore.rules.proposal` match block for `announcements/{announcementId}` into root `firestore.rules`.
2. Merge `docs/backend/communication/firestore.indexes.proposal.json` into root `firestore.indexes.json`.
3. Export callable handlers from `functions/src/index.ts` binding `announcement_access.ts`.
4. Ensure custom claims `role` (`admin | teacher | parent`) and `nurseryId` are minted strictly via Firebase Admin SDK.

