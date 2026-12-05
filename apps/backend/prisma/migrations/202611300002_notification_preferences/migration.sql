-- Expand only. One row per account, created on the first saved change; accounts without a row
-- read the role defaults. Only explicit choices are stored, so a category added later gets its
-- default without rewriting saved rows.
CREATE TABLE notification_preferences (
  user_id uuid PRIMARY KEY REFERENCES users(id),
  categories jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(categories) = 'object'),
  quiet_from char(5) CHECK (quiet_from ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  quiet_to char(5) CHECK (quiet_to ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  quiet_timezone text CHECK (quiet_timezone IN ('Asia/Kolkata')),
  updated_at timestamptz(3) NOT NULL DEFAULT now(),
  -- Quiet hours are all set or all unset, and never an empty or full-day window.
  CHECK ((quiet_from IS NULL) = (quiet_to IS NULL) AND (quiet_from IS NULL) = (quiet_timezone IS NULL)),
  CHECK (quiet_from IS NULL OR quiet_from <> quiet_to)
);
