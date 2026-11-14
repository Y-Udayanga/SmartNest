import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  keepParentMeal,
  parentDietLabels,
  parentMealConsumption,
} from '../../src/modules/parent/parentMealScope.ts';

const published = {
  publicationStatus: 'published',
  studentId: 'stu_amaya',
  nurseryId: 'nursery_a',
  date: '2026-11-12',
  mealType: 'lunch',
  consumptionStatus: 'most',
};

describe('parent meal scope', () => {
  it('keeps a published meal for the selected child and day', () => {
    assert.equal(
      keepParentMeal(published, 'stu_amaya', 'nursery_a', '2026-11-12', null),
      true,
    );
    assert.equal(
      keepParentMeal(published, 'stu_amaya', 'nursery_a', '2026-11-12', 'lunch'),
      true,
    );
    assert.equal(
      keepParentMeal(
        published,
        'stu_amaya',
        'nursery_a',
        '2026-11-12',
        'breakfast',
      ),
      false,
    );
    assert.equal(
      keepParentMeal(
        { ...published, publicationStatus: 'draft' },
        'stu_amaya',
        'nursery_a',
        '2026-11-12',
        null,
      ),
      false,
    );
    assert.equal(
      keepParentMeal(
        { ...published, studentId: 'stu_noah' },
        'stu_amaya',
        'nursery_a',
        '2026-11-12',
        null,
      ),
      false,
    );
    assert.equal(
      keepParentMeal(published, 'stu_amaya', 'nursery_a', '2026-11-11', null),
      false,
    );
  });

  it('does not infer intake from a teacher sentence', () => {
    assert.equal(parentMealConsumption('most'), 'most');
    assert.equal(parentMealConsumption('finished everything'), 'notRecorded');
    assert.equal(parentMealConsumption(null), 'notRecorded');
    assert.deepEqual(
      parentDietLabels(
        { allergies: ['Peanut sensitivity (mild)'], dietaryRestrictions: [] },
        'dietaryRestrictions',
      ),
      ['Not recorded'],
    );
    assert.deepEqual(
      parentDietLabels({ allergies: ['Peanut sensitivity (mild)'] }, 'allergies'),
      ['Peanut sensitivity (mild)'],
    );
  });
});
