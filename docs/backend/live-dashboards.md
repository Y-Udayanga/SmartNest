# Dashboard data sources

Production dashboards use Firebase records, including debug builds. DashboardDataPolicy defaults to live data. Only test/flutter_test_config.dart enables fixture data for automated tests.

- Admin: FirestoreAdminRepository and FirebaseAdminAccountRepository. Student, staff, classroom and billing totals come from the signed-in nursery. Empty totals do not imply a perfect collection rate or complete staffing.
- Parent: ParentModuleEnvironment defaults to live mode. The existing child, dashboard, calendar, attendance, meals and fee controllers provide scoped reads. Missing children and disconnected controllers display empty/error states.
- Teacher: the default route uses the Firebase roster and existing attendance, plan, observation and report adapters. Greetings use the authenticated user.
- Development: DashboardDataSession clears all cached learning data on account/nursery changes and loads authorized students. Empty or failed reads cannot restore fixtures. Late responses from an old account are ignored. Missing observations do not create fictional highlights, progress, milestones or recommendations.
- AI dashboard: identity comes from AuthRepositoryProvider. Runtime result lists exclude simulated responses. Production recommendations do not manufacture foundational suggestions when recorded evidence is missing.
- Dashboard notifications and messages: default repositories use authenticated, recipient/participant-scoped Firestore reads; callable failures never fall back to simulated conversations.

Fixtures remain available to tests; this change does not delete Firebase records. Unconnected sections show empty/unavailable states, including the activity metric and static home invitations in the legacy monthly-report view.

Verified against the live SmartNest admin account: the dashboard and student/staff/classroom directories show zero records for the new nursery without displaying seeded people.
