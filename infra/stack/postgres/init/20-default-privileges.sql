-- What the app role may do with objects that the owner creates later (every migration).
--
-- Kept in its own file because db.sh runs it again after a restore. Append-only tables, such as the ledger, REVOKE
-- UPDATE and DELETE again in their own migration. A restore recreates those explicit grants from the dump, so the
-- defaults are switched off while it runs and switched back on afterwards (see db.sh).
--
-- Safe to run more than once.
ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO dilki_app;
ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public
  GRANT USAGE, SELECT ON SEQUENCES TO dilki_app;
