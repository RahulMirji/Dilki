-- Additive indexes preserve existing reads, writes, and verification data.
CREATE INDEX host_verifications_queue ON host_verifications(status,submitted_at,id);
CREATE INDEX host_verifications_decisions ON host_verifications(status,decided_at);
-- Rollback: DROP INDEX host_verifications_queue; DROP INDEX host_verifications_decisions;
