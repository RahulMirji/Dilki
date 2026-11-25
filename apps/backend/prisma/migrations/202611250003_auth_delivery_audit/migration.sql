CREATE TABLE auth_events (
  id uuid PRIMARY KEY,
  type text NOT NULL,
  phone_hash char(64),
  user_id uuid,
  device_id uuid,
  ip_hash char(64),
  result text NOT NULL,
  provider_message_id text,
  created_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE INDEX auth_events_created_at_idx ON auth_events(created_at);

CREATE TABLE sms_deliveries (
  id uuid PRIMARY KEY,
  provider text NOT NULL,
  provider_message_id text,
  phone_hash char(64) NOT NULL,
  purpose text NOT NULL DEFAULT 'LOGIN',
  status text NOT NULL CHECK (status IN ('SENT','REJECTED','UNKNOWN','DELIVERED','FAILED')),
  sent_at timestamptz(3) NOT NULL DEFAULT now(),
  delivered_at timestamptz(3),
  error text
);
CREATE INDEX sms_deliveries_sent_at_idx ON sms_deliveries(sent_at);
CREATE UNIQUE INDEX sms_deliveries_provider_message ON sms_deliveries(provider, provider_message_id)
  WHERE provider_message_id IS NOT NULL;
-- Authentication evidence is append-only for the running application role.
REVOKE UPDATE, DELETE ON auth_events FROM dilki_app;
