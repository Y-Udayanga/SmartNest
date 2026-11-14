/**
 * SmartNest Auth Emulator Seed Fixture
 *
 * Seeds Firebase Auth and Cloud Firestore with standard pre-provisioned identities
 * conforming to the Frozen v1 Schema and RBAC Custom Claims specifications.
 *
 * Usage:
 *   npx ts-node functions/src/modules/auth/emulator_seed.ts
 */

import * as admin from 'firebase-admin';
import { bootstrapRootAdmin, assignVerifiedUserRole } from './auth_claims';

export interface SeedUser {
  uid: string;
  email: string;
  password: string;
  fullName: string;
  role: 'admin' | 'teacher' | 'parent' | 'pending';
  nurseryId: string;
  assignedClassroomIds?: string[];
  linkedStudentIds?: string[];
  isVerified: boolean;
}

export const SEED_USERS: SeedUser[] = [
  {
    uid: 'admin_colombo_01',
    email: 'admin@smartnest.demo',
    password: 'DemoPassword123!',
    fullName: 'Ananda Wickramasinghe',
    role: 'admin',
    nurseryId: 'nursery_colombo_01',
    isVerified: true,
  },
  {
    uid: 'teacher_colombo_01',
    email: 'teacher@smartnest.demo',
    password: 'DemoPassword123!',
    fullName: 'Dushmanthi Nanayakkara',
    role: 'teacher',
    nurseryId: 'nursery_colombo_01',
    assignedClassroomIds: ['class_explorers_01', 'class_discoverers_02'],
    isVerified: true,
  },
  {
    uid: 'parent_colombo_01',
    email: 'parent@smartnest.demo',
    password: 'DemoPassword123!',
    fullName: 'Kasuni Perera',
    role: 'parent',
    nurseryId: 'nursery_colombo_01',
    linkedStudentIds: ['student_amaya_01'],
    isVerified: true,
  },
  {
    uid: 'pending_user_01',
    email: 'pending@smartnest.demo',
    password: 'DemoPassword123!',
    fullName: 'Pending Applicant',
    role: 'pending',
    nurseryId: 'nursery_colombo_01',
    isVerified: false,
  },
];

export async function seedAuthEmulator(
  auth: admin.auth.Auth = admin.auth(),
  firestore: admin.firestore.Firestore = admin.firestore()
): Promise<void> {
  console.log('[SEED] Starting Auth Emulator and Firestore seeding...');

  for (const user of SEED_USERS) {
    try {
      // 1. Create or update Auth user
      try {
        await auth.getUser(user.uid);
        await auth.updateUser(user.uid, {
          email: user.email,
          password: user.password,
          displayName: user.fullName,
        });
      } catch {
        await auth.createUser({
          uid: user.uid,
          email: user.email,
          password: user.password,
          displayName: user.fullName,
        });
      }

      // 2. Set Claims
      if (user.isVerified) {
        if (user.role === 'admin') {
          await bootstrapRootAdmin(user.uid, user.nurseryId, auth, firestore);
        } else {
          await assignVerifiedUserRole(
            { role: 'admin', nurseryId: user.nurseryId, uid: 'admin_colombo_01' },
            {
              targetUid: user.uid,
              role: user.role,
              nurseryId: user.nurseryId,
              assignedClassroomIds: user.assignedClassroomIds,
            },
            auth,
            firestore
          );
        }
      } else {
        // Quarantine pending user
        await auth.setCustomUserClaims(user.uid, {});
        await firestore.collection('users').doc(user.uid).set(
          {
            id: user.uid,
            fullName: user.fullName,
            email: user.email,
            role: 'pending',
            accountStatus: 'Pending Verification',
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );
      }

      console.log(`[SEED] Provisioned ${user.role.toUpperCase()}: ${user.email} (${user.uid})`);
    } catch (err) {
      console.error(`[SEED ERROR] Failed to provision ${user.email}:`, err);
    }
  }

  console.log('[SEED] Emulator seeding completed successfully.');
}

if (require.main === module) {
  if (!admin.apps.length) {
    admin.initializeApp();
  }
  seedAuthEmulator()
    .then(() => process.exit(0))
    .catch((e) => {
      console.error(e);
      process.exit(1);
    });
}
