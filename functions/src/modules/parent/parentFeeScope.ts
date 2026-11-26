export interface ParentFeeInput {
  nurseryId: string | null;
  studentId: string | null;
  amountMinor: number | null;
  paidMinor: number | null;
  storedStatus: string | null;
}

export interface ParentFeeTransactionInput {
  amountMinor: number | null;
  status: string | null;
  studentId: string | null;
}

function whole(value: number | null): boolean {
  return value != null && Number.isInteger(value);
}

/** A paid label cannot create a payment when no minor units were recorded. */
export function parentFeeStatus(
  input: ParentFeeInput,
  studentId: string,
  nurseryId: string,
): 'pending' | 'partial' | 'paid' | null {
  if ((input.nurseryId ?? '').trim() !== nurseryId.trim()) return null;
  if ((input.studentId ?? '').trim() !== studentId.trim()) return null;
  if (!whole(input.amountMinor) || !whole(input.paidMinor)) return null;
  const amount = input.amountMinor ?? 0;
  const paid = input.paidMinor ?? 0;
  if (amount <= 0 || paid < 0) return null;
  if (paid <= 0) return 'pending';
  if (paid < amount) return 'partial';
  return 'paid';
}

/** A ledger row is historic money already recorded, not a new parent claim. */
export function keepParentFeeTransaction(
  input: ParentFeeTransactionInput,
  studentId: string,
): boolean {
  if (!whole(input.amountMinor) || (input.amountMinor ?? 0) <= 0) return false;
  const owner = (input.studentId ?? '').trim();
  if (owner && owner !== studentId.trim()) return false;
  const status = (input.status ?? '').trim();
  return status !== 'void' && status !== 'failed' && status !== 'reversed';
}
