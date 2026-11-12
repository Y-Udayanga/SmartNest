import assert from 'node:assert/strict';
import { test } from 'node:test';
import { lessonTimesOverlap } from '../../src/modules/teacher/lesson_plan_service.mjs';

test('lesson ranges overlap only when they share scheduled time', () => {
  assert.equal(lessonTimesOverlap(10, 20, 20, 30), false);
  assert.equal(lessonTimesOverlap(10, 20, 0, 10), false);
  assert.equal(lessonTimesOverlap(10, 20, 11, 12), true);
  assert.equal(lessonTimesOverlap(10, 20, 5, 11), true);
  assert.equal(lessonTimesOverlap(10, 20, 10, 20), true);
});
