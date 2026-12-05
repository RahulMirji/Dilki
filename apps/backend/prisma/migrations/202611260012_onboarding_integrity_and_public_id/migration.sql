-- Return incomplete PERMISSIONS accounts (for example, legacy LIVE_PHOTO accounts without a saved
-- profile/DOB) to PROFILE, and replace the sequential 1000001+ public_id default with a
-- full-period affine permutation of users_public_id_seq over 8-digit IDs (gcd(37192483, 90000000) = 1).
UPDATE users
SET onboarding_step = 'PROFILE'
WHERE onboarding_step = 'PERMISSIONS' AND profile_completed_at IS NULL;

ALTER TABLE users
  ALTER COLUMN public_id
  SET DEFAULT (10000000 + ((nextval('users_public_id_seq'::regclass) * 37192483 + 48219307) % 90000000))::text;

UPDATE users
SET public_id = (10000000 + ((nextval('users_public_id_seq'::regclass) * 37192483 + 48219307) % 90000000))::text
WHERE public_id ~ '^1000[0-9]{3}$';
