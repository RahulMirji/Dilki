-- Delivery attempts are ephemeral and cannot authenticate after their owning session is purged.
-- Keep durable conversations/messages and live sessions untouched. Existing readers and workers
-- already tolerate missing delivery rows and fence completion by claim_id.
ALTER TABLE chat_push_deliveries
  DROP CONSTRAINT chat_push_deliveries_session_id_fkey,
  ADD CONSTRAINT chat_push_deliveries_session_id_fkey
    FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE;
