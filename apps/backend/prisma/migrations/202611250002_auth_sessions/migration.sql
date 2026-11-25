CREATE TABLE sessions (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES users(id),
  device_id uuid NOT NULL,
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  last_used_at timestamptz(3) NOT NULL DEFAULT now(),
  expires_at timestamptz(3) NOT NULL,
  revoked_at timestamptz(3),
  revoked_reason text,
  FOREIGN KEY (user_id, device_id) REFERENCES devices(user_id, device_id),
  CHECK (expires_at > created_at)
);
CREATE UNIQUE INDEX sessions_one_active_device ON sessions(user_id, device_id) WHERE revoked_at IS NULL;

CREATE TABLE refresh_tokens (
  id uuid PRIMARY KEY,
  session_id uuid NOT NULL REFERENCES sessions(id),
  parent_id uuid,
  token_hash char(64) NOT NULL UNIQUE,
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  expires_at timestamptz(3) NOT NULL,
  rotated_at timestamptz(3),
  grace_used_at timestamptz(3),
  revoked_at timestamptz(3),
  UNIQUE (id, session_id),
  FOREIGN KEY (parent_id, session_id) REFERENCES refresh_tokens(id, session_id),
  CHECK (expires_at > created_at),
  CHECK (parent_id IS NULL OR parent_id <> id),
  CHECK (grace_used_at IS NULL OR rotated_at IS NOT NULL)
);
CREATE INDEX refresh_tokens_session_id_idx ON refresh_tokens(session_id);
CREATE UNIQUE INDEX refresh_tokens_one_current ON refresh_tokens(session_id)
  WHERE rotated_at IS NULL AND revoked_at IS NULL;
