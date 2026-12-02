-- Additive rollout: old clients retain their foreground lease. No account/session data changes.
BEGIN;
ALTER TABLE host_profiles ADD COLUMN background_until timestamptz(3),
  ADD COLUMN availability_session_id uuid;
ALTER TABLE call_sessions ADD COLUMN host_availability_version uuid;
-- One expiry predicate is shared by discovery, call admission and host operations.
-- Token/provider acceptance is only a best-effort route, never proof of device delivery.
CREATE FUNCTION host_availability_until(p host_profiles) RETURNS timestamptz
LANGUAGE sql VOLATILE SECURITY INVOKER AS $$
  SELECT CASE WHEN p.availability_session_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM sessions s WHERE s.id=p.availability_session_id AND s.user_id=p.user_id
      AND s.device_id=p.online_device_id AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp()
  ) THEN NULL ELSE GREATEST(p.online_until, CASE WHEN EXISTS (
    SELECT 1 FROM devices d JOIN sessions s ON s.id=p.availability_session_id
      AND s.user_id=d.user_id AND s.device_id=d.device_id
    WHERE p.background_until IS NOT NULL AND d.user_id=p.user_id AND d.device_id=p.online_device_id AND d.platform='ANDROID'
      AND d.push_token IS NOT NULL AND d.push_token<>'' AND d.notifications_granted
      AND d.microphone_granted AND d.camera_granted
      AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp()
  ) THEN LEAST(p.background_until,(SELECT expires_at FROM sessions WHERE id=p.availability_session_id)) END) END;
$$;
GRANT EXECUTE ON FUNCTION host_availability_until(host_profiles) TO dilki_app;
CREATE OR REPLACE VIEW discovery_hosts WITH (security_invoker=true) AS
SELECT p.user_id AS id,u.public_id,u.nickname,u.avatar_asset_id,u.avatar_preset_id,u.avatar_url,
  extract(year FROM age((now() AT TIME ZONE 'UTC')::date,u.date_of_birth))::int AS age,
  u.state,p.languages,p.activated_at,p.voice_enabled,p.video_enabled,p.chat_enabled,
  COALESCE(host_availability_until(p)>clock_timestamp() AND (p.voice_enabled OR p.video_enabled),false) AS online
FROM users u JOIN host_profiles p ON p.user_id=u.id
WHERE u.status='ACTIVE' AND u.role='HOST' AND u.onboarding_step='DONE'
  AND u.profile_completed_at IS NOT NULL AND p.activated_at IS NOT NULL
  AND p.languages_confirmed_at IS NOT NULL AND cardinality(p.languages)>0
  AND NOT u.legal_acceptance_required
  AND (SELECT v.status FROM host_verifications v WHERE v.user_id=u.id
    ORDER BY v.submitted_at DESC,v.id DESC LIMIT 1)='APPROVED'
  AND EXISTS (SELECT 1 FROM legal_acceptances a WHERE a.user_id=u.id AND a.document_id=(
    SELECT d.id FROM legal_documents d WHERE d.type='terms' AND d.published_at<=now()
      AND d.effective_date<=(now() AT TIME ZONE 'UTC')::date ORDER BY d.published_at DESC LIMIT 1))
  AND EXISTS (SELECT 1 FROM legal_acceptances a WHERE a.user_id=u.id AND a.document_id=(
    SELECT d.id FROM legal_documents d WHERE d.type='host_terms' AND d.published_at<=now()
      AND d.effective_date<=(now() AT TIME ZONE 'UTC')::date ORDER BY d.published_at DESC LIMIT 1));

CREATE INDEX call_host_terminal_history ON call_sessions(host_id,ended_at DESC,id DESC) WHERE state='ENDED';
CREATE INDEX call_host_connected_history ON call_sessions(host_id,connected_at,ended_at) WHERE state='ENDED' AND connected_at IS NOT NULL;
COMMIT;
