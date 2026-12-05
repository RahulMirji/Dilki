BEGIN;
-- Release only proven pre-provider rejections, never client cancellation or unknown capture.
CREATE OR REPLACE FUNCTION wallet_grant_immutable() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
 IF to_jsonb(NEW)-'bound_order_id'-'redeemed_at'-'used_discount_paise' IS DISTINCT FROM to_jsonb(OLD)-'bound_order_id'-'redeemed_at'-'used_discount_paise'
 OR (OLD.bound_order_id IS NOT NULL AND NEW.bound_order_id IS DISTINCT FROM OLD.bound_order_id AND NOT(
   NEW.bound_order_id IS NULL AND EXISTS(SELECT 1 FROM wallet_purchase_orders o WHERE o.id=OLD.bound_order_id AND o.state='FAILED' AND o.provider_order_id IS NULL)
 )) OR (OLD.redeemed_at IS NOT NULL AND NEW IS DISTINCT FROM OLD) THEN RAISE EXCEPTION 'IMMUTABLE_REWARD'; END IF; RETURN NEW; END $$;
DO $$ DECLARE r record; BEGIN FOR r IN SELECT rolname FROM pg_roles WHERE rolname ~ '^dilki_admin(_[a-z0-9_]+)?$' LOOP
 EXECUTE format('GRANT SELECT ON wallet_promotion_campaigns,wallet_promotion_grants,wallet_spin_attempts,wallet_recharge_quotes TO %I',r.rolname);
 EXECUTE format('GRANT INSERT ON wallet_promotion_campaigns TO %I',r.rolname);
 EXECUTE format('GRANT UPDATE(active,paused) ON wallet_promotion_campaigns TO %I',r.rolname);
END LOOP; END $$;
COMMIT;
