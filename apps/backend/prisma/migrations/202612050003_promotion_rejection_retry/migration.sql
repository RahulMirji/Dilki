BEGIN;
-- Keep rejected attempts in audit history while allowing a safely released grant
-- to bind again. A known provider identity always retains exclusivity because a
-- capture may still arrive after the app reports cancellation or failure.
ALTER TABLE wallet_purchase_orders
  DROP CONSTRAINT wallet_purchase_orders_promotion_grant_id_key;
CREATE UNIQUE INDEX wallet_purchase_orders_live_promotion_grant_key
  ON wallet_purchase_orders(promotion_grant_id)
  WHERE state <> 'FAILED' OR provider_order_id IS NOT NULL;
COMMIT;
