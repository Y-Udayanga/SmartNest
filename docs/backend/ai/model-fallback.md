# Model fallback

`generateAi` asks `@google/genai` for models in this order:

1. `gemini-3.8-flash`
2. `gemini-3.6-flash`
3. `gemini-3.7-flash`
4. `gemini-3.5-flash`
5. `gemini-3.5-flash-lite`
6. `gemini-2.5-flash-lite`
7. `gemini-3-flash-preview` (the verified replacement for a bare `gemini-3-flash` id)
8. `gemini-3.1-flash-lite`

Before any generation, the callable lists the models visible to the bound key and keeps only those whose actions include `generateContent`. The team order is preserved. A model that is missing from that list, including `gemini-2.5-flash-lite` on a new project, is not called.

The next candidate is tried only after a 429, a 5xx response, a timeout, or a model-unavailable response such as 404. The wait between those attempts grows exponentially and includes jitter. A request also stops when the total latency or the number of generation calls reaches its budget.

These responses stop the chain immediately: invalid credentials (401), permission denied (403), unsafe or blocked content, and other bad requests. An authentication or permission failure also opens a circuit so the next request does not call the provider again until the cooldown ends. Repeated availability failures open a circuit for that model only.

`modelUsed` is the candidate that returned the text. A failed candidate is not reported as the model that answered. Provider error text is not returned to the app.

The circuit lives in the function instance. It is not a Firestore collection, so no new rules or indexes are required for this task.
