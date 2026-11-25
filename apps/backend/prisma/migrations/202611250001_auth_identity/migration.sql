CREATE TABLE users (
  id uuid PRIMARY KEY,
  phone_e164 varchar(13) NOT NULL UNIQUE CHECK (phone_e164 ~ '^\+91[6-9][0-9]{9}$'),
  phone_hash char(64) NOT NULL UNIQUE,
  status text NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','BANNED','SUSPENDED','DELETING','UNDERAGE_BLOCKED')),
  role text NOT NULL DEFAULT 'USER' CHECK (role IN ('USER','HOST')),
  onboarding_step text NOT NULL DEFAULT 'GENDER' CHECK (onboarding_step IN ('GENDER','ROLE','PROFILE','LIVE_PHOTO','PERMISSIONS','HOST_VERIFICATION','DONE')),
  nickname text,
  avatar_url text,
  legal_acceptance_required boolean NOT NULL DEFAULT true,
  strike_pending boolean NOT NULL DEFAULT false,
  restriction jsonb,
  deletion jsonb,
  created_at timestamptz(3) NOT NULL DEFAULT now()
);

CREATE TABLE devices (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES users(id),
  device_id uuid NOT NULL,
  platform text NOT NULL CHECK (platform IN ('ANDROID','IOS')),
  model text,
  os_version text,
  app_version text NOT NULL,
  push_token text,
  voip_token text,
  locale text NOT NULL DEFAULT 'en',
  last_seen_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE (user_id, device_id)
);
