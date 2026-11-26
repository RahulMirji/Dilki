ALTER TABLE users
  ADD COLUMN date_of_birth date,
  ADD COLUMN state text,
  ADD COLUMN languages text[] NOT NULL DEFAULT '{}',
  ADD COLUMN intended_role text CHECK (intended_role IN ('USER','HOST')),
  ADD COLUMN avatar_asset_id uuid,
  ADD COLUMN avatar_preset_id text,
  ADD COLUMN profile_completed_at timestamptz(3),
  ADD CONSTRAINT users_avatar_choice CHECK (avatar_asset_id IS NULL OR avatar_preset_id IS NULL);

CREATE TABLE media_assets (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES users(id),
  purpose text NOT NULL CHECK (purpose='AVATAR'),
  status text NOT NULL DEFAULT 'PENDING_UPLOAD' CHECK (status IN
    ('PENDING_UPLOAD','UPLOADED','SCANNING','APPROVED','REJECTED','NEEDS_REVIEW','DELETED')),
  content_type text NOT NULL CHECK (content_type IN ('image/jpeg','image/png','image/webp')),
  expected_bytes integer NOT NULL CHECK (expected_bytes BETWEEN 1 AND 5000000),
  source_sha256 char(64) NOT NULL,
  quarantine_key text NOT NULL UNIQUE,
  object_key text UNIQUE,
  url text,
  byte_size integer CHECK (byte_size BETWEEN 1 AND 100000),
  width integer CHECK (width BETWEEN 1 AND 512),
  height integer CHECK (height BETWEEN 1 AND 512),
  sha256 char(64),
  reason_code text,
  attempts integer NOT NULL DEFAULT 0,
  available_at timestamptz(3) NOT NULL DEFAULT now(),
  lease_until timestamptz(3),
  lease_id uuid,
  upload_expires_at timestamptz(3) NOT NULL DEFAULT now()+interval '5 minutes',
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  updated_at timestamptz(3) NOT NULL DEFAULT now(),
  CHECK (status<>'APPROVED' OR (object_key IS NOT NULL AND url IS NOT NULL AND sha256 IS NOT NULL AND byte_size IS NOT NULL))
);
CREATE INDEX media_assets_pending ON media_assets(status,available_at,lease_until);
CREATE INDEX media_assets_owner ON media_assets(user_id,created_at);
ALTER TABLE users ADD CONSTRAINT users_avatar_asset_fk FOREIGN KEY (avatar_asset_id) REFERENCES media_assets(id);

CREATE TABLE underage_blocks (
  block_hash char(64) PRIMARY KEY,
  expires_at timestamptz(3) NOT NULL DEFAULT now()+interval '12 months'
);
GRANT SELECT,INSERT,UPDATE,DELETE ON media_assets,underage_blocks TO dilki_app;
