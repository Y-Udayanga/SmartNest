import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  keepParentHomeProgress,
  keepParentHomeSuggestion,
} from '../../src/modules/parent/parentHomeActivityScope.ts';

const staff = {
  publicationStatus: 'published',
  nurseryId: 'nursery_a',
  source: 'staff',
  reviewStatus: null,
  studentIds: ['stu_amaya'],
  targetChildId: null,
};

describe('parent home activity scope', () => {
  it('keeps published staff and approved AI, not drafts or another child', () => {
    assert.equal(
      keepParentHomeSuggestion(staff, 'stu_amaya', 'nursery_a'),
      true,
    );
    assert.equal(
      keepParentHomeSuggestion(
        { ...staff, publicationStatus: 'draft' },
        'stu_amaya',
        'nursery_a',
      ),
      false,
    );
    assert.equal(
      keepParentHomeSuggestion(
        { ...staff, source: 'ai', reviewStatus: 'pending' },
        'stu_amaya',
        'nursery_a',
      ),
      false,
    );
    assert.equal(
      keepParentHomeSuggestion(
        { ...staff, source: 'ai', reviewStatus: 'approved' },
        'stu_amaya',
        'nursery_a',
      ),
      true,
    );
    assert.equal(
      keepParentHomeSuggestion(staff, 'stu_noah', 'nursery_a'),
      false,
    );
  });

  it('keeps progress only for the signed-in parent and linked student', () => {
    const progress = {
      activityId: 'garden',
      studentId: 'stu_amaya',
      nurseryId: 'nursery_a',
      favorite: true,
      completed: false,
    };
    assert.equal(
      keepParentHomeProgress(
        progress,
        'garden',
        'stu_amaya',
        'nursery_a',
        'parent_a',
        'parent_a',
      ),
      true,
    );
    assert.equal(
      keepParentHomeProgress(
        progress,
        'garden',
        'stu_amaya',
        'nursery_a',
        'parent_a',
        'parent_b',
      ),
      false,
    );
    assert.equal(
      keepParentHomeProgress(
        progress,
        'garden',
        'stu_kael',
        'nursery_a',
        'parent_a',
        'parent_a',
      ),
      false,
    );
  });
});
