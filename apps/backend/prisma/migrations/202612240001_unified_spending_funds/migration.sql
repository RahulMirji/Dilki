BEGIN;
-- The owner replaced fund-age tariffs with published prices for new services.
-- Preserve aggregate balances, holds, orders and every historical ledger line.
LOCK TABLE ledger_accounts IN SHARE ROW EXCLUSIVE MODE;
INSERT INTO commercial_audit_events(action,target_id,reason,payload)
SELECT 'SPENDING_FUNDS_UNIFIED',id::text,
 'Owner policy: new services use published pricing; existing calls keep their snapshot',
 jsonb_build_object('balance_subunits',balance::text,'reserved_subunits',reserved::text,
   'previous_legacy_balance_subunits',legacy_balance::text,
   'previous_legacy_reserved_subunits',legacy_reserved::text,
   'previous_legacy_pricing_version',legacy_pricing_version_id)
FROM ledger_accounts WHERE kind='SPENDING' AND
 (legacy_balance<>0 OR legacy_reserved<>0 OR legacy_pricing_version_id IS NOT NULL);
UPDATE ledger_accounts SET legacy_balance=0,legacy_reserved=0,
 legacy_pricing_version_id=NULL,revision=revision+1
WHERE kind='SPENDING' AND
 (legacy_balance<>0 OR legacy_reserved<>0 OR legacy_pricing_version_id IS NOT NULL);
COMMIT;
