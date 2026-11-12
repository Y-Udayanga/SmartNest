import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { ClassroomOperationsError, createClassroomOperations } from './classroom_operations.mjs';

export const mutateTeacherClassroom = onCall({ region: 'us-central1' }, async (request) => {
  try {
    return await createClassroomOperations({
      db: getFirestore(), fromMillis: Timestamp.fromMillis, serverTimestamp: FieldValue.serverTimestamp,
    })(request);
  } catch (error) {
    if (error instanceof ClassroomOperationsError) throw new HttpsError(error.code, error.message);
    throw error;
  }
});
