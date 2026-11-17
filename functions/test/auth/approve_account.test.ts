import { test } from 'node:test';
import assert from 'node:assert/strict';
import { handleApproveAccount } from '../../src/modules/auth/approve_account.ts';

function fixture(overrides: Record<string, unknown> = {}) {
  const writes: unknown[] = [];
  const profile = { role: 'parent', ...overrides };
  const account = { uid: 'registered_parent', disabled: false, customClaims: {} };
  const auth = {
    getUserByEmail: async () => account,
    setCustomUserClaims: async (uid: string, claims: unknown) => writes.push({ uid, claims }),
  };
  const batch = {
    update: (_ref: unknown, data: unknown) => writes.push(data),
    create: (_ref: unknown, data: unknown) => writes.push(data),
    commit: async () => writes.push('committed'),
  };
  const db = {
    collection: () => ({ doc: () => ({ get: async () => ({ data: () => profile }) }) }),
    batch: () => batch,
  };
  const request = {
    auth: { uid: 'administrator', token: { role: 'admin', nurseryId: 'nursery_a' } },
    data: { email: 'parent@example.com', role: 'parent' },
  };
  return { request, auth, db, account, writes };
}

test('approval requires an authenticated nursery administrator', async () => {
  const f = fixture();
  await assert.rejects(handleApproveAccount({ ...f.request, auth: undefined } as any, f.auth as any, f.db as any), { code: 'unauthenticated' });
  f.request.auth.token.role = 'parent';
  await assert.rejects(handleApproveAccount(f.request as any, f.auth as any, f.db as any), { code: 'permission-denied' });
  assert.equal(f.writes.length, 0);
});

test('approval rejects another nursery and a different requested role', async () => {
  for (const profile of [{ nurseryId: 'nursery_b' }, { role: 'teacher' }]) {
    const f = fixture(profile);
    await assert.rejects(handleApproveAccount(f.request as any, f.auth as any, f.db as any), { code: 'permission-denied' });
    assert.equal(f.writes.length, 0);
  }
});

test('approval never grants administrator privileges or enables disabled accounts', async () => {
  const f = fixture();
  f.request.data.role = 'admin';
  await assert.rejects(handleApproveAccount(f.request as any, f.auth as any, f.db as any), { code: 'invalid-argument' });
  f.request.data.role = 'parent';
  f.account.disabled = true;
  await assert.rejects(handleApproveAccount(f.request as any, f.auth as any, f.db as any), { code: 'failed-precondition' });
  assert.equal(f.writes.length, 0);
});

test('approval writes claims before the active profile and its audit record', async () => {
  const f = fixture();
  const result = await handleApproveAccount(f.request as any, f.auth as any, f.db as any);
  assert.deepEqual(result, { success: true, uid: 'registered_parent' });
  assert.equal((f.writes[0] as any).claims.nurseryId, 'nursery_a');
  assert.equal((f.writes[0] as any).claims.role, 'parent');
  assert.equal((f.writes[1] as any).accountStatus, 'Active');
  assert.equal((f.writes[2] as any).action, 'APPROVE_ACCOUNT');
  assert.equal(f.writes[3], 'committed');
});

test('teacher approval creates an active staff projection and blocks cross-nursery staff conflicts', async () => {
  for (const conflict of [false, true]) {
    const f = fixture({role:'teacher',fullName:'Registered Teacher'});
    f.request.data.role = 'teacher';
    const collection = f.db.collection;
    (f.db as any).collection = (name: string) => name === 'staff' ? {
      where: () => ({limit: () => ({get: async () => ({empty:!conflict,docs:conflict?[{data:()=>({nurseryId:'other'})}]:[]})})}),
      doc: () => ({}),
    } : collection();
    if (conflict) {
      await assert.rejects(handleApproveAccount(f.request as any,f.auth as any,f.db as any),{code:'failed-precondition'});
      assert.equal(f.writes.length,0);
    } else {
      await handleApproveAccount(f.request as any,f.auth as any,f.db as any);
      assert.equal((f.writes[0] as any).jobRole,'nurseryTeacher');
      assert.equal((f.writes[0] as any).status,'active');
      assert.equal((f.writes[0] as any).authUid,'registered_parent');
    }
  }
});
