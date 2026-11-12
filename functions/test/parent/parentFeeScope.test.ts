import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  keepParentFeeTransaction,
  parentFeeStatus,
} from '../../src/modules/parent/parentFeeScope.ts';
import {
  keepParentDevelopmentReport,
  keepParentObservation,
} from '../../src/modules/parent/parentSummaryScope.ts';

const invoice = {
  nurseryId: 'nursery_a',
  studentId: 'stu_amaya',
  amountMinor: 2800000,
  paidMinor: 0,
  storedStatus: 'paid',
};

describe('parent fee and summary scope', () => {
  it('does not treat a paid label with no recorded amount as paid', () => {
    assert.equal(parentFeeStatus(invoice, 'stu_amaya', 'nursery_a'), 'pending');
    assert.equal(
      parentFeeStatus({ ...invoice, paidMinor: 1000000 }, 'stu_amaya', 'nursery_a'),
      'partial',
    );
    assert.equal(
      parentFeeStatus(
        { ...invoice, paidMinor: 2800000, storedStatus: 'pending' },
        'stu_amaya',
        'nursery_a',
      ),
      'paid',
    );
    assert.equal(
      keepParentFeeTransaction(
        { amountMinor: 1000000, status: null, studentId: 'stu_amaya' },
        'stu_amaya',
      ),
      true,
    );
    assert.equal(
      keepParentFeeTransaction(
        { amountMinor: 0, status: 'paid', studentId: 'stu_amaya' },
        'stu_amaya',
      ),
      false,
    );
  });

  it('drops unpublished observations and private reports', () => {
    const note = {
      nurseryId: 'nursery_a',
      studentId: 'stu_amaya',
      reviewStatus: 'published',
      isDraft: false,
      visibility: null,
      isParentVisible: true,
      classId: 'class_explorers',
    };
    assert.equal(
      keepParentObservation(note, 'stu_amaya', 'nursery_a', 'class_explorers'),
      true,
    );
    assert.equal(
      keepParentObservation(
        { ...note, reviewStatus: 'draft' },
        'stu_amaya',
        'nursery_a',
        'class_explorers',
      ),
      false,
    );
    assert.equal(
      keepParentDevelopmentReport(
        {
          nurseryId: 'nursery_a',
          studentId: 'stu_amaya',
          publicationStatus: 'draft',
          visibility: null,
        },
        'stu_amaya',
        'nursery_a',
      ),
      false,
    );
  });
});
