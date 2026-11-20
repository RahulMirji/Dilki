# Dilki: base stack (PostgreSQL and Valkey)

| Field | Value |
|---|---|
| Status | v0.1, 19 Nov 2026. **Run on the local VM**: every command below was executed and checked, including a VM reboot, a password rotation, a full database reset and a move to a second blank host. The scripts were then moved from `docs/infra/stack` to `infra/scripts` and `infra/stack`, and these were run again from the new paths: two deploys, `urls`, a dump, a restore with the privilege check, and a password change with `--push-env`. The second blank host, the reboot and the database reset were not repeated after the move. Not yet run on Oracle |
| Purpose | Start PostgreSQL 18 and Valkey 8 on any host with one command, the same way on the local VM and on Oracle, and move data between hosts |
| Needs | The VM from [`01-local-vm.md`](./01-local-vm.md). The reasons for every choice are in [`backend-and-portability.md`](../architecture/backend-and-portability.md) |
| Files | [`infra/stack/`](../../infra/stack/): `compose.yaml`, `compose.local.yaml`, `env/`, `postgres/`, `valkey/`, `dc`. Scripts in [`infra/scripts/`](../../infra/scripts/): `deploy.sh`, `db.sh`, `common.sh` |

---

## 1. What you get

| Service | Image | Inside the Compose network | On your Mac (local VM only) |
|---|---|---|---|
| PostgreSQL 18.7 | `postgres:18.7-trixie` | `postgres:5432` | `127.0.0.1:5432` |
| Valkey 8.1.12 | `valkey/valkey:8.1.12-trixie` | `valkey:6379` | `127.0.0.1:6379` |

- **Roles.** `postgres` (superuser, only through `docker exec`), `dilki_owner` (runs migrations; it can create databases only when `DILKI_OWNER_CREATEDB=true`, which is set in the local env file for Prisma's shadow database and is off everywhere else), `dilki_app` (what the api and worker use: reads and writes rows, cannot change the schema).
- **Database** `dilki`, encoding UTF8, built-in `C.UTF-8` collation, checksums on, UTC.
- **Data** is under `/opt/dilki/data/postgres` and `/opt/dilki/data/valkey` on the host. The files that start the stack are in `/opt/dilki/compose`, the env file is `/opt/dilki/env/stack.env` (mode 600).
- **Idle cost** on the local VM: PostgreSQL 60 MB, Valkey 19 MB. The whole VM uses about 440 MB of its 2.9 GB.

## 2. Start it

From the repository root, with the VM running (`limactl list`):

```bash
infra/scripts/deploy.sh lima:dilki-dev local
```

The first run creates `infra/stack/env/local.env` with random passwords (ignored by git), copies everything to the VM, pulls the images (about 700 MB, once) and starts the services. It sends only what git does not ignore, so a `.DS_Store` or an editor file never reaches the host. It returns only when both report healthy. A repeat run changes nothing (it prints `Running`, not `Recreate`).

Connection strings for the api on your Mac (this prints the passwords, so do not paste it anywhere):

```bash
infra/scripts/deploy.sh urls local
# DATABASE_URL=postgresql://dilki_app:...@127.0.0.1:5432/dilki
# MIGRATE_DATABASE_URL=postgresql://dilki_owner:...@127.0.0.1:5432/dilki
# REDIS_URL=redis://:...@127.0.0.1:6379
```

`DATABASE_URL` is for the running api and worker. `MIGRATE_DATABASE_URL` is for the migration command only. Put them in `apps/backend/.env.local` (ignored by git), never in a file that is committed.

Check from the Mac:

```bash
eval "$(infra/scripts/deploy.sh urls local | sed 's/^/export /')"
psql "$DATABASE_URL" -c "select current_user, version()"
```

Valkey has no client on the Mac, so test it with plain protocol bytes (the password is in `infra/stack/env/local.env`):

```bash
printf 'AUTH <password>\r\nPING\r\n' | nc -w 2 127.0.0.1 6379     # +OK +PONG
```

## 3. Day to day

Use `dc` on the host. It is `docker compose` with the right env file, the right override and the config hashes. **Plain `docker compose` on the host would recreate both containers**, because it does not know the hashes (tested).

```bash
limactl shell dilki-dev -- /opt/dilki/compose/dc ps
limactl shell dilki-dev -- /opt/dilki/compose/dc logs --tail 50 postgres
limactl shell dilki-dev -- /opt/dilki/compose/dc exec -T postgres psql -U postgres -d dilki
```

The superuser logs in only this way, from inside the container (`pg_hba.conf` rejects it over the network).

- **Change a config file** (in `infra/stack/`: `postgres/postgresql.conf`, `postgres/pg_hba.conf`, `valkey/valkey.conf`) and run `infra/scripts/deploy.sh` again. It recreates only the service whose config changed (tested: editing `valkey.conf` left PostgreSQL's start time unchanged).
- **Change a size** (`PG_SHARED_BUFFERS`, `VALKEY_MAXMEMORY`) in the env file, then `infra/scripts/deploy.sh lima:dilki-dev local --push-env`.
- **Query statistics:** as `dilki_owner`, `select * from ops.pg_stat_statements order by total_exec_time desc limit 10`.
- **Reboot the VM** (`limactl restart dilki-dev`): both services come back by themselves, with their data. Tested.

## 4. Reset the local database

Throws away all local data. For the local VM only.

```bash
limactl shell dilki-dev -- /opt/dilki/compose/dc down
limactl shell dilki-dev -- sudo rm -rf /opt/dilki/data/postgres
infra/scripts/deploy.sh lima:dilki-dev local
```

The init scripts run again on the empty directory and create the roles with the passwords already in `infra/stack/env/local.env`. Tested. To clear Valkey as well, also remove `/opt/dilki/data/valkey`.

`deploy.sh` never deletes data. Nothing in `infra/` runs `down -v`.

## 5. Rotate a password

Changing the env file alone does **not** change a PostgreSQL role. The roles are created once, on the first start. So do both, in this order:

1. Change the role inside the database: `dc exec -T postgres psql -U postgres -d dilki -v pw=NEWVALUE <<< "ALTER ROLE dilki_app PASSWORD :'pw';"`
2. Put the same value in `infra/stack/env/local.env`, then `infra/scripts/deploy.sh lima:dilki-dev local --push-env`.

For Valkey only step 2 is needed, because its password is applied at every start. Compose writes it into a config file inside the container (`/etc/valkey/auth.conf`), so it is never on the command line where `ps` would show it to every user on the host. This needs Compose 2.23 or newer. Tested for both: the old password was refused and the new one accepted. **A password change recreates the container that uses it**, because Compose sees a changed environment. Tested again on 19 Nov: changing only the Valkey password recreated only Valkey, and PostgreSQL kept running. Do it when nothing is using that service.

## 6. Move data to another host (db.sh)

A logical dump works between hosts, operating systems, PostgreSQL versions and providers. Use it to seed staging from local data, to move a database to Oracle, or as the escape hatch if a VM is lost. It is not the backup system. Backups and point-in-time recovery are document 03.

```bash
# on the old host: writes a dump (mode 600) and a privilege fingerprint next to it. Never overwrites a file
infra/scripts/db.sh dump lima:dilki-dev /secure/place/dilki.dump

# on a host that was just deployed and is empty
infra/scripts/deploy.sh ssh:oracle-dilki oracle
infra/scripts/db.sh restore ssh:oracle-dilki /secure/place/dilki.dump
```

What it does, and what it protects:

- It dumps only the `public` schema, which holds the application's tables and data. Roles, extensions and the default privileges come from the stack's own init scripts on every host, so the restore skips them.
- The restore refuses to run on a database that already has tables.
- **Privileges are checked, not trusted.** The owner's default privileges hand `UPDATE` and `DELETE` to the app role on every new table, which would quietly undo an append-only ledger. So the restore switches those defaults off, restores, switches them on, and compares a fingerprint of all table and sequence privileges with the one saved at dump time (`<file>.acl`). A difference fails the restore with `PRIVILEGES DIFFER`. If the `.acl` file is missing, you get a warning that nothing was verified.
- A restore that produces no tables is an error.

Tested between two hosts: 3,000 rows, a CHECK constraint, an identity sequence and Hindi, Japanese and accented text came across identical, and `UPDATE` and `DELETE` on the append-only table were still refused for the app role.

**A dump holds real data.** Keep it out of git and off shared drives. The script writes it with mode 600.

## 7. Deploy to Oracle

The same script, with an SSH host entry and an env file for it.

1. Create the Oracle VM and do the base setup of document 01 on it (UFW, chrony, Docker, swap). On Oracle, also open the ports in the instance's security list.
2. Add a host to `~/.ssh/config`, for example `Host oracle-dilki`.
3. Create `infra/stack/env/oracle.env` from `infra/stack/env/local.env.example`: `APP_ENV=oracle`, new random passwords, and sizes for the real RAM (see the comments in the template).
4. Add `infra/stack/compose.oracle.yaml` with memory limits and no published ports. Without it the script deploys the base file and tells you so.
5. `infra/scripts/deploy.sh ssh:oracle-dilki oracle --push-env`

`deploy.sh` refuses to continue if the env file on the host says a different `APP_ENV` from the one you asked for (tested), so a local file cannot be applied to Oracle by mistake.

## 8. The checklist for a new host

- [ ] `infra/scripts/deploy.sh <target> <env>` ends with both services `healthy`
- [ ] `dc ps` shows `5432/tcp` and `6379/tcp` only (no `127.0.0.1:` mapping) on Oracle
- [ ] From outside the host, `nc -z <host> 5432` and `nc -z <host> 6379` fail
- [ ] `psql` as `dilki_app` works from the api, `create table x(id int)` as `dilki_app` is refused
- [ ] A reboot brings both services back with their data
- [ ] `infra/scripts/db.sh dump` produces a file and a `.acl` file, and a test restore on a blank host reports `privileges verified`

## 9. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `error: the env file on the host says APP_ENV=...` | You deployed with an env name that does not match the host's env file. Use the right name, or `--push-env` to replace the file |
| `set POSTGRES_SUPERUSER_PASSWORD in the env file` | The env file is missing or incomplete. Compare it with `infra/stack/env/local.env.example` |
| PostgreSQL starts but `dilki_app` does not exist | The data directory was not empty on the first start, so the init scripts did not run. Reset the database (section 4) |
| `password authentication failed for user "dilki_app"` | The env file and the role disagree (see section 5), or you are using an old `.env` in `apps/backend` |
| `docker: permission denied` on the host | The `docker` group is not applied to your session. `limactl restart dilki-dev` (document 01, section 7.6) |
| Both containers restart after a deploy that "changed nothing" | You changed an env value. Compose recreates a service when its environment changes |
| The restore says `already has N table(s)` | Restore only into a freshly deployed host. Reset the database first (section 4) if it is a local one |
| `PRIVILEGES DIFFER` after a restore | A privilege was lost or added in the move. Do not use the database for money data. Compare `\dp` on both hosts |
| Port 5432 or 6379 is busy on the Mac | Another PostgreSQL or Redis runs on the Mac. Stop it, or change the published port in `infra/stack/compose.local.yaml` |
| Valkey refuses writes | It reached `VALKEY_MAXMEMORY` and the policy is `noeviction`. Raise the limit or find the queue that is not draining |
