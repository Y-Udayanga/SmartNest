# Communication backend — scoped parent–teacher conversations

Task 1 keeps the existing inbox on `MockCommunicationRepository` for local demo screens. Live reads and writes use a separate repository that does not accept a caller-supplied role, nursery, participant list, or author.

## Documents

`conversations/{conversationId}`

- `nurseryId`, `childId`, `classroomId`
- `participantUids`: exactly the linked guardian UID and the assigned teacher UID
- `guardianUid`, `teacherUid`
- `status`, `createdAt`, `updatedAt`, `lastMessagePreview`

`conversations/{conversationId}/messages/{messageId}`

- `senderUid` is the verified Auth UID of a current participant
- `nurseryId` and `childId` are copied from the parent conversation
- Clients cannot send `senderUid`, `senderRole`, `role`, or `nurseryId`

Conversation IDs are `conv_{nurseryId}_{childId}_{guardianUid}_{teacherUid}`. There is no contacts collection and no timestamp-only ID.

## Who can create or read

A parent can open or read a thread only when the ID token says `role=parent` and `nurseryId` matches the student, `students/{childId}.guardianUids` contains that UID, and `users/{uid}.linkedStudentIds` contains the child.

A teacher can open or read a thread only when the token says `role=teacher` in that nursery, `classrooms/{classroomId}.staffUids` contains the teacher UID, and `staff/{authUid}.assignedClassroomIds` contains the student's current classroom. A staff record that lists a classroom without the classroom listing that teacher is denied.

An administrator, another household, a teacher from another classroom, and a teacher from another nursery are denied. A second guardian of the same child gets a separate thread and cannot read the first guardian's messages.

Creates and message writes are callable-only:

- `communicationCreateConversation` with `{ childId, counterpartUid }`
- `communicationSendMessage` with `{ conversationId, content }`

The Flutter live path is `FirestoreConversationRepository`. It queries `conversations` with `nurseryId` equality and `participantUids array-contains` the signed-in UID. Writes go through `ConversationCommandTransport`; this module does not write conversation documents with the client SDK.

## Rules and indexes

- `firestore.rules.proposal` is the match block to merge. It is not the root rules file.
- `firestore.indexes.proposal.json` is the composite index fragment for the scoped queries.

## Outstanding coordinator contracts

- Merge the rules and indexes into the root Firebase config.
- Export the handlers from `functions/src/index.ts` with `firebase-functions` `onCall`, after the token is verified.
- Add `cloud_functions` to the app and pass an authenticated callable transport into `CommunicationLiveBackend.firebase`.
- Issue `role` and `nurseryId` custom claims only from the Admin SDK. Do not treat `users/{uid}.role` as authority.
- Keep `staff/{authUid}` document IDs equal to `staff.authUid` so the rules can load the assignment with `get`.
- Keep guardian links and classroom staff lists server-owned.
- The inbox still reads `MockCommunicationRepository` until the shared mock/firebase switch exists in app startup. That switch is outside this module. Live chat passes a `ConversationMessageFeed` into `ChatDetailScreen`. Messages are stored at `conversations/{conversationId}/messages/{messageId}` with `senderUid`, `body`, a server timestamp, and an optional storage reference. File bytes are rejected. `clientMessageId` makes a retry from the same participant return the original message. Participants page backward from the newest `createdAt`, then message id. That subcollection order uses Firestore's automatic index for `createdAt` plus the document id. `read_cursors/{uid}` records how far that participant has read. Cursor writes stay on the callable so a client cannot advance another person's cursor.

The Firebase emulator suite was not run here because the root `firebase.json`, rules, and Functions package are coordinator-owned and are not present for this module to execute.
