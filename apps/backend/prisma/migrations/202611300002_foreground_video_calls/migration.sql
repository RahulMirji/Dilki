-- Additive local/test video support. Existing calls remain voice; retain history on rollback.
BEGIN;
ALTER TABLE call_sessions
  ADD COLUMN mode text NOT NULL DEFAULT 'voice' CHECK (mode IN ('voice','video')),
  ADD COLUMN initial_mode text NOT NULL DEFAULT 'voice' CHECK (initial_mode IN ('voice','video')),
  ADD COLUMN video_grants_ready boolean NOT NULL DEFAULT false;
CREATE TABLE call_video_requests (
  id uuid PRIMARY KEY,
  call_id uuid NOT NULL REFERENCES call_sessions(id),
  request_key uuid NOT NULL,
  status text NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','ACCEPTED','DECLINED','TIMEOUT','CANCELLED')),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  expires_at timestamptz(3) NOT NULL,
  resolved_at timestamptz(3),
  UNIQUE(call_id,request_key),
  CHECK ((status='PENDING')=(resolved_at IS NULL))
);
CREATE UNIQUE INDEX call_video_one_pending ON call_video_requests(call_id) WHERE status='PENDING';
CREATE INDEX call_video_history ON call_video_requests(call_id,created_at DESC);
GRANT SELECT,INSERT,UPDATE,DELETE ON call_video_requests TO dilki_app;
COMMIT;
