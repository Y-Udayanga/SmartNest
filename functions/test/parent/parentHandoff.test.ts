import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { keepParentCalendarEvent } from '../../src/modules/parent/parentCalendarScope.ts';
import { keepParentActivity } from '../../src/modules/parent/parentDashboardScope.ts';
import { parentFeeStatus } from '../../src/modules/parent/parentFeeScope.ts';
import { parentCanReadStudent } from '../../src/modules/parent/parentHandoff.ts';
import { keepParentHistoryAttendance } from '../../src/modules/parent/parentHistoryScope.ts';
import { keepParentHomeSuggestion } from '../../src/modules/parent/parentHomeActivityScope.ts';
import { keepParentMeal } from '../../src/modules/parent/parentMealScope.ts';
import { keepParentObservation } from '../../src/modules/parent/parentSummaryScope.ts';

const linked = {
  uid: 'parent_linked',
  nurseryId: 'nursery_a',
  linkedStudentIds: ['stu_amaya'],
};

const unrelated = {
  uid: 'parent_unrelated',
  nurseryId: 'nursery_a',
  linkedStudentIds: ['stu_other'],
};

describe('parent handoff accounts', () => {
  it('allows the linked parent and denies the unrelated parent', () => {
    assert.equal(
      parentCanReadStudent(linked, 'stu_amaya', ['parent_linked'], 'nursery_a'),
      true,
    );
    assert.equal(
      parentCanReadStudent(
        unrelated,
        'stu_amaya',
        ['parent_linked'],
        'nursery_a',
      ),
      false,
    );
  });

  it('drops another child from every parent flow', () => {
    const activity = {
      publicationStatus: 'published',
      nurseryId: 'nursery_a',
      classId: 'class_explorers',
      studentIds: ['stu_amaya'],
      date: '2026-11-13',
    };
    assert.equal(
      keepParentActivity(
        activity,
        'stu_other',
        'nursery_a',
        'class_explorers',
        '2026-11-13',
      ),
      false,
    );
    assert.equal(
      keepParentHistoryAttendance(
        {
          studentId: 'stu_amaya',
          nurseryId: 'nursery_a',
          status: 'present',
          date: '2026-11-13',
        },
        'stu_other',
        'nursery_a',
        '2026-11-01',
        '2026-11-30',
      ),
      false,
    );
    assert.equal(
      keepParentMeal(
        {
          publicationStatus: 'published',
          studentId: 'stu_amaya',
          nurseryId: 'nursery_a',
          date: '2026-11-13',
          mealType: 'lunch',
          consumptionStatus: 'all',
        },
        'stu_other',
        'nursery_a',
        '2026-11-13',
        null,
      ),
      false,
    );
    assert.equal(
      keepParentHomeSuggestion(
        {
          publicationStatus: 'published',
          nurseryId: 'nursery_a',
          source: 'staff',
          reviewStatus: null,
          studentIds: ['stu_amaya'],
          targetChildId: null,
        },
        'stu_other',
        'nursery_a',
      ),
      false,
    );
    assert.equal(
      keepParentCalendarEvent(
        {
          published: true,
          nurseryId: 'nursery_b',
          audience: 'parent',
          classroomIds: [],
          startsAtMillis: Date.parse('2026-11-13T04:30:00Z'),
        },
        'nursery_a',
        'class_explorers',
        Date.parse('2026-11-01T00:00:00Z'),
        Date.parse('2026-12-01T00:00:00Z'),
      ),
      false,
    );
    assert.equal(
      parentFeeStatus(
        {
          nurseryId: 'nursery_a',
          studentId: 'stu_amaya',
          amountMinor: 100000,
          paidMinor: 0,
          storedStatus: 'paid',
        },
        'stu_other',
        'nursery_a',
      ),
      null,
    );
    assert.equal(
      keepParentObservation(
        {
          nurseryId: 'nursery_a',
          studentId: 'stu_amaya',
          reviewStatus: 'published',
          isDraft: false,
          visibility: null,
          isParentVisible: true,
          classId: 'class_explorers',
        },
        'stu_other',
        'nursery_a',
        'class_explorers',
      ),
      false,
    );
  });
});
