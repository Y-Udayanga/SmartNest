import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  keepParentCalendarAnnouncement,
  keepParentCalendarEvent,
  keepParentEventRsvp,
} from '../../src/modules/parent/parentCalendarScope.ts';

const novemberStart = Date.UTC(2026, 10, 1) - (5 * 60 + 30) * 60 * 1000;
const decemberStart = Date.UTC(2026, 11, 1) - (5 * 60 + 30) * 60 * 1000;

const parentEvent = {
  published: true,
  nurseryId: 'nursery_a',
  audience: 'parent',
  classroomIds: [] as string[],
  startsAtMillis: Date.UTC(2026, 10, 13, 4, 30),
};

describe('parent calendar scope', () => {
  it('keeps this classroom month and drops teacher or another month', () => {
    assert.equal(
      keepParentCalendarEvent(
        parentEvent,
        'nursery_a',
        'class_explorers',
        novemberStart,
        decemberStart,
      ),
      true,
    );
    assert.equal(
      keepParentCalendarEvent(
        { ...parentEvent, audience: 'teacher' },
        'nursery_a',
        'class_explorers',
        novemberStart,
        decemberStart,
      ),
      false,
    );
    assert.equal(
      keepParentCalendarEvent(
        {
          ...parentEvent,
          audience: 'classroom',
          classroomIds: ['class_sprouts'],
        },
        'nursery_a',
        'class_explorers',
        novemberStart,
        decemberStart,
      ),
      false,
    );
    assert.equal(
      keepParentCalendarEvent(
        {
          ...parentEvent,
          startsAtMillis: decemberStart,
        },
        'nursery_a',
        'class_explorers',
        novemberStart,
        decemberStart,
      ),
      false,
    );
  });

  it('denies a private announcement and keeps a parent RSVP status', () => {
    assert.equal(
      keepParentCalendarAnnouncement(
        {
          publicationStatus: 'published',
          visibility: 'private',
          nurseryId: 'nursery_a',
          audience: 'parent',
          classroomIds: [],
        },
        'nursery_a',
        'class_explorers',
      ),
      false,
    );
    assert.equal(
      keepParentCalendarAnnouncement(
        {
          publicationStatus: 'published',
          visibility: null,
          nurseryId: 'nursery_a',
          audience: 'teacher',
          classroomIds: [],
        },
        'nursery_a',
        'class_explorers',
      ),
      false,
    );
    assert.equal(
      keepParentCalendarAnnouncement(
        {
          publicationStatus: 'published',
          visibility: null,
          nurseryId: 'nursery_a',
          audience: 'parent',
          classroomIds: [],
        },
        'nursery_a',
        'class_explorers',
      ),
      true,
    );
    assert.equal(
      keepParentCalendarAnnouncement(
        {
          publicationStatus: 'published',
          visibility: null,
          nurseryId: 'nursery_a',
          audience: 'nursery',
          classroomIds: [],
        },
        'nursery_a',
        'class_explorers',
      ),
      true,
    );
    assert.equal(
      keepParentEventRsvp(
        {
          eventId: 'garden',
          uid: 'parent_a',
          studentId: 'stu_amaya',
          nurseryId: 'nursery_a',
          status: 'going',
        },
        'garden',
        'stu_amaya',
        'nursery_a',
        'parent_a',
      ),
      true,
    );
    assert.equal(
      keepParentEventRsvp(
        {
          eventId: 'garden',
          uid: 'parent_b',
          studentId: 'stu_amaya',
          nurseryId: 'nursery_a',
          status: 'going',
        },
        'garden',
        'stu_amaya',
        'nursery_a',
        'parent_a',
      ),
      false,
    );
  });
});
