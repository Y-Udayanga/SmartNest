import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { createLessonPlanMutation, LessonPlanError } from './lesson_plan_service.mjs';

export const mutateTeacherLessonPlan = onCall({ region: 'us-central1' }, async (request) => {
  try {
    return await createLessonPlanMutation({
      db: getFirestore(),
      fromMillis: Timestamp.fromMillis,
      serverTimestamp: FieldValue.serverTimestamp,
    })(request);
  } catch (error) {
    if (error instanceof LessonPlanError) throw new HttpsError(error.code, error.message);
    throw error;
  }
});
