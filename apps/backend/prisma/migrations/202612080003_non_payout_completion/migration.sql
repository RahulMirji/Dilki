-- Additive completion of existing non-payout screens; no ledger or payment-policy changes.
CREATE TABLE host_favorites (
  account_id uuid NOT NULL REFERENCES users(id), host_id uuid NOT NULL REFERENCES users(id),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(), PRIMARY KEY(account_id,host_id), CHECK(account_id<>host_id)
);
CREATE INDEX host_favorites_target ON host_favorites(host_id);
CREATE TABLE call_ratings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), call_id uuid NOT NULL REFERENCES call_sessions(id),
  rater_id uuid NOT NULL REFERENCES users(id), host_id uuid NOT NULL REFERENCES users(id),
  stars integer NOT NULL CHECK(stars BETWEEN 1 AND 5), tags text[] NOT NULL DEFAULT '{}',
  comment text CHECK(length(comment)<=500), request_hash char(64) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(), UNIQUE(call_id,rater_id),
  CHECK(tags <@ ARRAY['FRIENDLY','GREAT_VOICE','POLITE']::text[])
);
CREATE INDEX call_ratings_host ON call_ratings(host_id,created_at);
CREATE TABLE help_feedback (
  account_id uuid NOT NULL REFERENCES users(id), article_id text NOT NULL,
  helpful boolean NOT NULL, updated_at timestamptz NOT NULL DEFAULT clock_timestamp(), PRIMARY KEY(account_id,article_id)
);
CREATE TABLE system_notices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), account_id uuid NOT NULL REFERENCES users(id),
  event_key text NOT NULL, kind text NOT NULL CHECK(kind IN('RECHARGE','VERIFICATION','SAFETY','ANNOUNCEMENT')),
  template text NOT NULL CHECK(template IN('RECHARGE_SUCCEEDED','RECHARGE_FAILED','VERIFICATION_APPROVED','VERIFICATION_REJECTED','SAFETY_WARNING','SAFETY_REVERSED','RECEIPT_ACCEPTED','RECEIPT_FAILED')),
  created_at timestamptz(3) NOT NULL DEFAULT clock_timestamp(), UNIQUE(account_id,event_key)
);
CREATE INDEX system_notices_page ON system_notices(account_id,created_at DESC,id DESC);
CREATE TABLE account_strikes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), account_id uuid NOT NULL REFERENCES users(id),
  call_id uuid NOT NULL REFERENCES call_sessions(id), operation_id uuid NOT NULL UNIQUE,
  violation text NOT NULL CHECK(violation IN('INAPPROPRIATE_CONTENT','HARASSMENT','FRAUD','IMPERSONATION')),
  level text NOT NULL DEFAULT 'WARNING' CHECK(level='WARNING'),
  consequence text NOT NULL DEFAULT 'NONE' CHECK(consequence='NONE'),
  issued_at timestamptz(3) NOT NULL DEFAULT clock_timestamp(), expires_at timestamptz(3) NOT NULL,
  acknowledged_at timestamptz(3), reversed_at timestamptz(3), issuer text NOT NULL CHECK(length(issuer) BETWEEN 1 AND 128),
  CHECK(expires_at>issued_at)
);
CREATE INDEX account_strikes_pending ON account_strikes(account_id,issued_at,id) WHERE acknowledged_at IS NULL AND reversed_at IS NULL;
CREATE TABLE safety_action_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), strike_id uuid NOT NULL REFERENCES account_strikes(id),
  actor text NOT NULL, action text NOT NULL CHECK(action IN('ISSUED','REVERSED')), reason text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE receipt_email_challenges (
  id uuid PRIMARY KEY, account_id uuid NOT NULL REFERENCES users(id), session_id uuid NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  device_id uuid NOT NULL, email text NOT NULL, email_hash char(64) NOT NULL, code_hash char(64) NOT NULL,
  attempts integer NOT NULL DEFAULT 0, expires_at timestamptz NOT NULL,
  sent_at timestamptz, verified_at timestamptz, grant_hash char(64) UNIQUE, grant_expires_at timestamptz,
  consumed_at timestamptz, created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX receipt_email_budget ON receipt_email_challenges(account_id,created_at DESC);
CREATE INDEX receipt_email_destination_budget ON receipt_email_challenges(email_hash,created_at DESC);
CREATE TABLE receipt_exports (
  id uuid PRIMARY KEY, account_id uuid NOT NULL REFERENCES users(id), idempotency_key uuid NOT NULL,
  request_hash char(64) NOT NULL, email text, range_start timestamptz NOT NULL, range_end timestamptz NOT NULL,
  receipt_snapshot jsonb NOT NULL, state text NOT NULL DEFAULT 'QUEUED'
    CHECK(state IN('QUEUED','PROCESSING','ACCEPTED','FAILED','CANCELLED','EMPTY','REVIEW')),
  attempts integer NOT NULL DEFAULT 0, next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  lease_id uuid, lease_until timestamptz, provider_id text, failure_code text,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(), completed_at timestamptz,
  UNIQUE(account_id,idempotency_key), CHECK(range_start<range_end)
);
CREATE INDEX receipt_exports_due ON receipt_exports(next_attempt_at) WHERE state IN('QUEUED','PROCESSING');
CREATE TABLE deletion_reminder_deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), request_id uuid NOT NULL REFERENCES account_deletion_requests(id),
  reminder_day integer NOT NULL CHECK(reminder_day IN(7,13)), channel text NOT NULL DEFAULT 'SMS' CHECK(channel='SMS'),
  state text NOT NULL DEFAULT 'PENDING' CHECK(state IN('PENDING','PROCESSING','ACCEPTED','CANCELLED','EXPIRED','FAILED','REVIEW')),
  attempts integer NOT NULL DEFAULT 0, next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  lease_id uuid, lease_until timestamptz, provider_id text, failure_code text,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(), completed_at timestamptz,
  UNIQUE(request_id,reminder_day,channel)
);
CREATE INDEX deletion_reminders_due ON deletion_reminder_deliveries(next_attempt_at) WHERE state IN('PENDING','PROCESSING');

-- Worker/app can read but cannot issue strikes or rewrite immutable moderation evidence.
GRANT SELECT,INSERT,DELETE ON host_favorites TO dilki_app;
GRANT SELECT,INSERT ON call_ratings TO dilki_app;
REVOKE UPDATE,DELETE,TRUNCATE ON call_ratings FROM dilki_app;
GRANT SELECT,INSERT,UPDATE,DELETE ON help_feedback TO dilki_app;
GRANT SELECT,INSERT,DELETE ON system_notices TO dilki_app;
GRANT SELECT ON account_strikes,safety_action_events TO dilki_app;
REVOKE INSERT,UPDATE,DELETE,TRUNCATE ON account_strikes,safety_action_events FROM dilki_app;
GRANT SELECT,INSERT,UPDATE,DELETE ON receipt_email_challenges,receipt_exports,deletion_reminder_deliveries TO dilki_app;

CREATE FUNCTION acknowledge_account_strike(account uuid, strike uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
BEGIN
  PERFORM 1 FROM public.users WHERE id=account FOR UPDATE;
  IF NOT EXISTS(SELECT 1 FROM public.account_strikes WHERE id=strike AND account_id=account) THEN
    RAISE EXCEPTION 'STRIKE_NOT_FOUND' USING ERRCODE='P0002';
  END IF;
  UPDATE public.account_strikes SET acknowledged_at=COALESCE(acknowledged_at,clock_timestamp()) WHERE id=strike AND account_id=account;
  UPDATE public.users SET strike_pending=EXISTS(SELECT 1 FROM public.account_strikes
    WHERE account_id=account AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) WHERE id=account;
END $$;
REVOKE ALL ON FUNCTION acknowledge_account_strike(uuid,uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION acknowledge_account_strike(uuid,uuid) TO dilki_app;

-- State transitions and notices commit together even for controlled operator decisions.
CREATE FUNCTION non_payout_source_notice() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
BEGIN
  IF TG_TABLE_NAME='wallet_purchase_orders' THEN
    IF NEW.state IN('SUCCEEDED','FAILED') AND NEW.state IS DISTINCT FROM OLD.state THEN
      INSERT INTO public.system_notices(account_id,event_key,kind,template)
      SELECT NEW.user_id,'recharge:'||NEW.id||':'||NEW.state,'RECHARGE','RECHARGE_'||NEW.state
      FROM public.users WHERE id=NEW.user_id AND status NOT IN('DELETED','DELETING') ON CONFLICT DO NOTHING;
    END IF;
  ELSE
    IF NEW.status IN('APPROVED','REJECTED') AND NEW.status IS DISTINCT FROM OLD.status THEN
      INSERT INTO public.system_notices(account_id,event_key,kind,template)
      SELECT NEW.user_id,'verification:'||NEW.id||':'||NEW.status,'VERIFICATION','VERIFICATION_'||NEW.status
      FROM public.users WHERE id=NEW.user_id AND status NOT IN('DELETED','DELETING') ON CONFLICT DO NOTHING;
    END IF;
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION non_payout_source_notice() FROM PUBLIC;
CREATE TRIGGER wallet_notice AFTER UPDATE OF state ON wallet_purchase_orders FOR EACH ROW EXECUTE FUNCTION non_payout_source_notice();
CREATE TRIGGER verification_notice AFTER UPDATE OF status ON host_verifications FOR EACH ROW EXECUTE FUNCTION non_payout_source_notice();

CREATE FUNCTION cancel_restored_reminders() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
BEGIN
  IF NEW.restored_at IS NOT NULL OR NEW.completed_at IS NOT NULL THEN
    UPDATE public.deletion_reminder_deliveries SET state='CANCELLED',lease_id=NULL,lease_until=NULL,completed_at=clock_timestamp()
      WHERE request_id=NEW.id AND state IN('PENDING','PROCESSING');
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION cancel_restored_reminders() FROM PUBLIC;
CREATE TRIGGER cancel_deletion_reminders AFTER UPDATE OF restored_at,completed_at ON account_deletion_requests FOR EACH ROW EXECUTE FUNCTION cancel_restored_reminders();

-- Extend erasure without modifying an applied migration.
CREATE OR REPLACE FUNCTION finalize_account_deletion(account_id uuid) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE request_id uuid;
BEGIN
  PERFORM 1 FROM public.users WHERE id=account_id AND status='DELETING' FOR UPDATE;
  IF NOT FOUND THEN RETURN false; END IF;
  SELECT id INTO request_id FROM public.account_deletion_requests
    WHERE user_id=account_id AND restored_at IS NULL AND completed_at IS NULL
      AND delete_at<=clock_timestamp() FOR UPDATE;
  IF request_id IS NULL THEN RETURN false; END IF;
  -- A scan/upload lease must drain before physical removal. The next sweep retries.
  UPDATE public.account_deletion_requests SET last_attempt_at=clock_timestamp() WHERE id=request_id;
  IF EXISTS(SELECT 1 FROM public.media_assets WHERE user_id=account_id
    AND (lease_until>clock_timestamp() OR upload_expires_at>clock_timestamp())) THEN
    UPDATE public.account_deletion_requests SET blocked_reason='MEDIA_LEASE',
      blocked_at=COALESCE(blocked_at,clock_timestamp()) WHERE id=request_id;
    RETURN false;
  END IF;
  IF EXISTS(SELECT 1 FROM public.call_sessions WHERE account_id IN(caller_id,host_id) AND state<>'ENDED') THEN
    UPDATE public.account_deletion_requests SET blocked_reason='ACTIVE_CALL',
      blocked_at=COALESCE(blocked_at,clock_timestamp()) WHERE id=request_id;
    RETURN false;
  END IF;
  UPDATE public.account_deletion_requests SET blocked_reason=NULL,blocked_at=NULL WHERE id=request_id;
  -- Positive host earnings remain payable in the sealed ledger after PII erasure.
  -- Neither existing balances nor late pre-erasure settlement may prevent deletion.

  -- Incomplete paid-message blocks have not been charged. Release their holds
  -- for either participant, including customers whose host has been deleted.
  PERFORM id FROM public.chat_paid_blocks WHERE account_id IN(user_id,host_id)
    AND settled_at IS NULL ORDER BY id FOR UPDATE;
  UPDATE public.ledger_accounts a SET reserved=a.reserved-b.amount,revision=a.revision+1
    FROM (SELECT user_id,sum(reserved_subunits)::bigint amount FROM public.chat_paid_blocks
      WHERE account_id IN(user_id,host_id) AND settled_at IS NULL GROUP BY user_id) b
    WHERE a.owner_id=b.user_id AND a.realm='TEST' AND a.kind='SPENDING' AND a.unit='DIAMOND_SUBUNIT';
  UPDATE public.chat_paid_blocks SET settled_at=clock_timestamp()
    WHERE account_id IN(user_id,host_id) AND settled_at IS NULL;

  UPDATE public.sessions SET revoked_at=COALESCE(revoked_at,clock_timestamp()),
    revoked_reason=COALESCE(revoked_reason,'ACCOUNT_DELETED') WHERE user_id=account_id;
  UPDATE public.refresh_tokens SET revoked_at=COALESCE(revoked_at,clock_timestamp())
    WHERE session_id IN(SELECT id FROM public.sessions WHERE user_id=account_id);
  DELETE FROM public.account_step_ups WHERE user_id=account_id;
  -- Null frees the phone for a fresh account; random hash breaks the old phone link.
  UPDATE public.users SET status='DELETED',phone_e164=NULL,
    phone_hash=replace(gen_random_uuid()::text,'-','')||replace(gen_random_uuid()::text,'-',''),
    nickname=NULL,avatar_url=NULL,avatar_asset_id=NULL,avatar_preset_id=NULL,
    gender=NULL,date_of_birth=NULL,state=NULL,languages='{}',intended_role=NULL,
    profile_completed_at=NULL,deletion=NULL,restriction=NULL WHERE id=account_id;
  UPDATE public.host_profiles SET languages='{}',languages_confirmed_at=NULL,
    online_until=NULL,online_device_id=NULL,background_until=NULL,background_unavailable_at=NULL,
    availability_session_id=NULL,presence_version=gen_random_uuid(),leaderboard_visible=false
    WHERE user_id=account_id;
  UPDATE public.devices SET push_token=NULL,voip_token=NULL,model=NULL,os_version=NULL,
    camera_granted=false,microphone_granted=false,notifications_granted=false WHERE user_id=account_id;
  DELETE FROM public.notification_preferences WHERE user_id=account_id;
  UPDATE public.chat_messages SET text='[Deleted message]',request_hash=repeat('0',64)
    WHERE sender_id=account_id;
  -- Replay snapshots also contain names, photos and message text.
  DELETE FROM public.chat_events WHERE recipient_id=account_id OR chat_id IN
    (SELECT id FROM public.chat_threads WHERE account_id IN(user_id,host_id));
  UPDATE public.chat_participants SET hidden=true WHERE user_id=account_id;
  UPDATE public.chat_push_deliveries SET state='SKIPPED',lease_until=NULL,claim_id=NULL
    WHERE recipient_id=account_id AND state='PENDING';
  -- Ledger rows are retained and sealed; access is closed rather than rewriting money.
  UPDATE public.ledger_accounts SET frozen=true WHERE owner_id=account_id;
  UPDATE public.media_assets SET status='DELETED',url=NULL,lease_id=NULL,lease_until=NULL,
    reason_code='ACCOUNT_DELETED',updated_at=clock_timestamp() WHERE user_id=account_id;
  DELETE FROM public.host_favorites f WHERE f.account_id=finalize_account_deletion.account_id OR f.host_id=finalize_account_deletion.account_id;
  DELETE FROM public.help_feedback f WHERE f.account_id=finalize_account_deletion.account_id;
  DELETE FROM public.system_notices n WHERE n.account_id=finalize_account_deletion.account_id;
  DELETE FROM public.receipt_email_challenges e WHERE e.account_id=finalize_account_deletion.account_id;
  UPDATE public.receipt_exports e SET email=NULL,receipt_snapshot='[]',state=CASE WHEN state IN('QUEUED','PROCESSING') THEN 'CANCELLED' ELSE state END,
    lease_id=NULL,lease_until=NULL WHERE e.account_id=finalize_account_deletion.account_id;
  UPDATE public.call_ratings r SET comment=NULL WHERE r.rater_id=finalize_account_deletion.account_id;
  UPDATE public.account_deletion_requests SET completed_at=clock_timestamp() WHERE id=request_id;
  RETURN true;
END $$;
REVOKE ALL ON FUNCTION finalize_account_deletion(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION finalize_account_deletion(uuid) TO dilki_app;
