import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { createDailyActivityMutation, DailyActivityError } from './daily_activity_service.mjs';

export const mutateTeacherDailyActivity = onCall({ region: 'us-central1' }, async (request) => {
  try {
    return await createDailyActivityMutation({
      db: getFirestore(),
      fromMillis: Timestamp.fromMillis,
      serverTimestamp: FieldValue.serverTimestamp,
    })(request);
  } catch (error) {
    if (error instanceof DailyActivityError) throw new HttpsError(error.code, error.message);
    throw error;
  }
});
