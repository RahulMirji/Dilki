import { test } from "node:test";
import assert from "node:assert/strict";
import { MVP_PRICING, hasValidPackageValue } from "../src/modules/wallet/domain/mvp-pricing.js";
import { accrueHostPaise } from "../src/modules/wallet/domain/host-accrual.js";
import { roundedCallCharge, fundedSeconds } from "../src/modules/wallet/domain/call-funding.js";

const packages = MVP_PRICING.packages.map((p) => ({
  code: p.code,
  amount_paise: p.amount_paise,
  credited_subunits: p.diamonds * MVP_PRICING.subunits_per_diamond,
}));

test("MVP catalog preserves the owner-selected amounts and exact Ultimate correction", () => {
  assert.deepEqual(MVP_PRICING.packages.map((p) => [p.name, p.diamonds, p.amount_paise]), [
    ["Basic", 200, 4900], ["Starter", 500, 11900], ["Mini", 800, 18300],
    ["Bronze", 1200, 26300], ["Silver", 1500, 31500], ["Gold", 2000, 39900],
    ["Platinum", 2500, 47500], ["Diamond", 5000, 89900], ["Pro", 6500, 113700],
    ["Premium", 9000, 153900], ["Ultimate", 25000, 427500], ["Mega", 35000, 594900],
  ]);
  assert.equal(hasValidPackageValue(packages, 300), true);
  assert.equal(427500n * 9000n, 153900n * 25000n);
  assert.equal(packages.at(-1)!.credited_subunits, 10_500_000);
});

test("catalog rejects worsening value, fractional diamonds and unapproved plateaus", () => {
  assert.equal(hasValidPackageValue(packages.map((p) => p.code === "ultimate"
    ? { ...p, amount_paise: 429900 } : p), 300), false);
  assert.equal(hasValidPackageValue([{code: "basic", amount_paise: 4900, credited_subunits: 60100}], 300), false);
  assert.equal(hasValidPackageValue([
    { code: "basic", amount_paise: 100, credited_subunits: 300 },
    { code: "starter", amount_paise: 200, credited_subunits: 600 },
  ], 300), false);
  assert.equal(hasValidPackageValue([packages[0]!, packages[0]!], 300), false);
});

test("148/700 paise minute earnings remain exact across one-second ticks", () => {
  for (const [rate, minutes, expected] of [
    [148n, 10n, 1480n], [148n, 30n, 4440n], [148n, 60n, 8880n],
    [700n, 10n, 7000n], [700n, 30n, 21000n], [700n, 60n, 42000n],
  ]) {
    let numerator = 0n, posted = 0n;
    for (let second = 0n; second < minutes! * 60n; second++) {
      const next = accrueHostPaise(numerator, posted, 1n, rate!);
      numerator = next.numerator;
      posted += next.earned;
    }
    assert.equal(posted, expected);
    assert.equal(accrueHostPaise(0n, 0n, minutes! * 60n, rate!).earned, expected);
  }
  const voice = accrueHostPaise(0n, 0n, 1n, 148n);
  assert.equal(voice.earned, 2n);
  assert.equal(accrueHostPaise(voice.numerator, voice.earned, 1n, 700n).earned, 12n);
});

test("whole-diamond voice rounding is cumulative and retains prepaid seconds", () => {
  assert.equal(roundedCallCharge(0n, 300n), 0n);
  for (let seconds = 1n; seconds <= 6n; seconds++) {
    assert.equal(roundedCallCharge(seconds * 3000n, 300n), 300n);
  }
  assert.equal(roundedCallCharge(7n * 3000n, 300n), 600n);
  assert.equal(fundedSeconds(0n, 0n, 300n, 3000n), 6n);
  assert.equal(fundedSeconds(3000n, 300n, 0n, 3000n), 5n);
  assert.equal(fundedSeconds(6n * 3000n, 300n, 0n, 3000n), 0n);
  assert.equal(fundedSeconds(3000n, 300n, 300n, 3000n), 11n);
});

test("voice-to-video rounding carries the exact accumulated customer value", () => {
  const afterVoice = 3000n;
  assert.equal(roundedCallCharge(afterVoice, 300n), 300n);
  assert.equal(fundedSeconds(afterVoice, 300n, 0n, 18000n), 0n);
  const afterVideo = afterVoice + 18000n;
  assert.equal(roundedCallCharge(afterVideo, 300n), 600n);
  assert.equal(roundedCallCharge(18000n, 300n), 300n);
  assert.equal(fundedSeconds(0n, 0n, 300n, 18000n), 1n);
});
