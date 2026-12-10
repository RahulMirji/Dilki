-- Test-only host liabilities. Existing TEST money never becomes LIVE money.
CREATE TABLE payout_policy_versions (
 id integer PRIMARY KEY, realm text NOT NULL CHECK(realm='TEST'), minimum_paise bigint NOT NULL CHECK(minimum_paise=10000),
 interval_seconds integer NOT NULL CHECK(interval_seconds=86400), maximum_paise bigint NOT NULL,
 daily_maximum_paise bigint NOT NULL, replacement_cooldown_seconds integer NOT NULL DEFAULT 604800,
 fee_paise bigint NOT NULL DEFAULT 0 CHECK(fee_paise=0), withholding_paise bigint NOT NULL DEFAULT 0 CHECK(withholding_paise=0),
 description text NOT NULL, created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
INSERT INTO payout_policy_versions(id,realm,minimum_paise,interval_seconds,maximum_paise,daily_maximum_paise,description)
 VALUES(1,'TEST',10000,86400,1000000,2000000,'DEVELOPMENT ONLY: owner minimum/interval; synthetic upper limits; zero test deductions');
CREATE TABLE host_financial_kyc (
 account_id uuid PRIMARY KEY REFERENCES users(id), revision integer NOT NULL DEFAULT 1,
 status text NOT NULL DEFAULT 'DRAFT' CHECK(status IN('DRAFT','IN_REVIEW','VERIFIED','REJECTED')),
 identity_encrypted text, pan_masked text, reason text, submitted_at timestamptz, reviewed_at timestamptz,
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(), updated_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE host_payout_methods (
 id uuid PRIMARY KEY, account_id uuid NOT NULL REFERENCES users(id), realm text NOT NULL DEFAULT 'TEST' CHECK(realm='TEST'),
 version integer NOT NULL, kyc_revision integer NOT NULL, type text NOT NULL CHECK(type IN('BANK','UPI')),
 details_encrypted text, fingerprint char(64) NOT NULL, masked_account text NOT NULL,
 active boolean NOT NULL DEFAULT true, state text NOT NULL DEFAULT 'PENDING' CHECK(state IN('PENDING','READY','FAILED','REVIEW')),
 verification text NOT NULL DEFAULT 'UNVERIFIED' CHECK(verification IN('UNVERIFIED','MANUAL_TEST')),
 contact_id text, fund_account_id text, idempotency_key uuid NOT NULL, request_hash char(64) NOT NULL,
 changed_at timestamptz NOT NULL DEFAULT clock_timestamp(), withdraw_after timestamptz NOT NULL DEFAULT clock_timestamp(),
 attempts integer NOT NULL DEFAULT 0, next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 lease_id uuid, lease_until timestamptz, failure_code text,
 UNIQUE(account_id,realm,version), UNIQUE(account_id,realm,idempotency_key)
);
CREATE UNIQUE INDEX payout_one_active_method ON host_payout_methods(account_id,realm) WHERE active;
CREATE TABLE host_kyc_documents (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), account_id uuid NOT NULL REFERENCES users(id), revision integer NOT NULL,
 upload_id uuid NOT NULL UNIQUE REFERENCES media_assets(id), created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE payout_audit_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), account_id uuid NOT NULL REFERENCES users(id), entity_id uuid,
 actor text NOT NULL, action text NOT NULL, reason text NOT NULL CHECK(length(reason) BETWEEN 1 AND 500),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE withdrawal_quotes (
 id uuid PRIMARY KEY, account_id uuid NOT NULL REFERENCES users(id), session_id uuid NOT NULL,
 realm text NOT NULL DEFAULT 'TEST' CHECK(realm='TEST'), method_id uuid NOT NULL REFERENCES host_payout_methods(id),
 method_version integer NOT NULL, kyc_revision integer NOT NULL, policy_id integer NOT NULL REFERENCES payout_policy_versions(id),
 payout_mode text NOT NULL DEFAULT 'IMPS' CHECK(payout_mode IN('IMPS','NEFT','RTGS','UPI')),
 amount_paise bigint NOT NULL CHECK(amount_paise>=10000), fee_paise bigint NOT NULL DEFAULT 0 CHECK(fee_paise=0),
 withholding_paise bigint NOT NULL DEFAULT 0 CHECK(withholding_paise=0), net_paise bigint NOT NULL CHECK(net_paise=amount_paise),
 expires_at timestamptz NOT NULL DEFAULT (clock_timestamp()+interval '5 minutes'), consumed_at timestamptz,
 created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE payout_action_intents (
 id uuid PRIMARY KEY, account_id uuid NOT NULL REFERENCES users(id), session_id uuid NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
 device_id uuid NOT NULL, purpose text NOT NULL CHECK(purpose IN('WITHDRAWAL','PAYOUT_METHOD_CHANGE')),
 fingerprint char(64) NOT NULL, payload jsonb NOT NULL, expires_at timestamptz NOT NULL,
 consumed_at timestamptz, created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE UNIQUE INDEX payout_withdrawal_intent_key ON payout_action_intents(account_id,(payload->>'request_key')) WHERE purpose='WITHDRAWAL';
CREATE UNIQUE INDEX payout_method_intent_key ON payout_action_intents(account_id,(payload->>'request_key')) WHERE purpose='PAYOUT_METHOD_CHANGE';
ALTER TABLE account_step_ups DROP CONSTRAINT account_step_ups_purpose_check;
ALTER TABLE account_step_ups ADD CONSTRAINT account_step_ups_purpose_check CHECK(purpose IN('ACCOUNT_DELETION','WITHDRAWAL','PAYOUT_METHOD_CHANGE'));
ALTER TABLE account_step_ups ADD COLUMN intent_id uuid REFERENCES payout_action_intents(id) ON DELETE CASCADE;
ALTER TABLE account_step_ups ADD CONSTRAINT payout_step_up_intent CHECK((purpose='ACCOUNT_DELETION')=(intent_id IS NULL));
CREATE TABLE host_withdrawals (
 id uuid PRIMARY KEY, account_id uuid NOT NULL REFERENCES users(id), realm text NOT NULL DEFAULT 'TEST' CHECK(realm='TEST'),
 client_key uuid NOT NULL, request_hash char(64) NOT NULL, quote_id uuid NOT NULL UNIQUE REFERENCES withdrawal_quotes(id),
 method_id uuid NOT NULL REFERENCES host_payout_methods(id), policy_id integer NOT NULL REFERENCES payout_policy_versions(id),
 amount_paise bigint NOT NULL CHECK(amount_paise>=10000), net_paise bigint NOT NULL CHECK(net_paise=amount_paise),
 fee_paise bigint NOT NULL DEFAULT 0 CHECK(fee_paise=0), withholding_paise bigint NOT NULL DEFAULT 0 CHECK(withholding_paise=0),
 destination jsonb NOT NULL, provider_request jsonb NOT NULL, provider_key uuid NOT NULL UNIQUE,
 status text NOT NULL DEFAULT 'REQUESTED' CHECK(status IN('REQUESTED','SUBMITTING','PENDING_APPROVAL','QUEUED','PROCESSING','COMPLETED','FAILED','CANCELLED','REVERSED','REVIEW')),
 funds_status text NOT NULL DEFAULT 'RESERVED' CHECK(funds_status IN('RESERVED','DEBITED','RELEASED','RESTORED')),
 provider_id text UNIQUE, provider_status text, utr text, provider_fees_paise bigint NOT NULL DEFAULT 0, provider_tax_paise bigint NOT NULL DEFAULT 0,
 uncertain boolean NOT NULL DEFAULT false, attempts integer NOT NULL DEFAULT 0,
 next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(), lease_id uuid, lease_until timestamptz, failure_code text,
 accepted_at timestamptz NOT NULL DEFAULT clock_timestamp(), next_withdrawal_at timestamptz NOT NULL,
 completed_at timestamptz, updated_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 UNIQUE(account_id,realm,client_key), CHECK(next_withdrawal_at=accepted_at+interval '24 hours')
);
CREATE INDEX withdrawal_owner_page ON host_withdrawals(account_id,accepted_at DESC,id DESC);
CREATE INDEX withdrawal_due ON host_withdrawals(next_attempt_at) WHERE status NOT IN('CANCELLED','REVERSED','FAILED');
CREATE TABLE host_withdrawal_holds (
 withdrawal_id uuid PRIMARY KEY REFERENCES host_withdrawals(id), account_id uuid NOT NULL REFERENCES users(id),
 amount_paise bigint NOT NULL CHECK(amount_paise>=10000), state text NOT NULL DEFAULT 'ACTIVE' CHECK(state IN('ACTIVE','CONSUMED','RELEASED')),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE payout_webhook_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), realm text NOT NULL CHECK(realm='TEST'), event_id text NOT NULL UNIQUE,
 payload_hash char(64) NOT NULL, body_encrypted text NOT NULL, provider_id text NOT NULL,
 state text NOT NULL DEFAULT 'RECEIVED' CHECK(state IN('RECEIVED','DONE','REVIEW')),
 failure_code text, created_at timestamptz NOT NULL DEFAULT clock_timestamp(), completed_at timestamptz
 ,attempts integer NOT NULL DEFAULT 0,next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(),lease_id uuid,lease_until timestamptz
);
CREATE TABLE payout_simulated_objects (
 id text PRIMARY KEY, kind text NOT NULL, request_key text NOT NULL UNIQUE, request_hash char(64) NOT NULL,
 payload jsonb NOT NULL, created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
ALTER TABLE admins ADD COLUMN kyc_review boolean NOT NULL DEFAULT false, ADD COLUMN payout_review boolean NOT NULL DEFAULT false;
GRANT SELECT ON payout_policy_versions TO dilki_app;
REVOKE INSERT,UPDATE,DELETE,TRUNCATE ON payout_policy_versions FROM dilki_app;
GRANT SELECT,INSERT,UPDATE ON host_financial_kyc,host_payout_methods,withdrawal_quotes,payout_action_intents,host_withdrawals,host_withdrawal_holds,payout_webhook_events,payout_simulated_objects TO dilki_app;
REVOKE DELETE,TRUNCATE ON host_financial_kyc,host_payout_methods,withdrawal_quotes,host_withdrawals,host_withdrawal_holds,payout_webhook_events,payout_simulated_objects FROM dilki_app;
GRANT DELETE ON payout_action_intents TO dilki_app;
GRANT SELECT,INSERT,DELETE ON host_kyc_documents TO dilki_app;
GRANT SELECT,INSERT ON payout_audit_events TO dilki_app;
REVOKE UPDATE,DELETE,TRUNCATE ON payout_audit_events FROM dilki_app;
CREATE FUNCTION protect_financial_kyc_decision() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF current_user='dilki_app' AND NEW.status IN('VERIFIED','REJECTED') AND (TG_OP='INSERT' OR NEW.status IS DISTINCT FROM OLD.status) THEN
  RAISE EXCEPTION 'PRIVILEGED_KYC_REVIEW_REQUIRED';
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER financial_kyc_review_guard BEFORE INSERT OR UPDATE ON host_financial_kyc FOR EACH ROW EXECUTE FUNCTION protect_financial_kyc_decision();
CREATE FUNCTION lock_payout_review_account(account_id uuid) RETURNS TABLE(id uuid,status text,role text)
 LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
 SELECT u.id,u.status,u.role FROM public.users u WHERE u.id=account_id FOR UPDATE
$$;
REVOKE ALL ON FUNCTION lock_payout_review_account(uuid) FROM PUBLIC,dilki_app;
CREATE FUNCTION emit_payout_kyc_review_notice(account_id uuid,revision integer) RETURNS void
 LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
 INSERT INTO public.system_notices(account_id,event_key,kind,template)
 SELECT k.account_id,'payout-kyc:'||k.account_id||':'||k.revision,'ANNOUNCEMENT','PAYOUT_KYC_REVIEWED'
 FROM public.host_financial_kyc k JOIN public.users u ON u.id=k.account_id
 WHERE k.account_id=emit_payout_kyc_review_notice.account_id AND k.revision=emit_payout_kyc_review_notice.revision
 AND k.status IN('VERIFIED','REJECTED') AND u.status='ACTIVE' ON CONFLICT DO NOTHING
$$;
REVOKE ALL ON FUNCTION emit_payout_kyc_review_notice(uuid,integer) FROM PUBLIC,dilki_app;
DO $$ DECLARE r record; BEGIN
 FOR r IN SELECT rolname FROM pg_roles WHERE rolname ~ '^dilki_admin(_[a-z0-9_]+)?$' LOOP
  EXECUTE format('GRANT SELECT,UPDATE ON host_financial_kyc,host_payout_methods TO %I',r.rolname);
  EXECUTE format('GRANT SELECT ON host_kyc_documents,host_withdrawals,host_withdrawal_holds,payout_policy_versions,payout_webhook_events,payout_simulated_objects TO %I',r.rolname);
  EXECUTE format('GRANT SELECT,INSERT ON payout_audit_events TO %I',r.rolname);
  EXECUTE format('GRANT SELECT ON media_assets,account_strikes TO %I',r.rolname);
  EXECUTE format('GRANT EXECUTE ON FUNCTION lock_payout_review_account(uuid) TO %I',r.rolname);
  EXECUTE format('GRANT EXECUTE ON FUNCTION emit_payout_kyc_review_notice(uuid,integer) TO %I',r.rolname);
  EXECUTE format('DROP POLICY IF EXISTS %I ON media_assets',r.rolname);
  EXECUTE format('CREATE POLICY %I ON media_assets FOR SELECT TO %I USING(purpose IN(''HOST_VERIFICATION_VIDEO'',''KYC_DOCUMENT''))',r.rolname,r.rolname);
 END LOOP;
END $$;
ALTER TABLE media_assets DROP CONSTRAINT media_assets_purpose_policy;
ALTER TABLE media_assets ADD CONSTRAINT media_assets_purpose_policy CHECK(
 (purpose='AVATAR' AND content_type IN('image/jpeg','image/png','image/webp') AND expected_bytes BETWEEN 1 AND 5000000
  AND (byte_size IS NULL OR byte_size BETWEEN 1 AND 100000) AND (width IS NULL OR width BETWEEN 1 AND 512) AND (height IS NULL OR height BETWEEN 1 AND 512))
 OR (purpose='HOST_VERIFICATION_VIDEO' AND content_type='video/mp4' AND expected_bytes BETWEEN 1 AND 15000000
  AND (byte_size IS NULL OR byte_size BETWEEN 1 AND 15000000) AND url IS NULL)
 OR (purpose='KYC_DOCUMENT' AND content_type IN('image/jpeg','image/png') AND expected_bytes BETWEEN 1 AND 5000000
  AND (byte_size IS NULL OR byte_size BETWEEN 1 AND 5000000) AND url IS NULL)
);
-- Payout notices use the existing mandatory inbox; no optional sender activation.
ALTER TABLE system_notices DROP CONSTRAINT system_notices_template_check;
ALTER TABLE system_notices ADD CONSTRAINT system_notices_template_check CHECK(template IN('RECHARGE_SUCCEEDED','RECHARGE_FAILED','VERIFICATION_APPROVED','VERIFICATION_REJECTED','SAFETY_WARNING','SAFETY_REVERSED','RECEIPT_ACCEPTED','RECEIPT_FAILED','PAYOUT_KYC_REVIEWED','PAYOUT_UPDATED'));
-- Preserve the prior finalizer exactly, wrap its additional financial cleanup.
ALTER FUNCTION finalize_account_deletion(uuid) RENAME TO finalize_account_deletion_before_payouts;
-- PL/pgSQL qualifies parameters with its function name; preserve the retained body under the renamed entry point.
DO $migration$ BEGIN
 EXECUTE replace(pg_get_functiondef('finalize_account_deletion_before_payouts(uuid)'::regprocedure),
  'finalize_account_deletion.account_id','finalize_account_deletion_before_payouts.account_id');
END $migration$;
REVOKE ALL ON FUNCTION finalize_account_deletion_before_payouts(uuid) FROM PUBLIC,dilki_app;
CREATE FUNCTION finalize_account_deletion(account_id uuid) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE w record; finalized boolean;
BEGIN
 PERFORM 1 FROM public.users WHERE id=account_id AND status='DELETING' FOR UPDATE;
 IF NOT FOUND THEN RETURN false; END IF;
 FOR w IN SELECT x.* FROM public.host_withdrawals x WHERE x.account_id=finalize_account_deletion.account_id AND status='REQUESTED' AND attempts=0 AND provider_id IS NULL FOR UPDATE LOOP
  UPDATE public.ledger_accounts SET reserved=reserved-w.amount_paise,revision=revision+1 WHERE owner_id=account_id AND realm='TEST' AND kind='EARNINGS' AND unit='INR_PAISE';
  UPDATE public.host_withdrawal_holds SET state='RELEASED' WHERE withdrawal_id=w.id AND state='ACTIVE';
  UPDATE public.host_withdrawals SET status='CANCELLED',funds_status='RELEASED',failure_code='ACCOUNT_DELETED',completed_at=clock_timestamp() WHERE id=w.id;
 END LOOP;
 finalized:=public.finalize_account_deletion_before_payouts(account_id);
 IF finalized THEN
  UPDATE public.host_financial_kyc k SET identity_encrypted=NULL,pan_masked=NULL WHERE k.account_id=finalize_account_deletion.account_id;
  UPDATE public.host_payout_methods m SET details_encrypted=NULL,active=false WHERE m.account_id=finalize_account_deletion.account_id;
  DELETE FROM public.host_kyc_documents d WHERE d.account_id=finalize_account_deletion.account_id;
  UPDATE public.payout_action_intents i SET payload='{}',consumed_at=COALESCE(consumed_at,clock_timestamp()) WHERE i.account_id=finalize_account_deletion.account_id;
 END IF;
 RETURN finalized;
END $$;
REVOKE ALL ON FUNCTION finalize_account_deletion(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION finalize_account_deletion(uuid) TO dilki_app;
