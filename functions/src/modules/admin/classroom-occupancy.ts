import type { Firestore } from 'firebase-admin/firestore';

/** The student record is the single source of classroom occupancy. */
export function activeClassroomStudents(db: Firestore, nurseryId: string, classroomId: string) {
  return db.collection('students').where('nurseryId', '==', nurseryId)
    .where('classroomId', '==', classroomId).where('status', '==', 'active');
}
