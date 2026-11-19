#!/usr/bin/env bash
# Move the application's data between hosts as a logical dump. It works across hosts, operating systems, PostgreSQL
# major versions and providers, which a physical backup does not. Use it to move local data, to seed staging, or as the
# escape hatch if the VM is lost. Day-to-day backups and point-in-time recovery are a separate runbook,
# docs/infra/03-database-and-backups.md (not written yet), not this.
#
#   infra/scripts/db.sh dump    <target> <file>     write a dump of the application schema to <file> on this Mac
#   infra/scripts/db.sh restore <target> <file>     load <file> into a host that was just deployed (empty database)
#
# <target> is lima:NAME or ssh:HOST, as for deploy.sh. Run it from anywhere.
#
# What goes in the dump, and why: only the "public" schema, which holds the tables and data of the application.
# The roles, the schema's owner, the default privileges and the query-statistics extension are created by the stack's
# own init scripts on every host, so a restore skips them.
#
# Privileges are the part that is easy to lose. Table privileges, for example the REVOKE that makes a ledger table
# append-only, are in the dump. But the owner's default privileges would hand the app role UPDATE and DELETE on every
# restored table first, and the dump only adds to them. So a restore switches the defaults off while it runs and on
# again afterwards, and then compares a fingerprint of all privileges with the one saved next to the dump
# (<file>.acl). A difference fails the restore.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
. "$HERE/common.sh"

usage() { die "usage: infra/scripts/db.sh dump|restore <lima:NAME|ssh:HOST> <file>"; }
[ "$#" -eq 3 ] || usage
ACTION="$1"; TARGET="$2"; FILE="$3"
resolve_target "$TARGET"
remote "true" || die "cannot reach $TARGET over ssh"

CID="$(remote "'$DILKI_HOME/compose/dc' ps -q postgres")"
[ -n "$CID" ] || die "the postgres container is not running on $TARGET. Run infra/scripts/deploy.sh first"
DB="$(remote "sed -n 's/^POSTGRES_DB=//p' '$DILKI_HOME/env/stack.env' | head -1")"
DB="${DB:-dilki}"

pg() { remote "docker exec -i '$CID' psql -U postgres -d '$DB' -X -At -v ON_ERROR_STOP=1 $*"; }
# An empty answer is an error, never a match: two empty fingerprints would compare equal and hide a problem.
acl_fingerprint() {
  local out
  out="$(printf '%s\n' "$ACL_FINGERPRINT_SQL" | pg)" || die "could not read the privileges from $TARGET"
  [ -n "$out" ] || die "the privilege fingerprint came back empty on $TARGET"
  printf '%s\n' "$out"
}

case "$ACTION" in
  dump)
    [ ! -e "$FILE" ] || die "$FILE already exists. Choose another name, a dump is never overwritten"
    TMP="$FILE.partial"
    echo "==> dumping $DB (schema public) from $TARGET"
    ( umask 077; remote "docker exec '$CID' pg_dump -U postgres -Fc --no-owner -n public -d '$DB'" > "$TMP" )
    [ -s "$TMP" ] || { rm -f "$TMP"; die "the dump is empty"; }
    # a dump that cannot be listed is not a dump
    remote "docker exec -i '$CID' pg_restore -l" < "$TMP" > /dev/null || { rm -f "$TMP"; die "the dump is not readable"; }
    ACL="$(acl_fingerprint)" || { rm -f "$TMP"; exit 1; }
    ( umask 077; printf '%s\n' "$ACL" > "$FILE.acl" )
    mv "$TMP" "$FILE"
    echo "==> wrote $FILE ($(wc -c < "$FILE" | tr -d ' ') bytes) and $FILE.acl. The dump holds real data: do not commit it"
    ;;

  restore)
    [ -f "$FILE" ] || die "no such file: $FILE"
    TABLES="$(pg -c "\"select count(*) from information_schema.tables where table_schema='public'\"")"
    [ "$TABLES" = "0" ] || die "$TARGET already has $TABLES table(s) in public. Restore only into a freshly deployed host"
    echo "==> copying the dump to $TARGET"
    rsync -a -e "$RSH" "$FILE" "$HOSTSPEC:$DILKI_HOME/restore.tmp"
    echo "==> restoring into $DB, with the owner's default privileges switched off"
    rc=0
    remote "bash -s -- '$CID' '$DB' '$DILKI_HOME/restore.tmp'" <<'REMOTE' || rc=$?
set -uo pipefail
CID="$1"; DB="$2"; DUMP="$3"
# This block arrives on stdin (bash -s), so every command that could read stdin must be given /dev/null. Without it,
# psql swallows the rest of this script and the restore silently never runs.
sql() { docker exec "$CID" psql -U postgres -d "$DB" -X -q -v ON_ERROR_STOP=1 "$@" </dev/null; }
docker cp "$DUMP" "$CID:/tmp/in.dump" && rm -f "$DUMP" || exit 1
sql -c "ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public REVOKE ALL ON TABLES FROM dilki_app" \
    -c "ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public REVOKE ALL ON SEQUENCES FROM dilki_app" || exit 1
docker exec "$CID" sh -c '
  pg_restore -l /tmp/in.dump | grep -vE " SCHEMA - | ACL - SCHEMA | EXTENSION | DEFAULT ACL " > /tmp/in.list &&
  pg_restore -U postgres -d "$1" --no-owner --role=dilki_owner --exit-on-error -L /tmp/in.list /tmp/in.dump' _ "$DB" </dev/null
rc=$?
docker exec "$CID" rm -f /tmp/in.dump /tmp/in.list </dev/null
# always put the defaults back, even if the restore failed, so the host is never left without them
sql -f /docker-entrypoint-initdb.d/20-default-privileges.sql || rc=1
exit "$rc"
REMOTE
    rm_tmp() { remote "rm -f '$DILKI_HOME/restore.tmp'" || true; }
    rm_tmp
    [ "$rc" = 0 ] || die "the restore failed (the host has its default privileges back). Fix the cause, wipe the database and try again"
    pg -c "\"ANALYZE\"" > /dev/null
    AFTER="$(pg -c "\"select count(*) from information_schema.tables where table_schema='public'\"")"
    # a restore that "succeeded" but produced nothing is a failure
    [ "${AFTER:-0}" -gt 0 ] || die "the restore reported success but $TARGET has no tables in public"
    echo "==> restored. Tables now in public: $AFTER"
    if [ -f "$FILE.acl" ]; then
      WANT="$(cat "$FILE.acl")"; GOT="$(acl_fingerprint)"
      if [ "$WANT" = "$GOT" ]; then
        echo "==> privileges verified: identical to the source ($GOT)"
      else
        die "PRIVILEGES DIFFER from the source (source $WANT, here $GOT). Do not use this database for money data until this is understood"
      fi
    else
      echo "warning: no $FILE.acl next to the dump, so privileges were NOT verified" >&2
    fi
    ;;

  *) usage ;;
esac
