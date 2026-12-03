-- Expand-only rollout. Existing accounts/sessions and unknown historical online times stay intact.
BEGIN;
ALTER TABLE host_profiles ADD COLUMN went_online_at timestamptz(3);

-- Both old and new API instances already rotate the presence generation when acquiring a lease.
-- Renewals and channel edits keep the generation, so they cannot promote a host in discovery.
CREATE FUNCTION stamp_host_online_start() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF current_user='dilki_app' THEN
    NEW.went_online_at := CASE
      WHEN NEW.presence_version IS DISTINCT FROM OLD.presence_version
        AND NEW.online_device_id IS NOT NULL AND NEW.online_until>clock_timestamp()
      THEN date_trunc('milliseconds',clock_timestamp()) ELSE OLD.went_online_at END;
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION stamp_host_online_start() FROM PUBLIC;
CREATE TRIGGER host_online_start BEFORE UPDATE ON host_profiles
FOR EACH ROW EXECUTE FUNCTION stamp_host_online_start();

-- Unknown legacy online times retain activation order until the next genuine Online transition.
-- Heartbeats change neither indexed value, preserving HOT-update eligibility.
CREATE INDEX host_profiles_online_recency ON host_profiles
  (COALESCE(went_online_at,activated_at) DESC,user_id DESC) WHERE activated_at IS NOT NULL;
COMMIT;
