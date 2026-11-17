# Live dashboard AI

The dashboards call the authenticated `generateAi` Firebase callable. Production
returns provider output, preserves actual errors, and discards late responses
when accounts change. Responses complete as validated messages; token streaming
is not enabled.

## Provider and billing

Production uses Vertex AI with the function runtime service account and the
GCP project's billing account. It does not use the local Gemini Developer API
key or AI Studio prepaid balance. The runtime requires `roles/aiplatform.user`.
The local `.env` remains ignored and is never packaged in Flutter.

Models are attempted in this order when requests encounter model quota or
availability failures: gemini-3.8-flash, gemini-3.6-flash, gemini-3.7-flash,
gemini-3.5-flash, gemini-3.5-flash-lite, gemini-2.5-flash-lite,
gemini-3-flash, gemini-3.1-flash-lite. Candidates are checked against Vertex's
catalogue; `gemini-3-flash` resolves to its published `gemini-3-flash-preview`
identifier. Unavailable models are skipped. Authentication, permission and
billing failures stop the chain. App request limits still apply.

## Installation verification

Callables require Firebase Authentication and App Check. Release Android APKs
use Android reCAPTCHA Enterprise, with the package registered for distribution
outside Google Play. Web uses its separate Enterprise site key. Public site keys
are in `lib/core/config/app_check_config.dart`; they are not provider credentials.
Debug builds use registered developer debug tokens; no debug token is embedded
in the release APK. App Check auto-refresh is enabled.

## Verification on November 16, 2026

The deployed callable returned HTTP 200 and real Gemini 3.8 Flash output with a
sample parent's Firebase sign-in and a temporary valid App Check token. The same
signed-in request without App Check returned HTTP 401. The temporary verification
credential was deleted. Physical-device attestation must also be checked after
installing the rebuilt APK.

Backend tests cover ordered quota fallback, catalogue filtering and model IDs.
Deploy the AI codebase using `firebase deploy --only functions:ai`.
