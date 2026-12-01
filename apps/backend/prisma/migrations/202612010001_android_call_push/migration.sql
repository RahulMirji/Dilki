-- Additive transactional delivery intents; no tokens or RTC credentials are copied here.
-- Rollback: disable CALL_PUSH_ENABLED before rolling back application code. Retain the table.
BEGIN;
CREATE TABLE call_push_deliveries (
  id uuid PRIMARY KEY,
  call_id uuid NOT NULL REFERENCES call_sessions(id),
  event text NOT NULL CHECK (event IN ('incoming','cancel')),
  expires_at timestamptz(3) NOT NULL,
  next_attempt_at timestamptz(3) NOT NULL DEFAULT now(),
  attempts integer NOT NULL DEFAULT 0,
  lease_id uuid,
  lease_until timestamptz(3),
  completed_at timestamptz(3),
  result text,
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE(call_id,event)
);
CREATE INDEX call_push_due ON call_push_deliveries(next_attempt_at) WHERE completed_at IS NULL;
CREATE INDEX call_push_retention ON call_push_deliveries(completed_at) WHERE completed_at IS NOT NULL;
GRANT SELECT,INSERT,UPDATE,DELETE ON call_push_deliveries TO dilki_app;
COMMIT;
