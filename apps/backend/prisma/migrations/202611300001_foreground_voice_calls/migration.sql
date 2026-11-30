-- Additive expansion. Application rollback may retain these tables; no existing rows change.
BEGIN;
CREATE TABLE call_sessions (
  id uuid PRIMARY KEY,
  caller_id uuid NOT NULL REFERENCES users(id),
  host_id uuid NOT NULL REFERENCES users(id),
  -- Keep session identifiers as evidence without preventing normal expired-session purges.
  caller_session_id uuid NOT NULL,
  host_session_id uuid NOT NULL,
  caller_device_id uuid NOT NULL,
  host_device_id uuid NOT NULL,
  idempotency_key uuid NOT NULL,
  state text NOT NULL DEFAULT 'RINGING' CHECK (state IN ('RINGING','CONNECTING','ACTIVE','ENDED')),
  version integer NOT NULL DEFAULT 1 CHECK (version>0),
  room_name text NOT NULL UNIQUE,
  room_ready boolean NOT NULL DEFAULT false,
  prepare_lease_id uuid,
  prepare_lease_until timestamptz(3),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  ring_expires_at timestamptz(3) NOT NULL,
  connect_expires_at timestamptz(3),
  connected_at timestamptz(3),
  disconnected_at timestamptz(3),
  ended_at timestamptz(3),
  end_reason text,
  cleanup_until timestamptz(3),
  cleanup_pending boolean NOT NULL DEFAULT false,
  reconcile_at timestamptz(3) NOT NULL DEFAULT now(),
  lease_id uuid,
  lease_until timestamptz(3),
  CONSTRAINT call_distinct_participants CHECK (caller_id<>host_id),
  CONSTRAINT call_terminal_state CHECK ((state='ENDED')=(ended_at IS NOT NULL AND end_reason IS NOT NULL)),
  UNIQUE (caller_id,caller_device_id,idempotency_key)
);
CREATE INDEX call_sessions_reconcile ON call_sessions(state,reconcile_at);
CREATE TABLE call_participants (
  user_id uuid PRIMARY KEY REFERENCES users(id),
  call_id uuid NOT NULL REFERENCES call_sessions(id)
);
CREATE INDEX call_participants_call ON call_participants(call_id);
GRANT SELECT,INSERT,UPDATE,DELETE ON call_sessions,call_participants TO dilki_app;
COMMIT;
