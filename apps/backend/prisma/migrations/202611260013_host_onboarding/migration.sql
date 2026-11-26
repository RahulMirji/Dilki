-- Host intent never grants host privileges. Review decisions belong to the owner-only review tool.
ALTER TABLE legal_documents DROP CONSTRAINT legal_documents_type_check;
ALTER TABLE legal_documents ADD CONSTRAINT legal_documents_type_check
  CHECK (type IN ('terms','privacy','community_guidelines','host_terms'));

ALTER TABLE media_assets DROP CONSTRAINT media_assets_purpose_check;
ALTER TABLE media_assets DROP CONSTRAINT media_assets_content_type_check;
ALTER TABLE media_assets DROP CONSTRAINT media_assets_expected_bytes_check;
ALTER TABLE media_assets DROP CONSTRAINT media_assets_byte_size_check;
ALTER TABLE media_assets DROP CONSTRAINT media_assets_width_check;
ALTER TABLE media_assets DROP CONSTRAINT media_assets_height_check;
ALTER TABLE media_assets DROP CONSTRAINT media_assets_check;
ALTER TABLE media_assets ADD CONSTRAINT media_assets_purpose_policy CHECK (
  (purpose='AVATAR' AND content_type IN ('image/jpeg','image/png','image/webp')
    AND expected_bytes BETWEEN 1 AND 5000000 AND (byte_size IS NULL OR byte_size BETWEEN 1 AND 100000)
    AND (width IS NULL OR width BETWEEN 1 AND 512) AND (height IS NULL OR height BETWEEN 1 AND 512))
  OR (purpose='HOST_VERIFICATION_VIDEO' AND content_type='video/mp4'
    AND expected_bytes BETWEEN 1 AND 15000000 AND (byte_size IS NULL OR byte_size BETWEEN 1 AND 15000000)
    AND url IS NULL)
);
ALTER TABLE media_assets ADD CONSTRAINT media_assets_approved CHECK (
  status<>'APPROVED' OR (object_key IS NOT NULL AND sha256 IS NOT NULL AND byte_size IS NOT NULL
    AND (purpose<>'AVATAR' OR url IS NOT NULL))
);

CREATE TABLE host_verification_challenges (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES users(id),
  language text NOT NULL CHECK (language IN ('en','hi','kn','ta','te')),
  sentences text[] NOT NULL CHECK (cardinality(sentences)=3),
  expires_at timestamptz(3) NOT NULL,
  consumed_at timestamptz(3),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE(id,user_id)
);
CREATE INDEX host_challenges_owner ON host_verification_challenges(user_id,created_at);

CREATE TABLE host_verifications (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES users(id),
  asset_id uuid NOT NULL UNIQUE REFERENCES media_assets(id),
  challenge_id uuid NOT NULL UNIQUE,
  method text NOT NULL DEFAULT 'VIDEO' CHECK (method='VIDEO'),
  status text NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','APPROVED','REJECTED')),
  submitted_at timestamptz(3) NOT NULL DEFAULT now(),
  sla_due_at timestamptz(3) NOT NULL DEFAULT now()+interval '2 hours',
  decided_at timestamptz(3),
  reviewer_id text,
  reason_code text CHECK (reason_code IN ('POOR_LIGHTING','SCRIPT_MISMATCH','LIVENESS_FAILED',
    'FACE_NOT_VISIBLE','SUSPECTED_MINOR','DUPLICATE_ACCOUNT')),
  permanent boolean NOT NULL DEFAULT false,
  sla_warning_at timestamptz(3),
  sla_breached_at timestamptz(3),
  FOREIGN KEY(challenge_id,user_id) REFERENCES host_verification_challenges(id,user_id),
  CHECK ((status='PENDING' AND decided_at IS NULL AND reviewer_id IS NULL AND reason_code IS NULL AND NOT permanent)
    OR (status='APPROVED' AND decided_at IS NOT NULL AND reviewer_id IS NOT NULL AND length(btrim(reviewer_id)) BETWEEN 1 AND 128 AND reason_code IS NULL AND NOT permanent)
    OR (status='REJECTED' AND decided_at IS NOT NULL AND reviewer_id IS NOT NULL AND length(btrim(reviewer_id)) BETWEEN 1 AND 128 AND reason_code IS NOT NULL))
);
CREATE UNIQUE INDEX host_verifications_open ON host_verifications(user_id) WHERE status IN ('PENDING','APPROVED');
CREATE INDEX host_verifications_owner ON host_verifications(user_id,submitted_at DESC);
CREATE INDEX host_verifications_sla ON host_verifications(status,sla_due_at);

CREATE TABLE host_profiles (
  user_id uuid PRIMARY KEY REFERENCES users(id),
  languages text[] NOT NULL DEFAULT '{}',
  languages_confirmed_at timestamptz(3),
  activated_at timestamptz(3),
  voice_enabled boolean NOT NULL DEFAULT true,
  video_enabled boolean NOT NULL DEFAULT true,
  chat_enabled boolean NOT NULL DEFAULT true,
  online_until timestamptz(3),
  online_device_id uuid,
  CHECK (cardinality(languages)<=8),
  CHECK (languages_confirmed_at IS NULL OR cardinality(languages)>0)
);

CREATE TABLE host_verification_events (
  id uuid PRIMARY KEY,
  verification_id uuid NOT NULL REFERENCES host_verifications(id),
  reviewer_id text NOT NULL CHECK (length(btrim(reviewer_id)) BETWEEN 1 AND 128),
  type text NOT NULL CHECK (type IN ('VIEWED','APPROVED','REJECTED')),
  reason_code text,
  created_at timestamptz(3) NOT NULL DEFAULT now()
);
REVOKE ALL ON host_verification_challenges,host_verifications,host_profiles,host_verification_events FROM dilki_app;
GRANT SELECT,INSERT,UPDATE ON host_verification_challenges,host_profiles TO dilki_app;
GRANT SELECT,INSERT ON host_verifications TO dilki_app;
GRANT UPDATE(sla_warning_at,sla_breached_at) ON host_verifications TO dilki_app;

-- The runtime may submit applications, but cannot manufacture an approved decision on INSERT.
CREATE FUNCTION protect_host_verification_insert() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF current_user='dilki_app' AND NEW.status<>'PENDING' THEN
    RAISE EXCEPTION 'Host decisions require reviewer access';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM media_assets WHERE id=NEW.asset_id AND user_id=NEW.user_id
    AND purpose='HOST_VERIFICATION_VIDEO' AND status='APPROVED') THEN
    RAISE EXCEPTION 'Verification requires owned validated video';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER protect_host_verification_insert BEFORE INSERT ON host_verifications
  FOR EACH ROW EXECUTE FUNCTION protect_host_verification_insert();
