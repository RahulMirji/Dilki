#!/usr/bin/env bash
# Deploy the Dilki base stack (infra/stack) to a host. The same script serves the local Lima VM and the Oracle VM:
# only the target and the env name change. Run it from anywhere; it finds the stack next to itself.
#
#   infra/scripts/deploy.sh lima:dilki-dev local      the local VM
#   infra/scripts/deploy.sh ssh:oracle-dilki oracle   Oracle, through a Host entry in ~/.ssh/config
#   infra/scripts/deploy.sh urls local                print the connection strings for the api on the Mac (shows passwords)
#
# What it does, in order:
#   1. creates /opt/dilki/{compose,env,data} on the host (it never deletes data)
#   2. copies compose files and config to /opt/dilki/compose (files that left the repo are removed there)
#   3. makes sure /opt/dilki/env/stack.env exists. For "local" it creates infra/stack/env/local.env here with random
#      passwords if it is missing, then copies it. For other envs you create the file yourself and pass --push-env
#   4. runs `dc up -d --wait` on the host (dc is docker compose with the right env file and override), which
#      returns only when every service is healthy
#
# It never runs `down -v` or removes a volume or a data directory.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"   # infra/scripts
# shellcheck source=common.sh
. "$HERE/common.sh"
STACK="$(cd "$HERE/../stack" 2>/dev/null && pwd)" || die "the stack folder is missing (expected infra/stack next to infra/scripts)"
PUSH_ENV=0

make_local_env() {
  local dst="$1" line
  [ -f "$STACK/env/local.env.example" ] || die "missing infra/stack/env/local.env.example"
  ( umask 077
    while IFS= read -r line || [ -n "$line" ]; do
      while [[ "$line" == *__RANDOM__* ]]; do line="${line/__RANDOM__/$(rand_hex)}"; done
      printf '%s\n' "$line"
    done < "$STACK/env/local.env.example" > "$dst" )
}

print_urls() {
  local f="$STACK/env/$1.env"
  [ -f "$f" ] || die "no $f yet. Run: infra/scripts/deploy.sh <target> $1"
  local db app own vk
  db="$(env_get "$f" POSTGRES_DB)"; app="$(env_get "$f" DILKI_APP_PASSWORD)"
  own="$(env_get "$f" DILKI_OWNER_PASSWORD)"; vk="$(env_get "$f" VALKEY_PASSWORD)"
  echo "DATABASE_URL=postgresql://dilki_app:${app}@127.0.0.1:5432/${db}"
  echo "MIGRATE_DATABASE_URL=postgresql://dilki_owner:${own}@127.0.0.1:5432/${db}"
  echo "REDIS_URL=redis://:${vk}@127.0.0.1:6379"
}

# ---- arguments ----------------------------------------------------------------------------------------------
if [ "${1:-}" = "urls" ]; then print_urls "${2:-local}"; exit 0; fi
[ "$#" -ge 2 ] || die "usage: infra/scripts/deploy.sh <lima:NAME|ssh:HOST> <env> [--push-env]   |   infra/scripts/deploy.sh urls <env>"
TARGET="$1"; ENV_NAME="$2"; shift 2
for a in "$@"; do case "$a" in --push-env) PUSH_ENV=1 ;; *) die "unknown option: $a" ;; esac; done

resolve_target "$TARGET"

[ -f "$STACK/compose.yaml" ] || die "infra/stack/compose.yaml not found"
OVERRIDE="compose.${ENV_NAME}.yaml"
[ -f "$STACK/$OVERRIDE" ] || echo "note: no $OVERRIDE, deploying the base file only (no published ports, no memory limits)"

echo "==> target $TARGET, env $ENV_NAME, home $DILKI_HOME"
remote "true" || die "cannot reach $TARGET over ssh"

# ---- 1. directories on the host -----------------------------------------------------------------------------
remote "sudo install -d -m 755 -o \"\$(id -un)\" -g \"\$(id -gn)\" '$DILKI_HOME' '$DILKI_HOME/compose' \
  && sudo install -d -m 700 -o \"\$(id -un)\" -g \"\$(id -gn)\" '$DILKI_HOME/env' \
  && sudo install -d -m 755 -o root -g root '$DILKI_HOME/data'"
# Container entrypoints own their data directories. Reapplying root ownership while
# a container is running prevents Valkey from saving its next RDB snapshot.
for service in postgres valkey; do
  remote "if [ ! -d '$DILKI_HOME/data/$service' ]; then sudo install -d -m 755 -o root -g root '$DILKI_HOME/data/$service'; fi"
done

# ---- 2. compose files and config ----------------------------------------------------------------------------
echo "==> copying compose files and config"
chmod +x "$STACK/postgres/init/"*.sh
# Never ship what git ignores (.DS_Store, editor files, the real env files). The repository's .gitignore is the one list
# of what counts as junk. --delete-excluded also removes such a file from the host if an earlier deploy put it there.
IGNORED="$(mktemp)"
trap 'rm -f "$IGNORED"' EXIT
git -C "$STACK" ls-files --others --ignored --exclude-standard --directory | sed 's#^#/#' > "$IGNORED" \
  || die "cannot list the ignored files: is $STACK inside a git checkout?"
# env/ holds the real secrets and is sent separately in step 3, so it never goes with the config.
rsync -a --delete --delete-excluded -e "$RSH" \
  --exclude-from="$IGNORED" --exclude='env/' --exclude='.gitignore' --exclude='*.md' \
  "$STACK/" "$HOSTSPEC:$DILKI_HOME/compose/"

# ---- 3. env file --------------------------------------------------------------------------------------------
LOCAL_ENV="$STACK/env/$ENV_NAME.env"
if [ ! -f "$LOCAL_ENV" ] && [ "$ENV_NAME" = "local" ]; then
  echo "==> creating $LOCAL_ENV with random passwords (ignored by git)"
  make_local_env "$LOCAL_ENV"
fi
REMOTE_ENV_EXISTS=0
remote "test -f '$DILKI_HOME/env/stack.env'" && REMOTE_ENV_EXISTS=1
if [ "$REMOTE_ENV_EXISTS" = 0 ] || [ "$PUSH_ENV" = 1 ]; then
  [ -f "$LOCAL_ENV" ] || die "no $LOCAL_ENV to copy. Create it from infra/stack/env/local.env.example, then run again"
  echo "==> copying the env file to the host (mode 600)"
  # No --chmod: the rsync that ships with macOS does not have it. The file is made private on the host instead.
  rsync -a -e "$RSH" "$LOCAL_ENV" "$HOSTSPEC:$DILKI_HOME/env/stack.env"
  remote "chmod 600 '$DILKI_HOME/env/stack.env'"
else
  echo "==> keeping the env file already on the host (pass --push-env to replace it)"
fi

# The env file on the host must be for the environment you asked for. Otherwise the wrong override would be used.
HOST_APP_ENV="$(remote "sed -n 's/^APP_ENV=//p' '$DILKI_HOME/env/stack.env' | head -1")"
[ "$HOST_APP_ENV" = "$ENV_NAME" ] || die "the env file on the host says APP_ENV=$HOST_APP_ENV, but you deployed as '$ENV_NAME'. Use --push-env, or fix the env name"

# ---- 4. start -----------------------------------------------------------------------------------------------
echo "==> docker compose up -d --wait"
remote "'$DILKI_HOME/compose/dc' up -d --wait --remove-orphans && '$DILKI_HOME/compose/dc' ps"
echo "==> done"
