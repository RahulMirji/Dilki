-- Explicit runtime privileges also cover installations without owner default grants.
GRANT SELECT, INSERT, UPDATE, DELETE ON
  chat_threads, chat_participants, chat_messages, chat_events, chat_push_deliveries
  TO dilki_app;
