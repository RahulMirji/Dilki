#!/usr/bin/env bash
# Runs once, on an empty data directory (the postgres image runs init scripts only then).
# Creates the roles, locks the database down and sets per-role limits. Passwords come from the env file.
#
# Three roles, so a leaked application password cannot change the schema or read server settings:
#   postgres      superuser. Reachable only through "docker exec" (pg_hba.conf rejects it over the network)
#   dilki_owner   owns the database and the schema. Runs migrations. Not used by the running api or worker
#   dilki_app     what the api and worker connect as. Reads and writes rows, cannot change the schema
set -euo pipefail

# "prisma migrate dev" creates a shadow database, so the owner role needs CREATEDB, but only on a developer's machine.
# DILKI_OWNER_CREATEDB=true is set in the local env file only. Any other host gets a migration role that cannot
# create databases. The value is one of two fixed words, never text from outside, so it is safe to put in the SQL.
case "${DILKI_OWNER_CREATEDB:-false}" in
  true) owner_createdb=CREATEDB ;;
  false) owner_createdb=NOCREATEDB ;;
  *) echo "DILKI_OWNER_CREATEDB must be true or false, not '${DILKI_OWNER_CREATEDB}'" >&2; exit 1 ;;
esac

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  -v dbname="$POSTGRES_DB" -v owner_pw="$DILKI_OWNER_PASSWORD" -v app_pw="$DILKI_APP_PASSWORD" \
  -v owner_createdb="$owner_createdb" <<'EOSQL'

-- Roles. The app role gets nothing extra.
CREATE ROLE dilki_owner LOGIN :owner_createdb PASSWORD :'owner_pw';
CREATE ROLE dilki_app   LOGIN PASSWORD :'app_pw';

-- The database
ALTER DATABASE :"dbname" OWNER TO dilki_owner;
ALTER DATABASE :"dbname" SET timezone TO 'UTC';
REVOKE ALL ON DATABASE :"dbname" FROM PUBLIC;
GRANT CONNECT ON DATABASE :"dbname" TO dilki_owner, dilki_app;

-- The public schema: only the owner may create objects in it
REVOKE ALL ON SCHEMA public FROM PUBLIC;
ALTER SCHEMA public OWNER TO dilki_owner;
GRANT USAGE ON SCHEMA public TO dilki_app;

-- What the app role may do with tables the owner creates later is in 20-default-privileges.sql.

-- Limits that stop a runaway query or a forgotten transaction from taking the database down
ALTER ROLE dilki_app   SET statement_timeout = '30s';
ALTER ROLE dilki_app   SET lock_timeout = '10s';
ALTER ROLE dilki_app   SET idle_in_transaction_session_timeout = '60s';
ALTER ROLE dilki_owner SET lock_timeout = '5s';    -- a migration that waits longer for a lock fails instead of blocking traffic
ALTER ROLE dilki_owner SET idle_in_transaction_session_timeout = '5min';

-- Query statistics, in their own schema so they never show up in application migrations or schema comparisons
CREATE SCHEMA ops;
CREATE EXTENSION pg_stat_statements WITH SCHEMA ops;
GRANT USAGE ON SCHEMA ops TO pg_monitor;
GRANT pg_monitor TO dilki_owner;

EOSQL
