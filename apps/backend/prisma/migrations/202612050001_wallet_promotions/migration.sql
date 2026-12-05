BEGIN;
CREATE TABLE wallet_promotion_campaigns (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), campaign_key text NOT NULL, version integer NOT NULL CHECK(version>0),
 realm text NOT NULL DEFAULT 'TEST' CHECK(realm='TEST'), kind text NOT NULL CHECK(kind IN('SPIN','WELCOME')),
 percent integer NOT NULL CHECK(percent BETWEEN 1 AND 99), segments jsonb NOT NULL DEFAULT '[]',
 min_paise bigint NOT NULL CHECK(min_paise>=100), max_discount_paise bigint NOT NULL CHECK(max_discount_paise>0),
 daily_budget_paise bigint NOT NULL CHECK(daily_budget_paise>=max_discount_paise), ttl_hours integer NOT NULL CHECK(ttl_hours BETWEEN 1 AND 168),
 bundle_codes text[] NOT NULL, starts_at timestamptz NOT NULL DEFAULT clock_timestamp(), ends_at timestamptz,
 active boolean NOT NULL DEFAULT true, paused boolean NOT NULL DEFAULT false, created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 UNIQUE(campaign_key,version), CHECK(ends_at IS NULL OR ends_at>starts_at)
);
CREATE UNIQUE INDEX wallet_one_campaign_kind ON wallet_promotion_campaigns(realm,kind) WHERE active;
CREATE FUNCTION wallet_campaign_immutable() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
 IF to_jsonb(NEW)-'active'-'paused' IS DISTINCT FROM to_jsonb(OLD)-'active'-'paused' THEN RAISE EXCEPTION 'IMMUTABLE_PROMOTION'; END IF; RETURN NEW; END $$;
CREATE TRIGGER wallet_campaign_immutable BEFORE UPDATE ON wallet_promotion_campaigns FOR EACH ROW EXECUTE FUNCTION wallet_campaign_immutable();
CREATE TABLE wallet_promotion_grants (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id), realm text NOT NULL DEFAULT 'TEST' CHECK(realm='TEST'),
 campaign_id uuid NOT NULL REFERENCES wallet_promotion_campaigns(id), source_key text NOT NULL,
 percent integer NOT NULL CHECK(percent BETWEEN 1 AND 99), reserved_paise bigint NOT NULL CHECK(reserved_paise>0),
 issued_on date NOT NULL DEFAULT ((clock_timestamp() AT TIME ZONE 'Asia/Kolkata')::date),
 expires_at timestamptz NOT NULL, bound_order_id uuid UNIQUE REFERENCES wallet_purchase_orders(id),
 redeemed_at timestamptz, used_discount_paise bigint CHECK(used_discount_paise BETWEEN 1 AND reserved_paise),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(), UNIQUE(user_id,realm,source_key),
 CHECK((redeemed_at IS NULL)=(used_discount_paise IS NULL)), CHECK(redeemed_at IS NULL OR bound_order_id IS NOT NULL)
);
CREATE FUNCTION wallet_grant_immutable() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
 IF to_jsonb(NEW)-'bound_order_id'-'redeemed_at'-'used_discount_paise' IS DISTINCT FROM to_jsonb(OLD)-'bound_order_id'-'redeemed_at'-'used_discount_paise'
 OR (OLD.bound_order_id IS NOT NULL AND NEW.bound_order_id IS DISTINCT FROM OLD.bound_order_id)
 OR (OLD.redeemed_at IS NOT NULL AND NEW IS DISTINCT FROM OLD) THEN RAISE EXCEPTION 'IMMUTABLE_REWARD'; END IF; RETURN NEW; END $$;
CREATE TRIGGER wallet_grant_immutable BEFORE UPDATE ON wallet_promotion_grants FOR EACH ROW EXECUTE FUNCTION wallet_grant_immutable();
CREATE TABLE wallet_spin_attempts (
 id uuid PRIMARY KEY, user_id uuid NOT NULL REFERENCES users(id), realm text NOT NULL DEFAULT 'TEST' CHECK(realm='TEST'),
 campaign_id uuid NOT NULL REFERENCES wallet_promotion_campaigns(id), india_date date NOT NULL,
 idempotency_key uuid NOT NULL, segment_id text NOT NULL, grant_id uuid NOT NULL UNIQUE REFERENCES wallet_promotion_grants(id),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(), UNIQUE(user_id,realm,india_date), UNIQUE(user_id,realm,idempotency_key)
);
CREATE TABLE wallet_recharge_quotes (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id), realm text NOT NULL DEFAULT 'TEST' CHECK(realm='TEST'),
 bundle_id uuid NOT NULL REFERENCES wallet_bundles(id), pricing_version_id uuid NOT NULL REFERENCES wallet_pricing_versions(id),
 campaign_id uuid REFERENCES wallet_promotion_campaigns(id), grant_id uuid REFERENCES wallet_promotion_grants(id),
 list_paise bigint NOT NULL CHECK(list_paise>=100), discount_paise bigint NOT NULL CHECK(discount_paise>=0),
 payable_paise bigint NOT NULL CHECK(payable_paise>=100), credited_subunits bigint NOT NULL CHECK(credited_subunits>0),
 expires_at timestamptz NOT NULL DEFAULT (clock_timestamp()+interval '5 minutes'), created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 CHECK(list_paise-discount_paise=payable_paise), CHECK((campaign_id IS NULL)=(discount_paise=0))
);
ALTER TABLE wallet_purchase_orders ADD COLUMN quote_id uuid UNIQUE REFERENCES wallet_recharge_quotes(id),
 ADD COLUMN promotion_grant_id uuid UNIQUE REFERENCES wallet_promotion_grants(id),
 ADD COLUMN list_amount_paise bigint, ADD COLUMN discount_amount_paise bigint NOT NULL DEFAULT 0 CHECK(discount_amount_paise>=0),
 ADD CHECK(list_amount_paise IS NULL OR list_amount_paise-discount_amount_paise=amount_paise);
CREATE INDEX wallet_rewards_owner ON wallet_promotion_grants(user_id,realm,expires_at);
CREATE INDEX wallet_rewards_budget ON wallet_promotion_grants(campaign_id,issued_on);
INSERT INTO wallet_promotion_campaigns(campaign_key,version,kind,percent,segments,min_paise,max_discount_paise,daily_budget_paise,ttl_hours,bundle_codes)
 SELECT kind,1,kind,5,CASE WHEN kind='SPIN' THEN '[2,3,4,5,7,10]'::jsonb ELSE '[]'::jsonb END,6200,2000,100000,24,
 ARRAY(SELECT code FROM wallet_bundles WHERE active ORDER BY sort_order) FROM (VALUES('SPIN'),('WELCOME')) seed(kind);
GRANT SELECT ON wallet_promotion_campaigns TO dilki_app;
GRANT SELECT,INSERT,UPDATE ON wallet_promotion_grants TO dilki_app;
GRANT SELECT,INSERT ON wallet_spin_attempts,wallet_recharge_quotes TO dilki_app;
REVOKE DELETE,TRUNCATE ON wallet_promotion_campaigns,wallet_promotion_grants,wallet_spin_attempts,wallet_recharge_quotes FROM dilki_app;
REVOKE INSERT,UPDATE ON wallet_promotion_campaigns FROM dilki_app;
REVOKE UPDATE ON wallet_spin_attempts,wallet_recharge_quotes FROM dilki_app;
COMMIT;
