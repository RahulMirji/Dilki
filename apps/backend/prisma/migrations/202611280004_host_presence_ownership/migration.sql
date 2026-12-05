-- A generation survives expiry and changes when presence is explicitly started/stopped.
-- Delayed renewals and writes from an older generation cannot restore Online.
ALTER TABLE host_profiles ADD COLUMN presence_version uuid NOT NULL DEFAULT gen_random_uuid();
