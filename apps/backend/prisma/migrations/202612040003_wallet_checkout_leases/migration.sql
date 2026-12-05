-- Checkout admission expires independently of the recoverable payment order.
-- Existing abandoned sessions age out without deleting evidence or denying a late capture.
ALTER TABLE wallet_purchase_orders ADD COLUMN checkout_expires_at timestamptz;
UPDATE wallet_purchase_orders SET checkout_expires_at=created_at+interval '30 minutes';
ALTER TABLE wallet_purchase_orders ALTER COLUMN checkout_expires_at SET NOT NULL;
ALTER TABLE wallet_purchase_orders ALTER COLUMN checkout_expires_at SET DEFAULT (clock_timestamp()+interval '30 minutes');
CREATE INDEX wallet_user_checkout_sessions ON wallet_purchase_orders(user_id,realm,checkout_expires_at)
  WHERE state IN ('CREATING','PENDING');
