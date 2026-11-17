import { getAuth, type Auth } from 'firebase-admin/auth';
import { FieldValue, getFirestore, type Firestore } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';

/** Approve one explicitly identified registration in the caller's nursery. */
export async function handleApproveAccount(
  request: Pick<CallableRequest, 'auth' | 'data'>,
  auth: Auth,
  db: Firestore,
) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const { uid: actorUid, token } = request.auth;
  if (token.role !== 'admin' || typeof token.nurseryId !== 'string' || !token.nurseryId) {
    throw new HttpsError('permission-denied', 'Only nursery administrators can approve accounts.');
  }
  const email = request.data?.email;
  const role = request.data?.role;
  if (typeof email !== 'string' || email.length > 254 || !email.includes('@') ||
      (role !== 'parent' && role !== 'teacher')) {
    throw new HttpsError('invalid-argument', 'Enter a registered email and select Parent or Teacher.');
  }
  let account;
  try { account = await auth.getUserByEmail(email.trim().toLowerCase()); }
  catch { throw new HttpsError('not-found', 'No registered account has that email.'); }
  if (account.disabled || account.uid === actorUid || account.customClaims?.role === 'admin') {
    throw new HttpsError('failed-precondition', 'This account cannot be approved here.');
  }
  const ref = db.collection('users').doc(account.uid);
  const profile = (await ref.get()).data();
  if (!profile || profile.role !== role ||
      (profile.nurseryId && profile.nurseryId !== token.nurseryId) ||
      (account.customClaims?.nurseryId && account.customClaims.nurseryId !== token.nurseryId)) {
    throw new HttpsError('permission-denied', 'The registration role or nursery does not match.');
  }
  const batch = db.batch();
  if (role === 'teacher') {
    const matches = await db.collection('staff').where('authUid', '==', account.uid).limit(2).get();
    if (matches.docs.length > 1 || matches.docs.some(doc => doc.data().nurseryId !== token.nurseryId)) {
      throw new HttpsError('failed-precondition', 'The teacher staff record needs administrator review.');
    }
    if (matches.empty) {
      batch.create(db.collection('staff').doc(account.uid), {
        authUid: account.uid, nurseryId: token.nurseryId,
        fullName: profile.fullName || account.displayName || email,
        email: account.email, phone: profile.phoneNumber || '',
        jobTitle: 'Nursery Teacher', jobRole: 'nurseryTeacher', status: 'active',
        assignedClassroomIds: account.customClaims?.assignedClassroomIds || [],
        joiningDate: FieldValue.serverTimestamp(), createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(), qualifications: [], yearsOfExperience: 0,
      });
    }
  }
  // Claims are the authority. Write them before publishing the profile mirror,
  // which prompts connected clients to refresh their server-issued token.
  await auth.setCustomUserClaims(account.uid, {
    ...account.customClaims, role, nurseryId: token.nurseryId, verifiedAt: Date.now(),
  });
  batch.update(ref, {
    role, nurseryId: token.nurseryId, status: 'active', accountStatus: 'Active',
    updatedAt: FieldValue.serverTimestamp(),
  });
  batch.create(db.collection('audit_logs').doc(), {
    actorUid, targetUid: account.uid, nurseryId: token.nurseryId,
    action: 'APPROVE_ACCOUNT', role, timestamp: FieldValue.serverTimestamp(),
  });
  await batch.commit();
  return { success: true, uid: account.uid };
}

export const adminApproveAccount = onCall({ region: 'us-central1' }, request =>
  handleApproveAccount(request, getAuth(), getFirestore()));
