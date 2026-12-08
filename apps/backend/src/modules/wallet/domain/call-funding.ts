/** Whole-diamond cumulative rounding; unused prepaid time stays funded. */
export function roundedCallCharge(numerator: bigint, denomination: bigint) {
  if(numerator===0n)return 0n;
  const divisor=60n*denomination;
  return ((numerator+divisor-1n)/divisor)*denomination;
}
export function fundedSeconds(numerator: bigint, charged: bigint, available: bigint, minuteRate: bigint) {
  const remainder=(charged+available)*60n-numerator;
  return remainder>0n?remainder/minuteRate:0n;
}
