-- Fresh-call abuse checks run under the existing caller lock.
CREATE INDEX call_caller_attempts ON call_sessions(caller_id,created_at DESC);

-- Pending requests use a stable, bounded keyset page.
CREATE INDEX chat_host_request_page ON chat_threads(host_id,updated_at DESC,id DESC)
  WHERE state='PENDING';
