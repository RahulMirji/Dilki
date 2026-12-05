-- One eligibility definition for discovery and shared avatar reads. No media join here:
-- the avatar policy consults this view and must never recurse into media_assets.
CREATE VIEW discovery_hosts WITH (security_invoker=true) AS
SELECT u.id,u.public_id,u.nickname,u.avatar_asset_id,u.avatar_preset_id,u.avatar_url,
  extract(year FROM age((now() AT TIME ZONE 'UTC')::date,u.date_of_birth))::int AS age,
  u.state,p.languages,p.activated_at,p.voice_enabled,p.video_enabled,p.chat_enabled,
  COALESCE(p.online_until>now() AND (p.voice_enabled OR p.video_enabled),false) AS online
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
GRANT SELECT ON discovery_hosts TO dilki_app;

-- Read only: existing owner/worker write policies remain authoritative.
-- Identity is bound by the authenticated API for the transaction lifetime.
CREATE POLICY media_host_avatar_read ON media_assets FOR SELECT TO dilki_app USING (
  purpose='AVATAR' AND status='APPROVED' AND object_key IS NOT NULL
  AND EXISTS (SELECT 1 FROM users viewer WHERE viewer.status='ACTIVE'
    AND viewer.id::text=current_setting('dilki.media_viewer',true))
  AND EXISTS (SELECT 1 FROM discovery_hosts h
    WHERE h.id=media_assets.user_id AND h.avatar_asset_id=media_assets.id)
);
CREATE INDEX host_profiles_discovery_order ON host_profiles(activated_at DESC,user_id DESC)
  WHERE activated_at IS NOT NULL;
