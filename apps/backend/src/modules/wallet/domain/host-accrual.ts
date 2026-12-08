/** Carry exact paise-minute numerators across ticks and media mode changes. */
export function accrueHostPaise(
  numerator: bigint,
  previouslyPosted: bigint,
  seconds: bigint,
  paisePerMinute: bigint,
) {
  if (numerator < 0n || previouslyPosted < 0n || seconds < 0n || paisePerMinute < 0n)
    throw new RangeError("Host accrual values must be nonnegative");
  const nextNumerator = numerator + seconds * paisePerMinute;
  const totalPaise = nextNumerator / 60n;
  if (totalPaise < previouslyPosted)
    throw new RangeError("Host accrual cannot reverse a posted amount");
  return { numerator: nextNumerator, earned: totalPaise - previouslyPosted };
}
