-- Admin credentials and sessions are isolated from the mobile runtime role.
CREATE TABLE admins (
  id uuid PRIMARY KEY,
  email text NOT NULL UNIQUE CHECK (email=lower(email) AND length(email)<=254),
  name text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 80),
  password_hash text NOT NULL,
  avatar_url text CHECK (avatar_url IS NULL OR avatar_url LIKE 'https://%'),
  active boolean NOT NULL DEFAULT true,
  auth_version integer NOT NULL DEFAULT 1,
  created_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE TABLE admin_sessions (
  id uuid PRIMARY KEY,
  admin_id uuid NOT NULL REFERENCES admins(id),
  auth_version integer NOT NULL,
  token_hash char(64) NOT NULL UNIQUE,
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  expires_at timestamptz(3) NOT NULL,
  revoked_at timestamptz(3)
);
CREATE INDEX admin_sessions_owner ON admin_sessions(admin_id);
CREATE INDEX admin_sessions_expiry ON admin_sessions(expires_at);
CREATE TABLE admin_auth_events (
  id uuid PRIMARY KEY,
  admin_id uuid REFERENCES admins(id),
  email_hash char(64),
  ip_hash char(64) NOT NULL,
  type text NOT NULL,
  created_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE INDEX admin_auth_events_created ON admin_auth_events(created_at);
REVOKE ALL ON admins,admin_sessions,admin_auth_events FROM PUBLIC,dilki_app;

-- Review must lock the account without granting the reviewer permission to edit users.
CREATE FUNCTION lock_host_for_review(account_id uuid) RETURNS TABLE(status text)
LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path=pg_catalog,public AS $$
  SELECT u.status FROM public.users u WHERE u.id=account_id FOR UPDATE;
$$;
REVOKE ALL ON FUNCTION lock_host_for_review(uuid) FROM PUBLIC,dilki_app;

-- A runtime reviewer gets SELECT/column grants and a video-only RLS policy through
-- the admin:grant CLI after an operator has created its separate PostgreSQL login.
