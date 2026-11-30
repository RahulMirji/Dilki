-- Expand only: new tables, no change to existing rows.

-- One row per blocker/target pair. A block hides the pair from each other in both directions.
CREATE TABLE user_blocks (
  blocker_id uuid NOT NULL REFERENCES users(id),
  blocked_id uuid NOT NULL REFERENCES users(id),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_id, blocked_id),
  CHECK (blocker_id <> blocked_id)
);
-- The Blocked Users list: newest first, stable cursor.
CREATE INDEX user_blocks_owner_recent ON user_blocks(blocker_id, created_at DESC, blocked_id DESC);

-- Text reports. A report is evidence for moderators: the runtime role may add rows, never edit or remove them.
CREATE TABLE user_reports (
  id uuid PRIMARY KEY,
  case_ref varchar(16) NOT NULL UNIQUE CHECK (case_ref ~ '^R-[0-9A-HJKMNP-TV-Z]{10}$'),
  reporter_id uuid NOT NULL REFERENCES users(id),
  target_id uuid NOT NULL REFERENCES users(id),
  reason text NOT NULL CHECK (reason IN ('NUDITY','HARASSMENT','UNDERAGE','FRAUD','IMPERSONATION')),
  comment text CHECK (comment IS NULL OR (length(btrim(comment)) > 0 AND char_length(comment) <= 4000)),
  context_kind text NOT NULL CHECK (context_kind IN ('PROFILE')),
  context_id uuid NOT NULL,
  idempotency_key uuid NOT NULL,
  request_hash char(64) NOT NULL,
  status text NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN')),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE (reporter_id, idempotency_key),
  CHECK (reporter_id <> target_id)
);
CREATE INDEX user_reports_target ON user_reports(target_id, created_at DESC);
CREATE INDEX user_reports_reporter ON user_reports(reporter_id, created_at DESC);
REVOKE UPDATE, DELETE, TRUNCATE ON user_reports FROM dilki_app;
