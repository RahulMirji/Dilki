-- Runtime requests bind the verified user ID only for the transaction lifetime.
-- The migration owner retains administrative access; clients never receive database credentials.
ALTER TABLE media_assets ENABLE ROW LEVEL SECURITY;
CREATE POLICY media_owner ON media_assets TO dilki_app
  USING (user_id::text = current_setting('dilki.media_owner', true))
  WITH CHECK (user_id::text = current_setting('dilki.media_owner', true));
CREATE POLICY media_worker ON media_assets TO dilki_app
  USING (current_setting('dilki.media_worker', true) = 'on')
  WITH CHECK (current_setting('dilki.media_worker', true) = 'on');
