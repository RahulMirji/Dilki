-- Remove the 06A LIVE_PHOTO onboarding step, add users.public_id for shell/settings,
-- and record per-device permission flags for step 12 (Permissions Primer).
UPDATE users SET onboarding_step = 'PERMISSIONS' WHERE onboarding_step = 'LIVE_PHOTO';
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_onboarding_step_check;
ALTER TABLE users ADD CONSTRAINT users_onboarding_step_check
  CHECK (onboarding_step IN ('GENDER','ROLE','PROFILE','PERMISSIONS','HOST_VERIFICATION','DONE'));

CREATE SEQUENCE users_public_id_seq START WITH 1000001 INCREMENT BY 1;
GRANT USAGE, SELECT ON SEQUENCE users_public_id_seq TO dilki_app;

ALTER TABLE users ADD COLUMN public_id text;
UPDATE users SET public_id = nextval('users_public_id_seq')::text WHERE public_id IS NULL;
ALTER TABLE users ALTER COLUMN public_id SET DEFAULT nextval('users_public_id_seq')::text;
ALTER TABLE users ALTER COLUMN public_id SET NOT NULL;
ALTER TABLE users ADD CONSTRAINT users_public_id_key UNIQUE (public_id);

ALTER TABLE devices
  ADD COLUMN camera_granted boolean NOT NULL DEFAULT false,
  ADD COLUMN microphone_granted boolean NOT NULL DEFAULT false,
  ADD COLUMN notifications_granted boolean NOT NULL DEFAULT false,
  ADD COLUMN permissions_updated_at timestamptz(3);
