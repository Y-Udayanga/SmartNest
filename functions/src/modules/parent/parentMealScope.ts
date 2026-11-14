export interface ParentMealInput {
  publicationStatus: string | null;
  studentId: string | null;
  nurseryId: string | null;
  date: string | null;
  mealType: string | null;
  consumptionStatus: string | null;
}

function clean(value: string | null): string {
  return value?.trim() ?? '';
}

/** Staff consumption field only. Free text is not an intake. */
export function parentMealConsumption(
  status: string | null,
): 'all' | 'most' | 'some' | 'none' | 'notRecorded' {
  switch (clean(status).replaceAll(/[\s-]/g, '').toLowerCase()) {
    case 'all':
    case 'ateall':
    case 'ate_all':
      return 'all';
    case 'most':
    case 'atemost':
    case 'ate_most':
      return 'most';
    case 'some':
    case 'atesome':
    case 'ate_some':
      return 'some';
    case 'none':
    case 'untouched':
      return 'none';
    default:
      return 'notRecorded';
  }
}

function mealTypeName(value: string | null): string | null {
  switch (clean(value).replaceAll(/[\s-]/g, '').toLowerCase()) {
    case 'breakfast':
      return 'breakfast';
    case 'morningsnack':
    case 'morning_snack':
      return 'morningSnack';
    case 'lunch':
      return 'lunch';
    case 'afternoonsnack':
    case 'afternoon_snack':
      return 'afternoonSnack';
    default:
      return null;
  }
}

/** Published meal for this child and day. Drafts and other families are dropped. */
export function keepParentMeal(
  input: ParentMealInput,
  studentId: string,
  nurseryId: string,
  day: string,
  mealType: string | null,
): boolean {
  if (clean(input.publicationStatus) !== 'published') return false;
  if (clean(input.studentId) !== studentId.trim()) return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  if (clean(input.date) !== day.trim()) return false;
  const type = mealTypeName(input.mealType);
  if (type == null) return false;
  if (mealType != null && type !== mealType) return false;
  return true;
}

/** Diet labels come from the student profile, never from a meal document. */
export function parentDietLabels(profile: Record<string, unknown> | null, key: string): string[] {
  const raw = profile?.[key];
  if (!Array.isArray(raw)) return ['Not recorded'];
  const values = raw
    .filter((item): item is string => typeof item === 'string')
    .map((item) => item.trim())
    .filter((item) => item.length > 0);
  return values.length === 0 ? ['Not recorded'] : values;
}
