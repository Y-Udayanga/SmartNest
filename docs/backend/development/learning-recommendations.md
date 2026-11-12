# Safe Learning Recommendation Adapters

## Overview
The `DevelopmentRecommendationRepository` provides deterministic, safe, and source-linked educational home learning recommendations. It bridges classroom observations and verified AI reflections to approved home activity suggestions for parents and educators, strictly adhering to the SmartNest pediatric and privacy governance model.

## Core Principles

### 1. Zero Diagnostic Terminology (Diagnostic Safety Policy)
SmartNest learning recommendations must remain positive, strengths-based, and educational invitations for playful parent-child bonding. Recommendations are strictly forbidden from offering medical, psychological, behavioral, or developmental diagnoses.

The `RecommendationSafetyValidator` enforces word-boundary regex checks against prohibited terms, including:
- `autism`, `autistic`
- `adhd`, `add`, `deficit`
- `disorder`
- `delayed`, `delay`
- `abnormal`
- `pathology`, `pathological`
- `syndrome`
- `clinical`
- `diagnose`, `diagnosis`, `diagnostic`
- `dyspraxia`, `dyslexia`
- `sensory processing disorder`
- `mental age`, `iq`
- `deficiency`, `handicap`, `impairment`
- `atypical development`, `behavioral issue`, `behavior problem`, `maladjusted`

Any attempt to construct, save, or edit a recommendation containing these terms raises a `RecommendationSafetyException` and is blocked immediately. Unsafe or unreviewed AI outputs are automatically rejected during recommendation aggregation.

### 2. Deterministic Source Mapping
Recommendations are generated deterministically:
1. **Source Observations**: The repository queries authorized observations for the student in the nursery. For parents, only observations with `reviewStatus == 'published'` are eligible.
2. **Interest & Category Extraction**: The system tallies engagement across EYFS categories (`creativityAndImagination`, `communicationAndLanguage`, `physicalAndMotor`, etc.) and extracts child interests from `observedInterests`.
3. **Approved Home Activity Matching**: Pre-approved home activities (`home_activity_suggestions/{id}`) matching active categories are prioritized.
4. **Reviewed AI Narrative Integration**: Reviewed AI insights (`ai_results/{id}`) with verified safety are mapped to supporting observation IDs.
5. **Safe Foundational Fallback**: When a child has zero published observations, the repository serves safe foundational play activities (e.g. tactile finger painting, picture book recounts) ensuring parents always experience a welcoming empty state.

### 3. Educator Attribution & Collaborative Editing
- **Transparent Provenance**: Each AI-assisted recommendation is tagged with `RecommendationAiAttribution` documenting the generative model (`gemini-3.8-flash`), source `aiResultId`, educator reviewer (`reviewedBy`), and timestamp (`reviewedAt`).
- **Educator Customization**: Authorized teachers and administrators can customize the title, description, and follow-up activities via `editRecommendation(...)`. The repository marks `isEducatorEdited: true`, preserves `originalAiText`, and re-validates diagnostic safety.
- **Parent Access Guard**: Parents are strictly restricted from editing or approving recommendations.

### 4. Parent Privacy & Category Explanations
- **Strict Note Redaction**: Educator internal notes (`observationNotes`) are strictly omitted from recommendation views.
- **Supportive Context**: Recommendations explain *why* an activity is suggested using supporting category names and observation titles (e.g., *"Suggested because Amaya engaged in Creativity & Imagination experiences such as 'Leaves & Clay Modeling'"*), fostering transparent communication without exposing sensitive teacher notes.

---

## Firestore Rules & Index Proposal

### Collections
1. `home_activity_suggestions/{suggestionId}`:
   ```text
   - nurseryId: string
   - category: string
   - published: boolean
   - title: string
   - description: string
   - followUp: string
   - materials: list<string>
   - steps: list<string>
   - durationMinutes: int
   ```
2. `ai_results/{aiResultId}`:
   ```text
   - nurseryId: string
   - studentId: string
   - reviewed: boolean
   - category: string
   - sanitizedOutput: string
   - homeFollowUpActivity: string
   - modelUsed: string
   - reviewedBy: string
   - reviewedAt: timestamp
   ```
3. `recommendations/{recommendationId}`:
   ```text
   - id: string
   - studentId: string
   - nurseryId: string
   - title: string
   - description: string
   - homeFollowUpActivity: string
   - category: string
   - ageBand: string
   - durationMinutes: int
   - materials: list<string>
   - steps: list<string>
   - sourceObservationIds: list<string>
   - supportingCategories: list<string>
   - parentExplanation: string
   - attribution: map
   - isApproved: boolean
   - isPublished: boolean
   - createdAt: timestamp
   - updatedAt: timestamp
   ```

### Proposed Firestore Security Rules
```javascript
match /home_activity_suggestions/{suggestionId} {
  allow read: if request.auth != null &&
    (resource.data.published == true || request.auth.token.role in ['teacher', 'admin']) &&
    resource.data.nurseryId == request.auth.token.nurseryId;
  allow write: if request.auth != null && request.auth.token.role in ['admin', 'teacher'];
}

match /ai_results/{aiResultId} {
  allow read: if request.auth != null &&
    resource.data.nurseryId == request.auth.token.nurseryId &&
    (
      request.auth.token.role in ['teacher', 'admin'] ||
      (request.auth.token.role == 'parent' && resource.data.studentId in request.auth.token.studentIds && resource.data.reviewed == true)
    );
  allow write: if request.auth != null && request.auth.token.role in ['teacher', 'admin'];
}

match /recommendations/{recommendationId} {
  allow read: if request.auth != null &&
    resource.data.nurseryId == request.auth.token.nurseryId &&
    (
      request.auth.token.role in ['teacher', 'admin'] ||
      (request.auth.token.role == 'parent' && resource.data.studentId in request.auth.token.studentIds && resource.data.isPublished == true)
    );
  allow write: if request.auth != null && request.auth.token.role in ['teacher', 'admin'];
}
```

### Composite Indexes Required
- `home_activity_suggestions`: `nurseryId` (ASC), `published` (ASC), `category` (ASC)
- `ai_results`: `nurseryId` (ASC), `studentId` (ASC), `reviewed` (ASC)
- `recommendations`: `nurseryId` (ASC), `studentId` (ASC), `isPublished` (ASC)
