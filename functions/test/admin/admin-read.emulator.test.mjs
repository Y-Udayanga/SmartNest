import assert from 'node:assert/strict';
import { test } from 'node:test';

const project = 'demo-smartnest-admin';
const host = process.env.FIRESTORE_EMULATOR_HOST;
assert.match(host ?? '', /^(127\.0\.0\.1|localhost):\d+$/);
const root = `http://${host}/v1/projects/${project}/databases/(default)/documents`;
const collections = ['students', 'staff', 'classrooms', 'fees'];

// The local emulator accepts unsigned Firebase ID tokens for rules tests.
function token(uid, role, nurseryId) {
  const now = Math.floor(Date.now() / 1000);
  const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
  return [
    encode({ alg: 'none', typ: 'JWT' }),
    encode({
      iss: `https://securetoken.google.com/${project}`, aud: project,
      sub: uid, user_id: uid, iat: now, exp: now + 3600, auth_time: now,
      firebase: { sign_in_provider: 'custom' }, role, nurseryId,
    }),
    '',
  ].join('.');
}

function request(path, bearer, method = 'GET', body) {
  return fetch(root + path, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(bearer ? { Authorization: `Bearer ${bearer}` } : {}),
    },
    body: body && JSON.stringify(body),
  });
}

function query(collectionId, bearer, nurseryId) {
  return request(':runQuery', bearer, 'POST', {
    structuredQuery: {
      from: [{ collectionId }],
      ...(nurseryId ? { where: { fieldFilter: {
        field: { fieldPath: 'nurseryId' },
        op: 'EQUAL',
        value: { stringValue: nurseryId },
      } } } : {}),
    },
  });
}

test('admin reads are restricted to the nursery claim and exact query scope', async () => {
  const north = token('north-admin', 'admin', 'north');
  const south = token('south-admin', 'admin', 'south');
  const parent = token('unrelated-parent', 'parent', 'north');
  const teacher = token('unassigned-teacher', 'teacher', 'north');

  for (const nurseryId of ['north', 'south']) {
    const fields = { nurseryId: { stringValue: nurseryId } };
    for (const collection of ['nurseries', ...collections]) {
      const response = await request(`/${collection}/${nurseryId}`, 'owner', 'PATCH', { fields });
      assert.equal(response.status, 200, await response.text());
    }
  }

  assert.equal((await request('/nurseries/north', north)).status, 200);
  assert.equal((await request('/nurseries/south', north)).status, 403);
  assert.equal((await request('/nurseries/north', parent)).status, 403);
  assert.equal((await request('/nurseries/north', teacher)).status, 403);

  for (const collection of collections) {
    const result = await query(collection, north, 'north');
    assert.equal(result.status, 200);
    const docs = (await result.json()).flatMap((entry) => entry.document?.name ?? []);
    assert.deepEqual(docs, [`projects/${project}/databases/(default)/documents/${collection}/north`]);
    assert.equal((await query(collection, north)).status, 403);
    assert.equal((await query(collection, south, 'north')).status, 403);
    assert.equal((await query(collection, parent, 'north')).status, 403);
    assert.equal((await query(collection, teacher, 'north')).status, 403);
    assert.equal((await query(collection, null, 'north')).status, 403);
    assert.equal((await request(`/${collection}/north`, north, 'DELETE')).status, 403);
  }
});
