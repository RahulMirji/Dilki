BEGIN;
ALTER TABLE wallet_purchase_orders
  ADD COLUMN reconcile_attempts integer NOT NULL DEFAULT 0 CHECK(reconcile_attempts>=0),
  ADD COLUMN review_reason text,
  ALTER COLUMN reconcile_at SET DEFAULT (clock_timestamp()+interval '15 seconds');

-- Runtime executes collections and settlement; it never publishes commercial terms
-- or deletes financial evidence. Existing dedicated admin logins need these grants
-- during deployment, without a separate account-maintenance command.
REVOKE INSERT,UPDATE,DELETE,TRUNCATE ON wallet_pricing_versions,wallet_bundles,commercial_audit_events FROM dilki_app;
REVOKE DELETE,TRUNCATE ON ledger_accounts,wallet_purchase_orders,wallet_payment_attempts,webhook_events,
  call_billing_states,call_media_intervals,chat_daily_usage FROM dilki_app;
DO $$ DECLARE r record; BEGIN
 FOR r IN SELECT rolname FROM pg_roles WHERE rolname ~ '^dilki_admin(_[a-z0-9_]+)?$' LOOP
  EXECUTE format('GRANT SELECT ON wallet_pricing_versions,wallet_bundles,wallet_purchase_orders,wallet_payment_attempts,ledger_accounts,ledger_journals,ledger_lines,commercial_audit_events TO %I',r.rolname);
  EXECUTE format('GRANT INSERT ON wallet_pricing_versions,wallet_bundles,commercial_audit_events TO %I',r.rolname);
  EXECUTE format('GRANT UPDATE(active) ON wallet_pricing_versions TO %I',r.rolname);
 END LOOP;
END $$;
COMMIT;
