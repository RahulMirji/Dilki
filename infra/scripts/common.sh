#!/usr/bin/env bash
# Shared by deploy.sh and db.sh. Source it, do not run it.
#
# resolve_target <lima:NAME|ssh:HOST> sets:
#   SSH        the ssh command as an array, for running things on the host
#   RSH        the same as a string, for rsync -e
#   HOSTSPEC   the host as ssh and rsync name it
# and defines remote(), which runs a command on the host.

DILKI_HOME="${DILKI_HOME:-/opt/dilki}"

die() { echo "error: $*" >&2; exit 1; }

# 48 hex characters from the system random source. Safe in a connection URL and in SQL, no quoting needed.
rand_hex() { dd if=/dev/urandom bs=24 count=1 2>/dev/null | od -An -tx1 | tr -d ' \n'; }

# read one value from an env file without sourcing it
env_get() { sed -n "s/^$2=//p" "$1" | head -1; }

# shellcheck disable=SC2034  # SSH, RSH and HOSTSPEC are read by the scripts that source this file
resolve_target() {
  case "$1" in
    lima:*)
      local name="${1#lima:}" cfg
      cfg="$HOME/.lima/$name/ssh.config"
      [ -f "$cfg" ] || die "no Lima instance '$name' (looked for $cfg). Is it created? See docs/infra/01-local-vm.md"
      SSH=(ssh -F "$cfg" "lima-$name")
      RSH="ssh -F $cfg"
      HOSTSPEC="lima-$name"
      ;;
    ssh:*)
      HOSTSPEC="${1#ssh:}"
      SSH=(ssh "$HOSTSPEC")
      RSH="ssh"
      ;;
    *) die "target must start with lima: or ssh:" ;;
  esac
}

remote() { "${SSH[@]}" "$@"; }

# A fingerprint of who may do what to every table and sequence in the public schema. db.sh stores it next to a dump
# and compares it after a restore, because a privilege that is lost in a move (the append-only ledger, for example)
# produces no error. An object with no explicit ACL counts as "owner only", the way PostgreSQL treats it.
# shellcheck disable=SC2034  # read by db.sh, which sources this file
ACL_FINGERPRINT_SQL="
select md5(coalesce(string_agg(x, ',' order by x), '')) from (
  select c.relkind::text || ':' || c.relname::text || ':' ||
         case a.grantee when 0 then 'PUBLIC' else pg_get_userbyid(a.grantee)::text end || ':' || a.privilege_type as x
  from pg_class c
  cross join lateral aclexplode(coalesce(c.relacl,
        acldefault(case when c.relkind = 'S' then 's'::\"char\" else 'r'::\"char\" end, c.relowner))) a
  where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'S', 'v', 'm')
) s;"
