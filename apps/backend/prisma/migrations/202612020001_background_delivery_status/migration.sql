-- Preserve a user-visible reason when push delivery suspends background availability.
-- Nullable expansion keeps existing readers and rows compatible during rollout.
BEGIN;
ALTER TABLE host_profiles ADD COLUMN background_unavailable_at timestamptz(3);
COMMIT;
