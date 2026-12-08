BEGIN;
-- Preserve posted earnings while introducing exact cumulative host arithmetic.
ALTER TABLE call_billing_states ADD COLUMN host_accrual_numerator bigint NOT NULL DEFAULT 0
 CHECK(host_accrual_numerator>=0);
UPDATE call_billing_states SET host_accrual_numerator=host_earned_paise*60;
COMMIT;
