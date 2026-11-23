# Dashboard cleanup — 16 November 2026

Production continues to use Firebase Authentication and Firestore. Test fixture
repositories are available only through the explicit fixture policy.

## Live database cleanup

Removed the Firebase Authentication identities and matching `users` documents
for `parent.smartnest@parent.com` and `teacher.smartnest@teacher.com`. Removed
the two `students` documents `sample_aanya_fernando_20220314` and
`sample_nilan_fernando_20230822` after checking their `isTestRecord: true`
markers. Verified that four authentication accounts remain and the students
collection has no records. Real registered profiles were preserved.

The owner explicitly requested keeping `admin.smartnest@admin.com` as the
administrator login. It remains the sole administrator account.

## Application changes

- Registration reports a saved account and its actual verification status.
  It keeps the new Firebase session for the verification screen. Returning to
  sign-in signs out that session first. Failed profile persistence fails
  registration and attempts to remove the newly created identity.
- Authentication listens to profile updates. Role changes prompt a fresh
  server-issued token; profile fields cannot grant privileges. Production
  authentication has no artificial delay or forced-token-refresh loop.
- Parent child links and linked student documents trigger scoped reloads.
  Reads remain limited to authorized document IDs. Student reads run together.
  Development records also reload when the parent's linked student IDs change.
- The parent header, navigation, and footer remain visible while loading,
  empty, or denied. Profile access does not require an enrolled child. All
  three main dashboards include a persistent footer.
- Teacher profiles support the backend's `accountStatus` field when `status`
  is absent, while still requiring trusted teacher and nursery claims.
- Removed unresolved merge markers in the AI navigation and screens that
  prevented dashboard widget tests from compiling. Live AI reset behavior
  continues to use the Firebase callable client.

## Backend availability

Initial checks found Cloud Functions disabled on `poetic-nova-514015-q5`.
The `adminStudentEnrollment` and `setUserRole` URLs returned HTTP 404.
The missing Functions package, bundled build, and deployment configuration
have been added. The separate `dashboard` codebase exports the existing enrollment, staff,
classroom, billing, event, and teacher mutation handlers. An authenticated
`adminApproveAccount` callable and an administrator approval dialog approve
an exact registered email after checking its requested role and nursery.
Approval cannot grant administrator privileges or take over another nursery's
account. Its authorization and write ordering have four passing backend tests.

The Cloud Functions and Cloud Billing APIs were enabled successfully. The
existing project has billing enabled. All ten dashboard callables deployed
successfully to `us-central1` in the `dashboard` codebase.
The dashboard codebase uses `src/dashboard.ts` and does not require the
unrelated Gemini secret. The AI entry point remains in `src/index.ts`.

The initial deployment also identified missing source-build permissions.
Granted `roles/cloudbuild.builds.builder` to the build account
`824257366019-compute@developer.gserviceaccount.com`, following Google's
[build service account guidance](https://docs.cloud.google.com/functions/docs/troubleshooting#build-service-account).
Dashboard functions run as the existing Firebase Admin SDK service account;
they do not rely on giving the compute account access to application records.
Each function is limited to five instances.
The callable transport allows app requests to reach the handlers; each handler
enforces the Firebase identity and nursery/role checks. Build images older than
one day are automatically removed from the functions artifact repository.

## Validation

The production web release build passed. The latest focused regression run
passed 26 authentication, header, and live-directory tests. Four account
approval authorization and write-ordering tests passed. Focused application
analysis reports no issues. One emulator-only parent isolation test remains
skipped because the emulator/rules harness is not configured.
All ten deployed functions were verified `ACTIVE`, using the configured
Firebase Admin SDK service account and the five-instance limit. Live requests
without a Firebase session return the expected `401 UNAUTHENTICATED` response
from every callable.

Empty dashboards are currently accurate: there are no real enrolled student
or classroom records. A child's typed name during registration is a request,
not an enrollment or a verified guardian relationship.
