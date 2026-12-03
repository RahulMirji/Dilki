-- Expand-only. Existing call records, reservations and old clients remain unchanged.
-- Rolling back the application may retain this table; no destructive rollback is required.
BEGIN;
CREATE TABLE quick_match_attempts (
  caller_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  caller_device_id uuid NOT NULL,
  attempt_id uuid NOT NULL,
  caller_session_id uuid NOT NULL,
  request_hash text,
  status text NOT NULL CHECK (status IN ('SEARCHING','MATCHED','NO_HOSTS','CANCELLED')),
  call_id uuid,
  match_result text CHECK (match_result IN ('PREFERRED','FALLBACK','ANY')),
  created_at timestamptz(3) NOT NULL DEFAULT clock_timestamp(),
  expires_at timestamptz(3) NOT NULL DEFAULT clock_timestamp()+interval '30 seconds',
  PRIMARY KEY (caller_id,caller_device_id,attempt_id),
  CHECK (status<>'MATCHED' OR (call_id IS NOT NULL AND match_result IS NOT NULL))
);
CREATE INDEX quick_match_attempts_retention ON quick_match_attempts(created_at);
GRANT SELECT,INSERT,UPDATE ON quick_match_attempts TO dilki_app;
COMMIT;
