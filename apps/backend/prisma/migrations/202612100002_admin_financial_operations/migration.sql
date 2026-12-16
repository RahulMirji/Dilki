-- Additive admin-only financial operations. Existing TEST balances and policy are unchanged.
ALTER TABLE payout_audit_events
 ADD COLUMN kyc_revision integer CHECK(kyc_revision IS NULL OR kyc_revision>0),
 ADD COLUMN method_version integer CHECK(method_version IS NULL OR method_version>0),
 ADD COLUMN public_reason_code text;

CREATE TABLE payout_reconcile_operations (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 withdrawal_id uuid NOT NULL REFERENCES host_withdrawals(id),
 actor_id uuid NOT NULL, session_id uuid NOT NULL, auth_version integer NOT NULL,
 request_key uuid NOT NULL, request_hash char(64) NOT NULL,
 reason text NOT NULL CHECK(length(reason) BETWEEN 1 AND 350),
 state text NOT NULL DEFAULT 'QUEUED' CHECK(state IN('QUEUED','RUNNING','SUCCEEDED','CANCELLED','FAILED')),
 outcome text CHECK(outcome IN('RECONCILED','NO_CHANGE','BLOCKED','REVIEW_REQUIRED','READ_FAILED','BUSY','AUTHORIZATION_REVOKED','EXPIRED')),
 attempts integer NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 4),
 lease_id uuid, lease_until timestamptz,
 accepted_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 updated_at timestamptz NOT NULL DEFAULT clock_timestamp(), completed_at timestamptz,
 next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 deadline_at timestamptz NOT NULL DEFAULT(clock_timestamp()+interval '5 minutes'),
 UNIQUE(actor_id,request_key)
);
-- Actor/session IDs intentionally have no cascading FK: expired sessions must not erase receipts or evidence.
CREATE UNIQUE INDEX payout_reconcile_one_active ON payout_reconcile_operations(withdrawal_id) WHERE state IN('QUEUED','RUNNING');
CREATE INDEX payout_reconcile_due ON payout_reconcile_operations(next_attempt_at,id) WHERE state IN('QUEUED','RUNNING');
CREATE INDEX payout_financial_kyc_queue ON host_financial_kyc(status,submitted_at,account_id);
CREATE INDEX payout_audit_account_page ON payout_audit_events(account_id,created_at DESC,id DESC);
GRANT SELECT,UPDATE ON payout_reconcile_operations TO dilki_app;
REVOKE INSERT,DELETE,TRUNCATE ON payout_reconcile_operations FROM dilki_app;
DO $$ DECLARE r record; BEGIN
 FOR r IN SELECT rolname FROM pg_roles WHERE rolname ~ '^dilki_admin(_[a-z0-9_]+)?$' LOOP
  EXECUTE format('GRANT SELECT,INSERT,UPDATE ON payout_reconcile_operations TO %I',r.rolname);
 END LOOP;
END $$;
