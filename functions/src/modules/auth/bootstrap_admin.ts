/**
 * SmartNest Admin Bootstrap Script (Local Admin SDK Execution)
 *
 * Usage:
 *   npx ts-node functions/src/modules/auth/bootstrap_admin.ts <targetUid> <nurseryId>
 *
 * Example:
 *   npx ts-node functions/src/modules/auth/bootstrap_admin.ts admin_colombo_01 nursery_colombo_01
 */

import * as admin from 'firebase-admin';
import { bootstrapRootAdmin } from './auth_claims';

async function main() {
  const args = process.argv.slice(2);
  const targetUid = args[0] || process.env.BOOTSTRAP_ADMIN_UID;
  const nurseryId = args[1] || process.env.BOOTSTRAP_NURSERY_ID || 'nursery_colombo_01';

  if (!targetUid) {
    console.error('Usage: bootstrap_admin <targetUid> [nurseryId]');
    process.exit(1);
  }

  if (!admin.apps.length) {
    admin.initializeApp();
  }

  console.log(`[BOOTSTRAP] Provisioning root admin for UID: ${targetUid}, Nursery: ${nurseryId}...`);
  try {
    const result = await bootstrapRootAdmin(targetUid, nurseryId);
    console.log(`[BOOTSTRAP SUCCESS] ${result.message}`);
    process.exit(0);
  } catch (error) {
    console.error(`[BOOTSTRAP FAILED]`, error);
    process.exit(1);
  }
}

if (require.main === module) {
  main();
}
