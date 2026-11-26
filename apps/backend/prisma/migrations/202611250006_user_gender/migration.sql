-- Existing accounts remain unset; do not infer gender or reset onboarding progress.
ALTER TABLE users ADD COLUMN gender text CHECK (gender IN ('MALE','FEMALE'));

-- Runtime writes may confirm an unset value, but cannot change or clear it afterwards.
-- Privileged support/admin overrides need their own audited approval workflow.
CREATE FUNCTION protect_confirmed_user_gender() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF current_user <> 'dilki_owner' AND OLD.gender IS NOT NULL AND NEW.gender IS DISTINCT FROM OLD.gender THEN
    RAISE EXCEPTION 'Confirmed gender is immutable' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER protect_confirmed_user_gender BEFORE UPDATE OF gender ON users
  FOR EACH ROW EXECUTE FUNCTION protect_confirmed_user_gender();
