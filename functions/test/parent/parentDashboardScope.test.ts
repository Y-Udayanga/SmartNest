import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  keepParentActivity,
  keepParentAnnouncement,
  keepParentEvent,
} from '../../src/modules/parent/parentDashboardScope.ts';

const activity = {
  publicationStatus: 'published',
  nurseryId: 'nursery_a',
  classId: 'class_explorers',
  studentIds: ['stu_amaya'],
  date: '2026-11-12',
};

describe('parent dashboard scope', () => {
  it('keeps a published activity for the selected child only', () => {
    assert.equal(
      keepParentActivity(activity, 'stu_amaya', 'nursery_a', 'class_explorers', '2026-11-12'),
      true,
    );
    assert.equal(
      keepParentActivity(
        { ...activity, publicationStatus: 'draft' },
        'stu_amaya',
        'nursery_a',
        'class_explorers',
        '2026-11-12',
      ),
      false,
    );
    assert.equal(
      keepParentActivity(activity, 'stu_noah', 'nursery_a', 'class_explorers', '2026-11-12'),
      false,
    );
  });

  it('keeps parent notices and this classroom only', () => {
    assert.equal(
      keepParentAnnouncement(
        {
          publicationStatus: 'published',
          nurseryId: 'nursery_a',
          audience: 'classroom',
          classroomIds: ['class_explorers'],
        },
        'nursery_a',
        'class_explorers',
      ),
      true,
    );
    assert.equal(
      keepParentAnnouncement(
        {
          publicationStatus: 'published',
          nurseryId: 'nursery_a',
          audience: 'classroom',
          classroomIds: ['class_other'],
        },
        'nursery_a',
        'class_explorers',
      ),
      false,
    );
  });

  it('drops unpublished and past events', () => {
    const start = Date.parse('2026-11-12T00:00:00');
    assert.equal(
      keepParentEvent(
        {
          published: false,
          nurseryId: 'nursery_a',
          audience: 'all',
          classroomIds: [],
          startsAtMs: start,
        },
        'nursery_a',
        'class_explorers',
        start,
      ),
      false,
    );
    assert.equal(
      keepParentEvent(
        {
          published: true,
          nurseryId: 'nursery_a',
          audience: 'classroom',
          classroomIds: ['class_other'],
          startsAtMs: start,
        },
        'nursery_a',
        'class_explorers',
        start,
      ),
      false,
    );
  });
});
