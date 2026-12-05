BEGIN;
-- Development commerce. Financial history survives account/message UI cleanup.
CREATE TABLE wallet_pricing_versions (
 id uuid PRIMARY KEY, version integer NOT NULL UNIQUE CHECK(version>0),
 subunits_per_diamond bigint NOT NULL CHECK(subunits_per_diamond>0),
 voice_subunits_per_minute bigint NOT NULL CHECK(voice_subunits_per_minute>0),
 video_subunits_per_minute bigint NOT NULL CHECK(video_subunits_per_minute>0),
 voice_host_paise_per_minute bigint NOT NULL CHECK(voice_host_paise_per_minute>=0),
 video_host_paise_per_minute bigint NOT NULL CHECK(video_host_paise_per_minute>=0),
 message_subunits bigint NOT NULL CHECK(message_subunits>0), message_host_paise bigint NOT NULL CHECK(message_host_paise>=0),
 free_messages integer NOT NULL CHECK(free_messages>=0), introductions integer NOT NULL CHECK(introductions>=0),
 active boolean NOT NULL DEFAULT false, created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE UNIQUE INDEX wallet_one_active_pricing ON wallet_pricing_versions(active) WHERE active;
CREATE FUNCTION wallet_pricing_immutable() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF to_jsonb(NEW)-'active' IS DISTINCT FROM to_jsonb(OLD)-'active' THEN RAISE EXCEPTION 'IMMUTABLE_PRICING_VERSION'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER wallet_pricing_immutable BEFORE UPDATE ON wallet_pricing_versions FOR EACH ROW EXECUTE FUNCTION wallet_pricing_immutable();
CREATE TABLE wallet_bundles (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), pricing_version_id uuid NOT NULL REFERENCES wallet_pricing_versions(id),
 code text NOT NULL, name text NOT NULL, amount_paise bigint NOT NULL CHECK(amount_paise BETWEEN 100 AND 5000000),
 credited_subunits bigint NOT NULL CHECK(credited_subunits BETWEEN 1 AND 9007199254740991),
 currency text NOT NULL DEFAULT 'INR' CHECK(currency='INR'), sort_order integer NOT NULL,
 active boolean NOT NULL DEFAULT true, UNIQUE(pricing_version_id,code)
);
CREATE TABLE ledger_accounts (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), owner_id uuid REFERENCES users(id), platform_key text,
 realm text NOT NULL CHECK(realm IN ('TEST','LIVE')),
 kind text NOT NULL CHECK(kind IN ('SPENDING','EARNINGS','CLEARING')),
 unit text NOT NULL CHECK(unit IN ('DIAMOND_SUBUNIT','INR_PAISE')),
 balance bigint NOT NULL DEFAULT 0 CHECK(abs(balance)<=9007199254740991),
 reserved bigint NOT NULL DEFAULT 0 CHECK(reserved>=0), frozen boolean NOT NULL DEFAULT false,
 revision bigint NOT NULL DEFAULT 0, created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 CHECK((owner_id IS NULL)=(platform_key IS NOT NULL)),
 CHECK(owner_id IS NOT NULL OR (balance=0 AND reserved=0)),
 CHECK(frozen OR balance>=reserved),
 CHECK((kind='SPENDING' AND unit='DIAMOND_SUBUNIT') OR (kind='EARNINGS' AND unit='INR_PAISE') OR kind='CLEARING')
);
CREATE UNIQUE INDEX ledger_owner_account ON ledger_accounts(realm,owner_id,kind,unit) WHERE owner_id IS NOT NULL;
CREATE UNIQUE INDEX ledger_platform_account ON ledger_accounts(realm,platform_key,unit) WHERE platform_key IS NOT NULL;
CREATE TABLE ledger_journals (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), operation_key text NOT NULL UNIQUE,
 realm text NOT NULL CHECK(realm IN ('TEST','LIVE')), unit text NOT NULL CHECK(unit IN ('DIAMOND_SUBUNIT','INR_PAISE')),
 source text NOT NULL, source_id text NOT NULL, pricing_version_id uuid REFERENCES wallet_pricing_versions(id),
 creation_xid xid8 NOT NULL DEFAULT pg_current_xact_id(), created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE ledger_lines (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, journal_id uuid NOT NULL REFERENCES ledger_journals(id),
 account_id uuid NOT NULL REFERENCES ledger_accounts(id), amount bigint NOT NULL CHECK(amount<>0),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX ledger_account_history ON ledger_lines(account_id,created_at DESC,id DESC);
CREATE FUNCTION wallet_account_identity() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF (NEW.owner_id,NEW.platform_key,NEW.realm,NEW.kind,NEW.unit) IS DISTINCT FROM
    (OLD.owner_id,OLD.platform_key,OLD.realm,OLD.kind,OLD.unit) THEN RAISE EXCEPTION 'IMMUTABLE_LEDGER_ACCOUNT'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER wallet_account_identity BEFORE UPDATE ON ledger_accounts FOR EACH ROW EXECUTE FUNCTION wallet_account_identity();
CREATE FUNCTION wallet_line_sealed() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE j ledger_journals; a ledger_accounts;
BEGIN
 SELECT * INTO STRICT j FROM ledger_journals WHERE id=NEW.journal_id;
 SELECT * INTO STRICT a FROM ledger_accounts WHERE id=NEW.account_id;
 IF j.creation_xid<>pg_current_xact_id() THEN RAISE EXCEPTION 'JOURNAL_ALREADY_POSTED'; END IF;
 IF j.realm<>a.realm OR j.unit<>a.unit THEN RAISE EXCEPTION 'LEDGER_UNIT_MISMATCH'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER wallet_line_sealed BEFORE INSERT ON ledger_lines FOR EACH ROW EXECUTE FUNCTION wallet_line_sealed();
CREATE FUNCTION wallet_balanced() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE target uuid;
BEGIN
 IF TG_TABLE_NAME='ledger_journals' THEN target:=NEW.id; ELSE target:=NEW.journal_id; END IF;
 IF (SELECT count(*)<2 OR COALESCE(sum(amount),0)<>0 FROM ledger_lines WHERE journal_id=target)
 THEN RAISE EXCEPTION 'UNBALANCED_JOURNAL'; END IF;
 RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER wallet_balanced_journal AFTER INSERT ON ledger_journals DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION wallet_balanced();
CREATE CONSTRAINT TRIGGER wallet_balanced_lines AFTER INSERT ON ledger_lines DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION wallet_balanced();
CREATE TABLE wallet_purchase_orders (
 id uuid PRIMARY KEY, user_id uuid NOT NULL REFERENCES users(id), pricing_version_id uuid NOT NULL REFERENCES wallet_pricing_versions(id),
 bundle_id uuid NOT NULL REFERENCES wallet_bundles(id), realm text NOT NULL DEFAULT 'TEST' CHECK(realm IN ('TEST','LIVE')),
 idempotency_key uuid NOT NULL, request_hash text NOT NULL, amount_paise bigint NOT NULL CHECK(amount_paise>0),
 credited_subunits bigint NOT NULL CHECK(credited_subunits>0), currency text NOT NULL CHECK(currency='INR'), bundle_name text NOT NULL,
 provider_order_id text UNIQUE, provider_payment_id text UNIQUE,
 state text NOT NULL DEFAULT 'CREATING' CHECK(state IN ('CREATING','PENDING','SUCCEEDED','FAILED','REVIEW')),
 create_started_at timestamptz, fulfilled_at timestamptz, reconcile_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 lease_id uuid, lease_until timestamptz, created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 UNIQUE(user_id,realm,idempotency_key)
);
CREATE INDEX wallet_pending_orders ON wallet_purchase_orders(reconcile_at) WHERE state IN ('CREATING','PENDING');
CREATE TABLE wallet_payment_attempts (
 id text PRIMARY KEY, order_id uuid NOT NULL REFERENCES wallet_purchase_orders(id), amount_paise bigint NOT NULL,
 currency text NOT NULL, status text NOT NULL, method text, created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE webhook_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), provider text NOT NULL, realm text NOT NULL DEFAULT 'TEST', event_id text NOT NULL,
 payload jsonb NOT NULL, payload_hash text NOT NULL, processed_at timestamptz, attempts integer NOT NULL DEFAULT 0,
 lease_id uuid, lease_until timestamptz, next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(), UNIQUE(provider,realm,event_id)
);
-- Generic wallet hints share the existing authenticated event transport.
ALTER TABLE chat_events ALTER COLUMN chat_id DROP NOT NULL;
CREATE TABLE outbox_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), operation_key text NOT NULL UNIQUE, recipient_id uuid REFERENCES users(id),
 type text NOT NULL, payload jsonb NOT NULL, attempts integer NOT NULL DEFAULT 0, completed_at timestamptz,
 next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(), created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE commercial_audit_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), actor_id uuid REFERENCES admins(id), action text NOT NULL,
 target_id text NOT NULL, reason text NOT NULL, payload jsonb NOT NULL DEFAULT '{}', created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE call_billing_states (
 call_id uuid PRIMARY KEY REFERENCES call_sessions(id), pricing_version_id uuid NOT NULL REFERENCES wallet_pricing_versions(id),
 realm text NOT NULL DEFAULT 'TEST', reserved_subunits bigint NOT NULL DEFAULT 0 CHECK(reserved_subunits>=0),
 charged_subunits bigint NOT NULL DEFAULT 0, host_earned_paise bigint NOT NULL DEFAULT 0,
 billable_ms bigint NOT NULL DEFAULT 0, charged_seconds bigint NOT NULL DEFAULT 0, sequence integer NOT NULL DEFAULT 0,
 mode text NOT NULL CHECK(mode IN ('voice','video')), last_observed_at timestamptz,
 caller_seen_at timestamptz,host_seen_at timestamptz, caller_ready boolean NOT NULL DEFAULT false,host_ready boolean NOT NULL DEFAULT false,
 caller_video boolean NOT NULL DEFAULT false,host_video boolean NOT NULL DEFAULT false,
 funded_until timestamptz, control_until timestamptz, settled_at timestamptz
);
CREATE TABLE call_media_intervals (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), call_id uuid NOT NULL REFERENCES call_sessions(id),
 mode text NOT NULL CHECK(mode IN ('voice','video')), started_at timestamptz NOT NULL, ended_at timestamptz,
 CHECK(ended_at IS NULL OR ended_at>=started_at)
);
CREATE UNIQUE INDEX call_one_media_interval ON call_media_intervals(call_id) WHERE ended_at IS NULL;
CREATE TABLE call_usage_charges (
 call_id uuid NOT NULL REFERENCES call_sessions(id), sequence integer NOT NULL, mode text NOT NULL,
 seconds integer NOT NULL CHECK(seconds>=0), charged_subunits bigint NOT NULL, host_earned_paise bigint NOT NULL,
 journal_id uuid REFERENCES ledger_journals(id), created_at timestamptz NOT NULL DEFAULT clock_timestamp(), PRIMARY KEY(call_id,sequence)
);
CREATE TABLE chat_daily_usage (
 realm text NOT NULL, user_id uuid NOT NULL REFERENCES users(id), ist_date date NOT NULL,
 free_used integer NOT NULL DEFAULT 0 CHECK(free_used>=0), introductions_used integer NOT NULL DEFAULT 0 CHECK(introductions_used>=0),
 PRIMARY KEY(realm,user_id,ist_date)
);
CREATE TABLE chat_message_billing (
 message_id uuid PRIMARY KEY REFERENCES chat_messages(id), pricing_version_id uuid NOT NULL REFERENCES wallet_pricing_versions(id),
 realm text NOT NULL DEFAULT 'TEST', reason text NOT NULL, charged_subunits bigint NOT NULL DEFAULT 0 CHECK(charged_subunits>=0),
 host_earned_paise bigint NOT NULL DEFAULT 0 CHECK(host_earned_paise>=0), created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
ALTER TABLE call_sessions ADD COLUMN billing_mode text NOT NULL DEFAULT 'NON_BILLABLE' CHECK(billing_mode IN ('NON_BILLABLE','PAID_TEST'));
ALTER TABLE admins ADD COLUMN finance_read boolean NOT NULL DEFAULT false, ADD COLUMN pricing_write boolean NOT NULL DEFAULT false;
INSERT INTO wallet_pricing_versions VALUES('00000000-0000-4000-8000-000000000301',1,300,300,900,120,360,5,2,10,10,true,clock_timestamp());
INSERT INTO wallet_bundles(pricing_version_id,code,name,amount_paise,credited_subunits,sort_order)
SELECT '00000000-0000-4000-8000-000000000301',lower(name),name,rupees*100,rupees*100,row_number() OVER(ORDER BY rupees)
FROM (VALUES ('Starter',62),('Mini',149),('Basic',251),('Value',405),('Popular',550),('Silver',1049),('Gold',1999),('Platinum',2651),('Premium',8000),('Elite',9999),('Royal',17999),('Ultimate',28499)) AS seed(name,rupees);
REVOKE UPDATE,DELETE,TRUNCATE ON ledger_journals,ledger_lines,commercial_audit_events,chat_message_billing,call_usage_charges FROM dilki_app;
GRANT SELECT,INSERT,UPDATE,DELETE ON wallet_pricing_versions,wallet_bundles,ledger_accounts,wallet_purchase_orders,wallet_payment_attempts,webhook_events,outbox_events,call_billing_states,call_media_intervals,chat_daily_usage TO dilki_app;
GRANT SELECT,INSERT ON ledger_journals,ledger_lines,commercial_audit_events,chat_message_billing,call_usage_charges TO dilki_app;
GRANT USAGE,SELECT ON SEQUENCE ledger_lines_id_seq TO dilki_app;
REVOKE UPDATE,DELETE,TRUNCATE ON wallet_bundles FROM dilki_app;
REVOKE DELETE,TRUNCATE ON wallet_pricing_versions FROM dilki_app;

COMMIT;
