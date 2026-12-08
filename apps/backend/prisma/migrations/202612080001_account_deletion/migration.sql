-- Additive lifecycle records preserve financial and legal evidence under the same UUID.
ALTER TABLE users ALTER COLUMN phone_e164 DROP NOT NULL;
ALTER TABLE users DROP CONSTRAINT users_status_check;
ALTER TABLE users ADD CONSTRAINT users_status_check CHECK
  (status IN ('ACTIVE','BANNED','SUSPENDED','DELETING','UNDERAGE_BLOCKED','DELETED'));
ALTER TABLE users ADD CONSTRAINT users_deleted_phone_check CHECK
  ((status='DELETED' AND phone_e164 IS NULL) OR (status<>'DELETED' AND phone_e164 IS NOT NULL));

CREATE TABLE account_deletion_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id),
  requested_at timestamptz(3) NOT NULL DEFAULT now(),
  delete_at timestamptz(3) NOT NULL DEFAULT now()+interval '14 days',
  restored_at timestamptz(3),
  completed_at timestamptz(3),
  CHECK (delete_at>requested_at),
  CHECK (restored_at IS NULL OR completed_at IS NULL)
);
CREATE UNIQUE INDEX account_deletion_open ON account_deletion_requests(user_id)
  WHERE restored_at IS NULL AND completed_at IS NULL;
CREATE INDEX account_deletion_due ON account_deletion_requests(delete_at)
  WHERE restored_at IS NULL AND completed_at IS NULL;
CREATE INDEX account_restore_history ON account_deletion_requests(user_id,restored_at);

CREATE TABLE account_step_ups (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES users(id),
  session_id uuid NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  device_id uuid NOT NULL,
  purpose text NOT NULL CHECK (purpose='ACCOUNT_DELETION'),
  expires_at timestamptz(3) NOT NULL,
  verified_at timestamptz(3),
  token_hash char(64) UNIQUE,
  token_expires_at timestamptz(3),
  consumed_at timestamptz(3),
  created_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE INDEX account_step_up_owner ON account_step_ups(user_id,session_id,created_at);
GRANT SELECT,INSERT,UPDATE,DELETE ON account_step_ups TO dilki_app;
GRANT SELECT,INSERT,UPDATE ON account_deletion_requests TO dilki_app;

-- Only due, still-pending requests can erase identity. Runtime receives no new
-- permissions to edit review, legal, auth or financial history.
CREATE FUNCTION finalize_account_deletion(account_id uuid) RETURNS boolean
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
  IF EXISTS(SELECT 1 FROM public.media_assets WHERE user_id=account_id
    AND (lease_until>clock_timestamp() OR upload_expires_at>clock_timestamp()))
    OR EXISTS(SELECT 1 FROM public.call_sessions WHERE account_id IN(caller_id,host_id) AND state<>'ENDED')
    THEN RETURN false; END IF;
  IF EXISTS(SELECT 1 FROM public.ledger_accounts WHERE owner_id=account_id
    AND kind='EARNINGS' AND unit='INR_PAISE' AND balance>0) THEN RETURN false; END IF;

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
  UPDATE public.account_deletion_requests SET completed_at=clock_timestamp() WHERE id=request_id;
  RETURN true;
END $$;
REVOKE ALL ON FUNCTION finalize_account_deletion(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION finalize_account_deletion(uuid) TO dilki_app;
