-- Expand only. NULL means physical deletion has not yet been confirmed by the worker.
-- Existing review decisions, host accounts and consent evidence remain unchanged.
ALTER TABLE media_assets ADD COLUMN purged_at timestamptz(3);
CREATE INDEX media_assets_verification_retention ON media_assets(available_at,created_at)
  WHERE purpose='HOST_VERIFICATION_VIDEO' AND purged_at IS NULL;
