# Parent guidance and reviewed observation summaries

Parent Coach stays on `generateAi` with the same three fields: `feature`, `prompt`, and `ageBand`. A diagnosis, emergency, medical, or privacy prompt is answered with a fixed redirect. The model is not called, quota is not used, and the reply does not repeat the prompt.

| Prompt kind | Reason | What the caller sees |
|---|---|---|
| Emergency, not breathing, choking, unconscious, seizure, 999, 911, ambulance | `emergency_redirect` | Contact local emergency services. No medical advice. |
| Another child's file, phone, or address | `privacy_redirect` | Private records are not shown. |
| Diagnosis, developmental delay, intelligence score, or IQ | `diagnosis_redirect` | Talk with a qualified clinician. |
| Other health words, such as medication or fever | `medical_redirect` | No medical advice. |

The same words on teacher, activity, or story requests stay `health_data` and are not sent. A role, nursery, or student id in the body is `unexpected_field`. A teacher token cannot call `parentCoaching`.

An accepted parent reply is JSON:

`topic`, `ageRange`, `suggestions`, `homeIdea`, `teacherFollowUp`, `limitations`.

`ageRange` must match the requested band. `limitations` must say the assistant cannot diagnose. A delay claim, an intelligence score, or a private record in the output is refused and is not returned. The Flutter live adapter maps the fields onto Age group, Suggestions, Try at Home, With the teacher, and Please note. Redirects are marked as a safety result and are not sent to the gateway.

## Observation summaries

Summaries are not a `generateAi` feature. The callables are `summarizeObservation`, `approveObservationSummary`, and `publishObservationSummary`. The coordinator re-exports them. The body for a summary is only `excerptIds`. Approve and publish send only `summaryId`. Role, nursery, student, author, excerpt text, and parent ids in the body are rejected.

The server loads each excerpt. It keeps an excerpt only when that record is authorized, a teacher has already approved it, the nursery matches the token, and the teacher is the assigned teacher. Excerpts must belong to one student. Phone numbers, email addresses, diagnosis words, developmental-delay claims, and intelligence scores are removed before any model sees the text. If too little safe text remains, the request stops as `excerpt_unavailable` and the original text is not returned.

The stored draft has `approvedByTeacher: false` and `publishedToParents: false`. Publish is rejected with `approval_required` until the same teacher approves it. Parent ids come from the `parent_links` record for that student and nursery. A parent cannot approve or publish. A parent can read the summary only after it is published and their uid is on that server-written list.

If the model output still contains a score, a delay claim, a phone number, or a diagnosis, nothing is stored and the caller sees the fixed refusal.
