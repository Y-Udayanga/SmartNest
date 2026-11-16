# Live dashboard AI

The parent, teacher and administrator dashboard panels call the authenticated
`generateAi` Firebase callable. Production rejects fixture responses. Pending
requests show a real loading state; failures remain errors without a generated
sample answer. Account changes discard late responses.

Successful output appears in colored sections with its response time and provider
model. Generation completes as a single validated response; this is not token
streaming. Administrator insights use only the current anonymous repository
totals included in the prompt, with missing information explicitly identified.

The `ai` Functions codebase contains generation, history, result actions and
observation/lesson actions. Deploy from the repository root:

```powershell
npm --prefix functions ci
firebase deploy --project poetic-nova-514015-q5 --only functions:ai
```

`GEMINI_API_KEY` is a server Secret Manager secret. The local `.env` is ignored
and is not a Flutter asset. A replacement local key must also update the deployed
secret and bound function revision. Never add the Gemini key to Flutter source.

Web App Check uses the public reCAPTCHA Enterprise site key in
`lib/core/config/app_check_config.dart`. Its configured domains include localhost,
127.0.0.1 and the project's Firebase Hosting domains. Add other production domains
to the Enterprise key before using them. Native builds retain their platform
App Check providers and require the corresponding Firebase registration.

## Verification on November 16, 2026

- All nine AI functions deployed successfully to `us-central1`.
- An unauthenticated call to the deployed generation endpoint returned 401.
- 62 backend AI tests and 50 Flutter backend/AI tests passed.
- A direct generation request using the configured local key returned HTTP 402:
  prepaid credits depleted. No real generated response was returned in this test.
  Fund the associated project at https://ai.studio/projects before checking the
  authenticated generation flow end to end.

Provider billing failures stop immediately without retrying alternative models.
The application displays an actionable error instead of sample output.
