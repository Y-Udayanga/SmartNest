import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { decideParentChildRead } from '../../src/modules/parent/parentChildAccess.ts';

const linkedParent = {
  callerUid: 'parent_a',
  claimRole: 'parent',
  claimNurseryId: 'nursery_a',
  userNurseryId: 'nursery_a',
  linkedStudentIds: ['stu_amaya', 'stu_kael'],
  studentId: 'stu_amaya',
  guardianUids: ['parent_a'],
  studentNurseryId: 'nursery_a',
};

describe('decideParentChildRead', () => {
  it('allows a linked guardian in the same nursery', () => {
    assert.equal(decideParentChildRead(linkedParent), 'allow');
  });

  it('denies a sibling family even when the caller names that student', () => {
    assert.equal(
      decideParentChildRead({
        ...linkedParent,
        studentId: 'stu_noah',
        guardianUids: ['parent_b'],
        studentNurseryId: 'nursery_b',
      }),
      'deny',
    );
  });

  it('denies a teacher claim and a missing caller', () => {
    assert.equal(
      decideParentChildRead({ ...linkedParent, claimRole: 'teacher' }),
      'deny',
    );
    assert.equal(
      decideParentChildRead({ ...linkedParent, callerUid: null }),
      'deny',
    );
  });

  it('denies a nursery mismatch and a guardian-list mismatch', () => {
    assert.equal(
      decideParentChildRead({ ...linkedParent, claimNurseryId: 'nursery_b' }),
      'deny',
    );
    assert.equal(
      decideParentChildRead({
        ...linkedParent,
        studentId: 'stu_kael',
        guardianUids: ['parent_b'],
      }),
      'deny',
    );
  });
});
