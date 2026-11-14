# Activity and story generation

Activity ideas and stories use the same `generateAi` callable. The body is still only `feature`, `prompt`, and `ageBand`. The Flutter live payload may append allowlisted lines to the prompt: location, duration, materials, theme, setting, and reading length. It does not append a child name, a role, or an account id.

## Activity

The model returns one JSON object: `title`, `ageRange`, `location`, `durationMinutes`, `materials`, `steps`, `supervision`, `objective`.

- `ageRange` must be the requested age band. Younger bands keep the shorter duration cap.
- `location` is Home, Classroom, or Outdoors, and it must match a Location line in the prompt.
- A Duration line limits the minutes. A Materials line limits the items to that safe list. `No Special Materials` allows only that label.
- `supervision` must say an adult supervises. Banned small, hot, or harsh materials are refused.
- The live result maps onto the existing activity headings: Age group, Duration, Materials, Steps, Safety guidance, and Learning objective.

## Story

The model returns `title`, `theme`, `ageRange`, `setting`, `length`, `readingMinutes`, `character`, `text`, and `learning`.

- Length is `short`, `medium`, or `long`. Ages 2–3 cannot use long.
- Theme, setting, and length must match those lines when the prompt includes them. `flower patch` means Garden, and `quiet rest` means Bedtime.
- The text stays inside the length cap and must not be graphic.
- The live result maps onto Story, Theme, Character, Reading time, Learning theme, and Setting.

## Refusal

A graphic request, a banned material, or a request for a picture is refused before the model is called. If the model returns graphic text, a picture field, or an image link, the chain stops. The caller sees a fixed sentence. The unsafe text and the link are not returned. Invalid JSON is tried on the next approved model. This module does not generate or pretend to attach an illustration.

Parent coaching stays plain text. Demo screens still use `MockAIService`. No new Firestore rules are required; these results are not stored yet.
