BEGIN;
ALTER TABLE wallet_pricing_versions
 ADD COLUMN billing_policy text NOT NULL DEFAULT 'LEGACY_SECONDS' CHECK(billing_policy IN('LEGACY_SECONDS','WHOLE_DIAMOND_SECONDS')),
 ADD COLUMN messages_per_block integer NOT NULL DEFAULT 1 CHECK(messages_per_block BETWEEN 1 AND 100);
ALTER TABLE wallet_pricing_versions ADD CONSTRAINT wallet_chat_policy_units CHECK(billing_policy<>'LEGACY_SECONDS' OR messages_per_block=1);
ALTER TABLE ledger_accounts
 ADD COLUMN legacy_balance bigint NOT NULL DEFAULT 0 CHECK(legacy_balance>=0),
 ADD COLUMN legacy_reserved bigint NOT NULL DEFAULT 0 CHECK(legacy_reserved>=0),
 ADD COLUMN legacy_pricing_version_id uuid REFERENCES wallet_pricing_versions(id);
UPDATE ledger_accounts SET legacy_balance=balance,legacy_reserved=reserved,
 legacy_pricing_version_id=(SELECT id FROM wallet_pricing_versions WHERE active)
 WHERE kind='SPENDING';
ALTER TABLE ledger_accounts ADD CONSTRAINT wallet_funding_partitions CHECK(
 legacy_reserved<=legacy_balance AND legacy_reserved<=reserved AND
 (kind<>'SPENDING' OR (legacy_balance<=balance AND balance-legacy_balance>=reserved-legacy_reserved)));
ALTER TABLE call_billing_states ADD COLUMN customer_accrual_numerator bigint NOT NULL DEFAULT 0 CHECK(customer_accrual_numerator>=0);
CREATE TABLE chat_paid_blocks (
 id uuid PRIMARY KEY,chat_id uuid NOT NULL REFERENCES chat_threads(id),user_id uuid NOT NULL REFERENCES users(id),host_id uuid NOT NULL REFERENCES users(id),
 pricing_version_id uuid NOT NULL REFERENCES wallet_pricing_versions(id),sent integer NOT NULL DEFAULT 0 CHECK(sent>=0),
 delivered integer NOT NULL DEFAULT 0 CHECK(delivered>=0 AND delivered<=sent),
 reserved_subunits bigint NOT NULL CHECK(reserved_subunits>0),settled_at timestamptz,
 created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX chat_block_open ON chat_paid_blocks(chat_id,created_at) WHERE settled_at IS NULL;
CREATE TABLE chat_paid_block_messages (
 message_id uuid PRIMARY KEY REFERENCES chat_messages(id),block_id uuid NOT NULL REFERENCES chat_paid_blocks(id),
 delivered_at timestamptz
);
CREATE INDEX chat_block_members ON chat_paid_block_messages(block_id);
CREATE TABLE chat_delivery_earnings (
 message_id uuid PRIMARY KEY REFERENCES chat_messages(id),host_id uuid NOT NULL REFERENCES users(id),
 pricing_version_id uuid NOT NULL REFERENCES wallet_pricing_versions(id),amount_paise bigint NOT NULL CHECK(amount_paise>=0),
 posted_at timestamptz
);
GRANT SELECT,INSERT,UPDATE ON chat_paid_blocks,chat_paid_block_messages,chat_delivery_earnings TO dilki_app;
COMMIT;
