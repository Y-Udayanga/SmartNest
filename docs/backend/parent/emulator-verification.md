# Parent emulator verification

This script is the manual check for the eight parent screens. It was not
executed in this workspace: there is no root `firebase.json`, so the Firestore
emulator is not configured here. In-memory tests in
`test/backend/parent/parent_module_handoff_test.dart` cover the same allow and
deny cases.

Use two Auth emulator accounts. Do not put these passwords in source.

| Account | UID | Claim | Linked student | Expected |
| --- | --- | --- | --- | --- |
| Linked parent | `parent_linked` | `role: parent`, `nurseryId: nursery_a` | `stu_amaya` in `users/parent_linked.linkedStudentIds`, and `parent_linked` in `students/stu_amaya.guardianUids` | Reads Amaya only |
| Unrelated parent | `parent_unrelated` | `role: parent`, `nurseryId: nursery_a` | `stu_other` only. Not a guardian of `stu_amaya` | No Amaya records |

Seed `nursery_a` with one published row for `stu_amaya` in each collection
below. Leave drafts and a second family’s row in place to confirm they stay
hidden. Amounts are integer LKR minor units.

## Seed

- `attendance/stu_amaya_2026-11-13`: nurseryId, studentId, date `2026-11-13`, status `present`
- `daily_activities/act_amaya`: nurseryId, classId `class_explorers`, publicationStatus `published`, date, studentIds `['stu_amaya']`
- `meals/meal_amaya`: nurseryId, studentId, publicationStatus `published`, date, mealType `lunch`
- `home_activity_suggestions/home_amaya`: nurseryId, publicationStatus `published`, source `staff`
- `events/event_amaya`: nurseryId, published true, startsAt today, audience `parent`
- `fees/fee_amaya`: nurseryId, studentId, amountMinor `100000`, paidMinor `0`, dueAt a future `yyyy-MM-dd`
- `observations/obs_amaya`: nurseryId, studentId, classId, reviewStatus `published`, observationNotes, indicator `practicing`
- One draft observation and one `stu_other` fee with the same nursery

## Steps

1. Sign in as `parent_linked`. The shell shows loading, then Amaya. It does not show the demo child list.
2. Home: today’s attendance and the published activity appear. A missing meal stays “Menu”, not a fake “4 Meals”.
3. Activities: the published activity is visible. A draft activity is absent. Empty day shows the no-data state.
4. Attendance: the present row is visible. Another child’s attendance is absent.
5. Meals: the published lunch is visible. Deny the meals query in the emulator and confirm the error state with retry.
6. Home activities: the published suggestion is visible. Favorite writes only `users/parent_linked/home_activity_progress/stu_amaya/items/{id}`.
7. Calendar: the published event is visible. RSVP writes only `events/event_amaya/rsvps/parent_linked`.
8. Fees: the invoice is unpaid even if `status` is `paid` and `paidMinor` is 0. Pay Now is absent. The transaction subcollection is readable and not writable.
9. Summary: the published observation is visible. The draft note is absent. Attendance and meal counts say “Not recorded”.
10. Sign out and sign in as `parent_unrelated`. Amaya’s invoice, observation, meal, and attendance are absent. The shell shows no linked Amaya card.
11. Turn the network off and retry a screen. The failure state appears and does not replace records with demo children.

## Queries that need the parent index file

Deploy `docs/backend/parent/firestore.indexes.parent.json` with the root index
file. This module does not edit that root file.

- attendance: nurseryId, studentId, date
- daily_activities: nurseryId + publicationStatus or visibility + studentIds + date
- meals: nurseryId, studentId, publicationStatus, date
- home_activity_suggestions: nurseryId, publicationStatus, source
- events: nurseryId, published, startsAt
- announcements: nurseryId, publicationStatus, audience
- rsvps collection group: uid, nurseryId, studentId
- fees: nurseryId, studentId, dueAt
- observations: nurseryId, studentId, reviewStatus
- growth_passports and development_reports: nurseryId, studentId, publicationStatus
