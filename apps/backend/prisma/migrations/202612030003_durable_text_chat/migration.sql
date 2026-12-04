-- Additive local/test text chat. Availability leases never participate in message admission.
CREATE TABLE chat_threads (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id),
  host_id uuid NOT NULL REFERENCES users(id),
  state text NOT NULL DEFAULT 'NEW' CHECK (state IN ('NEW','PENDING','ACCEPTED','DECLINED','EXPIRED')),
  request_expires_at timestamptz(3),
  next_seq bigint NOT NULL DEFAULT 0,
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  updated_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE(user_id,host_id), CHECK(user_id <> host_id)
);
CREATE TABLE chat_participants (
  chat_id uuid NOT NULL REFERENCES chat_threads(id),
  user_id uuid NOT NULL REFERENCES users(id),
  read_seq bigint NOT NULL DEFAULT 0,
  delivered_seq bigint NOT NULL DEFAULT 0,
  cleared_seq bigint NOT NULL DEFAULT 0,
  hidden boolean NOT NULL DEFAULT false,
  muted_always boolean NOT NULL DEFAULT false,
  mute_until timestamptz(3),
  PRIMARY KEY(chat_id,user_id)
);
CREATE TABLE chat_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  chat_id uuid NOT NULL REFERENCES chat_threads(id),
  sender_id uuid NOT NULL REFERENCES users(id),
  client_msg_id uuid NOT NULL,
  seq bigint NOT NULL,
  text text NOT NULL CHECK(char_length(text) BETWEEN 1 AND 2000),
  masked boolean NOT NULL DEFAULT false,
  request_hash char(64) NOT NULL,
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE(chat_id,seq), UNIQUE(sender_id,client_msg_id),
  FOREIGN KEY(chat_id,sender_id) REFERENCES chat_participants(chat_id,user_id)
);
CREATE INDEX chat_messages_sender_time ON chat_messages(sender_id,created_at);
CREATE INDEX chat_participants_user ON chat_participants(user_id,chat_id);
CREATE INDEX chat_threads_requests ON chat_threads(host_id,request_expires_at) WHERE state='PENDING';
-- Persist hints with the message transaction. Reconnect always reconciles canonical REST state.
CREATE TABLE chat_events (
  id bigserial PRIMARY KEY,
  recipient_id uuid NOT NULL REFERENCES users(id),
  chat_id uuid NOT NULL REFERENCES chat_threads(id),
  type text NOT NULL,
  payload jsonb NOT NULL,
  created_at timestamptz(3) NOT NULL DEFAULT now()
);
CREATE INDEX chat_events_recipient ON chat_events(recipient_id,id);
GRANT USAGE,SELECT ON SEQUENCE chat_events_id_seq TO dilki_app;
CREATE TABLE chat_push_deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  message_id uuid NOT NULL REFERENCES chat_messages(id),
  recipient_id uuid NOT NULL REFERENCES users(id),
  device_id uuid NOT NULL REFERENCES devices(id),
  session_id uuid NOT NULL REFERENCES sessions(id),
  kind text NOT NULL CHECK(kind IN ('chat_messages','chat_requests')),
  state text NOT NULL DEFAULT 'PENDING' CHECK(state IN ('PENDING','SENT','SKIPPED','FAILED')),
  attempts integer NOT NULL DEFAULT 0,
  available_at timestamptz(3) NOT NULL DEFAULT now(),
  lease_until timestamptz(3),
  claim_id uuid,
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE(message_id,device_id)
);
CREATE INDEX chat_push_pending ON chat_push_deliveries(available_at) WHERE state='PENDING';

ALTER TABLE user_reports DROP CONSTRAINT user_reports_context_kind_check;
ALTER TABLE user_reports ADD CONSTRAINT user_reports_context_kind_check CHECK(context_kind IN ('PROFILE','CALL','CHAT'));
