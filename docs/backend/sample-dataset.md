# Working sample accounts and dashboard fixes

Created November 16, 2026 in project `poetic-nova-514015-q5`, nursery `smartnest`.
The identities are fictional; all accounts authenticate through Firebase and
their linked records are stored in Firestore. They are not client fixtures.
The placeholder email addresses use `example.com` and cannot receive account mail.

| Parent accounts | Children per account | Total children |
|---|---|---|
| 01–03 | 2 | 6 |
| 04–07 | 3 | 12 |
| 08–10 | 4 | 12 |

Five new teachers have one classroom each, with six students in each room.
All 15 new accounts have approved roles and nursery claims. Parent profile links
and student guardian lists agree. Records carry `datasetId: sample-20261116` for
identification, and remain visible in operational dashboard reads.

An existing approved teacher had no staff projection. That missing record was
created without changing the account's password or classroom assignments.
Current nursery totals are 30 students, six staff and five classrooms.

Passwords and the credential handoff are deliberately excluded from Git. They
are available locally under `.dart_tool/sample-accounts/` as Markdown and CSV.
No existing account passwords were changed, and no existing pending account
was automatically approved.

## Admin updates

The home page shows an admin-only pending account list, including unassigned
registrations. It refreshes every 30 seconds and after approval, and also has a
manual refresh action. The server excludes other nurseries and administrator
registrations. Teacher approval now creates the missing staff projection so
live staff totals can update from Firestore snapshots.

The existing home totals already subscribe to Firestore. With saved student,
staff and classroom records, those subscriptions display real populated totals.
Teacher student mapping now handles `dateOfBirth`, matching the enrollment schema.

## AI chatbot

The admin, parent and teacher dashboard shells expose an AI Chat button,
including parent empty states and unassigned teacher states. A conversational
screen submits the current question and a bounded recent-response context to
the authenticated, App Check protected `generateAi` callable. It uses the new
role-authorized `assistantChat` feature and displays validated provider output.
Errors remain errors; no fallback sample replies are created. Changing accounts
clears the conversation and drops late responses.

Gemini's configured project still returned HTTP 402 (prepaid credits depleted)
in the live verification. The UI and backend are connected, but generated replies
cannot complete until provider billing is funded.

## Firestore rules

The live database previously used expiring public read/write rules. Root
`firestore.rules` now integrates the existing parent, teacher, admin and
communication contracts with validated private-profile registration/updates.
These are prototype Security Rules that should be reviewed before wider release.
Unknown paths default to deny; authorization changes remain server-only.

Live checks passed for all 15 sign-ins, all 30 parent child reads and all five
teacher roster queries. Cross-parent student reads, foreign private-profile
reads, anonymous reads and client role escalation were denied.

The pending-list, approval and AI functions were deployed. Their deployed
endpoints reject unauthenticated requests. Live admin sign-in verification
was not automated: the local operator cannot mint administrator ID tokens.
No permissions were broadened to bypass that restriction.
