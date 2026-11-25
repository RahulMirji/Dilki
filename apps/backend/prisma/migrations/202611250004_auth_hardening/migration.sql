-- Add indexes without dropping session or refresh history.
CREATE INDEX sessions_expires_at_idx ON sessions(expires_at);
CREATE INDEX refresh_tokens_expires_at_idx ON refresh_tokens(expires_at);
CREATE INDEX refresh_tokens_parent_id_session_id_idx ON refresh_tokens(parent_id,session_id);

-- Remove ambiguous legacy delivery destinations before enforcing single ownership.
UPDATE devices SET push_token=NULL WHERE push_token IN (
  SELECT push_token FROM devices WHERE push_token IS NOT NULL GROUP BY push_token HAVING count(*)>1
);
UPDATE devices SET voip_token=NULL WHERE voip_token IN (
  SELECT voip_token FROM devices WHERE voip_token IS NOT NULL GROUP BY voip_token HAVING count(*)>1
);
CREATE UNIQUE INDEX devices_push_token_unique ON devices(push_token) WHERE push_token IS NOT NULL;
CREATE UNIQUE INDEX devices_voip_token_unique ON devices(voip_token) WHERE voip_token IS NOT NULL;

-- The runtime role cannot mutate history. Retention runs through the owner-only maintenance command.
REVOKE UPDATE,DELETE,TRUNCATE ON auth_events FROM dilki_app;
