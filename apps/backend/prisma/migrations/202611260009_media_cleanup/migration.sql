-- Record final quarantine cleanup so completed assets cannot starve later cleanup batches.
ALTER TABLE media_assets ADD COLUMN raw_deleted_at timestamptz(3);
CREATE INDEX media_assets_raw_cleanup ON media_assets(updated_at) WHERE raw_deleted_at IS NULL;
