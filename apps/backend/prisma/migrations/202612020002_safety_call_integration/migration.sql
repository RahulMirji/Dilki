-- Expand only. Preserve a block decision after unblock and after lost process-local delivery.
CREATE TABLE interaction_pair_versions (
  low_user_id uuid NOT NULL REFERENCES users(id),
  high_user_id uuid NOT NULL REFERENCES users(id),
  version uuid NOT NULL DEFAULT gen_random_uuid(),
  PRIMARY KEY (low_user_id, high_user_id),
  CHECK (low_user_id < high_user_id)
);
INSERT INTO interaction_pair_versions(low_user_id, high_user_id)
  SELECT DISTINCT LEAST(blocker_id,blocked_id),GREATEST(blocker_id,blocked_id) FROM user_blocks;
REVOKE DELETE, TRUNCATE ON interaction_pair_versions FROM dilki_app;

ALTER TABLE call_sessions ADD COLUMN interaction_version uuid;
ALTER TABLE user_reports DROP CONSTRAINT user_reports_context_kind_check;
ALTER TABLE user_reports ADD CONSTRAINT user_reports_context_kind_check
  CHECK (context_kind IN ('PROFILE','CALL'));
