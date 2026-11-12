import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  keepParentHistoryActivity,
  keepParentHistoryAttendance,
  parentHistoryStatus,
} from '../../src/modules/parent/parentHistoryScope.ts';

describe('parent history scope', () => {
  it('keeps published activities and parent-visible notes, not private drafts', () => {
    const base = {
      publicationStatus: 'draft',
      visibility: 'teacher',
      nurseryId: 'nursery_a',
      studentIds: ['stu_amaya'],
      date: '2026-11-12',
    };
    assert.equal(
      keepParentHistoryActivity(base, 'stu_amaya', 'nursery_a', '2026-11-01', '2026-11-30'),
      false,
    );
    assert.equal(
      keepParentHistoryActivity(
        { ...base, visibility: 'parent' },
        'stu_amaya',
        'nursery_a',
        '2026-11-01',
        '2026-11-30',
      ),
      true,
    );
    assert.equal(
      keepParentHistoryActivity(
        { ...base, publicationStatus: 'published', studentIds: ['stu_noah'] },
        'stu_amaya',
        'nursery_a',
        '2026-11-01',
        '2026-11-30',
      ),
      false,
    );
  });

  it('does not treat unmarked as absent', () => {
    assert.equal(parentHistoryStatus('unmarked'), 'unmarked');
    assert.equal(parentHistoryStatus('absent'), 'absent');
    assert.equal(parentHistoryStatus('mystery'), null);
    assert.equal(
      keepParentHistoryAttendance(
        {
          studentId: 'stu_noah',
          nurseryId: 'nursery_a',
          status: 'absent',
          date: '2026-11-12',
        },
        'stu_amaya',
        'nursery_a',
        '2026-11-01',
        '2026-11-30',
      ),
      false,
    );
  });
});
