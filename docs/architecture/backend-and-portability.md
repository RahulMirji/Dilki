# Dilki: backend architecture and portability (read this first)

| Field | Value |
|---|---|
| Status | **Proposed.** Written on 19 Nov 2026 after the owner asked for a senior architecture review and delegated the choices ("use your brain"). It is not signed off by the client or the team. Change anything here in a PR. Where a row says "tested", the claim was run on the local VM that day. Where it says "design", it was not |
| Purpose | Fix the rules and the stack that every API, job and migration is built against, so that what runs on the local VM moves to the Oracle VM with a script and not a rewrite |
| Source | Q1 MVP Architecture v1.0 (4 Nov 2026). It is not in this repo yet. This document keeps its shape (modular monolith, one VM, LiveKit) and changes the details listed in section 1 |
| Conflicts | [`architecture.md`](./architecture.md) (Oct) says Drizzle, pg-boss, Upstash Redis, Cloud Run and Cloud SQL. The Q1 plan and this document replace those for the backend. `architecture.md` has not been edited |
| Companion | [`01-local-vm.md`](../infra/01-local-vm.md) builds the VM. [`02-base-stack.md`](../infra/02-base-stack.md) runs PostgreSQL and Valkey on it. The repository layout is in [`repo-structure.md`](../engineering/repo-structure.md) |

---

## 1. The verdict on the Q1 plan

The shape is right for 1,000 users in three months, and I would not change it: one modular NestJS codebase in two processes, PostgreSQL as the only source of truth, Redis for things that can be rebuilt, LiveKit for media, one VM. At this size the risks are not throughput. They are **a wrong ledger, a lost database, and a rebuild that takes days**. The plan already spends its effort there (ledger rules, backups, restore drills). The changes below follow the same line.

| # | Change from the plan | Why | Status |
|---|---|---|---|
| 1 | **PostgreSQL 18, not 16** | 16 stops getting fixes in Nov 2028, two years after launch. 18 is supported to Nov 2030 and is the newest major with a year of fixes behind it. A major upgrade of a money database is the work we least want to schedule | Tested: 18.7 runs the whole stack |
| 2 | **Valkey 8.1, not Redis 7** | Redis 7.2 and 7.4 are still supported to Dec 2029, so this is not forced. But since 7.4 Redis is source-available, and Valkey is the BSD-licensed fork, supported to Mar 2030, with the same protocol. BullMQ lists Valkey as supported | Tested: BullMQ 6.7 on Valkey 8.1.12 (section 7) |
| 3 | **PostgreSQL in a container, one pinned image everywhere** | Local and Oracle run byte-identical PostgreSQL, so a physical restore between them cannot hit a different libc | Tested |
| 4 | **`C.UTF-8` collation, chosen once at `initdb`** | The default `en_US` sort order depends on the OS. If it changes under a physical restore, text indexes are silently wrong. The built-in `C.UTF-8` does not depend on the OS. It cannot be changed later without a dump and reload | Tested |
| 5 | **Three database roles, and the ledger is append-only by privilege** | A leaked app password cannot change the schema. `REVOKE UPDATE, DELETE` makes "never edit a ledger line" a database rule, not a code-review habit | The mechanism is tested on a stand-in table (section 7). The real ledger tables do not exist yet |
| 6 | **Two backup layers** | Physical backups with point-in-time recovery for speed (document 03). A nightly logical dump for portability across versions and hosts. The second one is what `db.sh` already does | Dump and restore: tested. Physical: design |
| 7 | **Billing timers are only a trigger. PostgreSQL decides** | A BullMQ delayed job fires the tick, and `UNIQUE (call, minute)` makes a late or repeated tick harmless. A reconciler re-creates a missing timer from the `calls` table. Losing the whole queue costs one minute of lateness, never a wrong balance | Queue behaviour: tested. Reconciler: design |
| 8 | **Node 24 LTS, Prisma 7.10 (not 8), pnpm** | Node 22 ends in Apr 2027. Prisma 8 is still a release candidate. `env_setup.md` already names pnpm | Prisma on Node 22.23: tested. Node 24.17 is installed on this Mac (`/usr/local/bin`) but is not the default, and nothing was run on it |

What I deliberately did **not** change: BullMQ on Redis (Redis is needed for presence, locks and rate limits anyway, so the queue adds no new service), Prisma (section 4), the single VM, Caddy, LiveKit self-hosted.

## 2. Ten rules to keep in mind before designing any API

These are what keeps the move to Oracle cheap. Each one is a choice made now that is expensive to make later.

1. **Configuration lives in the environment. Code lives in git.** Hostnames, ports, sizes, keys and provider names come from env variables. No IP, path or host name in code. The stack proves it: one `compose.yaml`, and the only difference between a local and an Oracle host is an env file and an override file.
2. **Build once, run anywhere.** CI builds one `linux/arm64` image per commit and every host pulls that digest. Never rebuild per environment. This works because the local VM and Oracle are both arm64 Ubuntu 24.04.
3. **State lives in three places only:** PostgreSQL (truth), Valkey (rebuildable and queues), object storage (files). The api, worker, Caddy and LiveKit hold nothing that is not in one of those three, so any of them can be deleted and recreated.
4. **Every outside service sits behind an interface chosen by an env variable:** `OtpProvider`, `PaymentGateway`, `PayoutGateway`, `PushProvider`, `StorageProvider`, `RtcProvider`. The local build uses fakes or test modes. This is what lets the same code run against Firebase test numbers today and 2factor.com later, and what makes tests possible without the internet.
5. **The schema is code.** Migrations are plain SQL files in git, applied by one command before a deploy, forward-only. Nobody runs DDL by hand. Anything the schema language cannot say (CHECK, partial index, `REVOKE`) is written in the migration SQL. Tested on a stand-in schema: Prisma reported no drift (section 7). Re-check on the real schema.
6. **Every write that can be retried is idempotent.** Money, webhooks, calls and uploads carry an `Idempotency-Key` or a provider event id, backed by a UNIQUE constraint in PostgreSQL, not by a Redis flag.
7. **Anything that must not be lost is written to PostgreSQL first, then queued from there** (an outbox table drained by the worker). Redis can lose about a second of writes on a crash. A top-up or a payout must not depend on it.
8. **The api is stateless and a second copy must work.** No in-memory sessions, no local files, no timers that live only in a process. WebSocket rooms go through the Redis adapter from the first line of the gateway.
9. **Time is UTC and IDs are made by the app.** `timestamptz` everywhere. UUIDv7 generated in the application (tested: Prisma `uuid(7)`), so IDs do not depend on a PostgreSQL version. Money is `bigint` in paise, never a float.
10. **Health, logs and metrics exist before features.** `/v1/health/live` and `/v1/health/ready` (checks PostgreSQL and Valkey), JSON logs with a request id, graceful shutdown on SIGTERM. Compose and Oracle's monitoring both depend on them.

## 3. What differs between the local VM and Oracle

Everything in this table is switched by an env file or an override file (both in `infra/stack/`), never by code.

| Item | Local VM (`dilki-dev`) | Oracle (Always Free) | Where it is set |
|---|---|---|---|
| CPU and RAM | 2 vCPU, 3 GiB | 2 OCPU, 12 GB, shared by everything. Oracle cut the free tier from 4 OCPU / 24 GB in June 2026 | VM definition, `env/<env>.env`, `compose.<env>.yaml` |
| OS and CPU architecture | Ubuntu 24.04, arm64 | Ubuntu 24.04, arm64 | Same on purpose |
| Data directory | `/opt/dilki/data` on the VM disk | Same path, which can be a mounted block volume | `DATA_ROOT` |
| Published ports | PostgreSQL and Valkey on the VM's `127.0.0.1`, forwarded to the Mac for hot reload | None. The api and worker reach them by name on the Compose network. Only Caddy (80, 443) and LiveKit are public | `compose.local.yaml` or no override |
| PostgreSQL sizes | 256 MB buffers, 60 connections | About 25% of RAM, for example 768 MB and 80 connections | `PG_*` in the env file |
| TLS | Caddy local CA, or plain HTTP to `localhost` | Cloudflare in front, an Origin CA certificate in Caddy | Caddyfile and env (document 05) |
| Secrets | `env/local.env`, random, per developer | `env/oracle.env`, created by hand, later sops and age | env file, mode 600 |
| Backups | None needed. The VM is disposable | pgBackRest to an Oracle bucket and R2, plus a nightly dump | document 03 |
| Firewall | UFW, SSH only. Docker ports bypass UFW | UFW and Oracle's security list. Oracle's Ubuntu image also blocks ports in iptables | document 07 |
| Third parties | Firebase test numbers, Razorpay test mode, fakes | Real project, live keys only on prod | env variables per provider |
| Reclaim risk | None | Oracle can reclaim an idle free instance. Upgrading the account to pay-as-you-go while staying inside the free limits reduces it. Free ARM capacity in a region can also run out | Plan §5, document 07 |

## 4. The stack, with the reason for each choice

Versions are what was current on 19 Nov 2026 (endoflife.date, npm, Docker Hub). They are pinned in `compose.yaml`, `package.json` and the VM definition, and change by PR.

| Layer | Choice | Why this and not the alternative |
|---|---|---|
| **Database** | **PostgreSQL 18.7**, image `postgres:18.7-trixie` | Money needs ACID transactions, row locks, CHECK constraints, partial indexes and privilege control, all of which PostgreSQL has and most of the alternatives lack. MongoDB, DynamoDB and SQLite or D1 lack one or more of these. MySQL has them but weaker constraints and no partial indexes. One database, one instance, for the whole MVP |
| Database rules | Roles `postgres`, `dilki_owner`, `dilki_app`. `pg_hba` rejects the superuser over the network. `statement_timeout` 30 s and `idle_in_transaction_session_timeout` 60 s for the app | Limits the damage of a bug or a leaked password |
| Extensions | `pg_stat_statements` only, in its own schema `ops`. `citext`, `pg_trgm` or `btree_gist` are added in a migration when a feature needs one | No PostGIS: discovery filters by language, gender and online state, not by distance |
| **Cache, locks, queue** | **Valkey 8.1.12**, AOF every second, `noeviction`, password | BullMQ needs `noeviction` and persistence. `noeviction` means a full Valkey refuses writes instead of silently deleting jobs, so watch memory |
| **Queue library** | **BullMQ 6.7** on Valkey | Delayed jobs, rate limits and retries that billing ticks need. It also has a PostgreSQL backend since v6 (Jul 2026), which is a useful fallback if Valkey is ever dropped. Not used now, because it is new |
| **Language and runtime** | TypeScript on **Node 24 LTS** | The team's strongest skill. Node 24 is supported to Apr 2028 and Prisma's recommended version |
| **API framework** | **NestJS 12** with the Fastify adapter, `@nestjs/swagger`, `@nestjs/throttler` with the Valkey store | Modules map to the plan's module list. Swagger makes the OpenAPI that generates the Dart client |
| **ORM** | **Prisma 7.10** for ordinary reads and writes. Raw SQL through the same connection for money | Drizzle (in `architecture.md`) would also work. Prisma wins on migrations, which are plain SQL files that the team can read and edit, and on familiarity. Tested: it accepts hand-written CHECK, partial indexes and `REVOKE`, and `FOR UPDATE` inside an interactive transaction prevents lost updates |
| **Package manager** | pnpm workspaces | Named in `env_setup.md`. One backend package, `apps/backend`, with two entrypoints (the api and the worker), plus `packages/contracts`. Layout and reasons: [`repo-structure.md`](../engineering/repo-structure.md) |
| **API contract** | REST under `/v1`. OpenAPI is generated from the code and **committed** as `packages/contracts/openapi.yaml`, so every PR shows the change to the contract. CI fails if the file is stale, breaks the lint rules, or is not backward compatible with `main`. The conventions and the REST map of `architecture.md` §7.1 to §7.3 (cursor pagination, `Idempotency-Key` on money and call POSTs) are the starting point. The API guidelines, written before the first endpoint, fill what §7 leaves open and record, with reasons, every place where they change it | **The Flutter app's mock API is not the contract.** It shows what each screen needs. Its own notes mark some routes as proposals (`GET /profile/options`, for example), and they are judged on their merits when the feature is built. The real API is designed from the PRD and `architecture.md` §7, and the app is then connected to it one feature at a time |
| **Realtime** | Socket.IO inside the api, with the Redis adapter from day one | Reconnects and rooms for free. The adapter is what lets a second api copy work (rule 8) |
| **Media** | LiveKit self-hosted with TURN, one room per call | Plan §4. A phone on the same network connects directly. TURN and mobile networks can only be tested on Oracle |
| **Files** | S3-compatible API behind `StorageProvider`: Cloudflare R2 for public images, Oracle Object Storage for KYC. A local S3 stand-in is chosen in a later document | Same code, different endpoint |
| **Auth** | Firebase phone OTP now, 2factor.com later, behind `OtpProvider`. Our own JWT: 15-minute access token, rotating refresh token stored as a hash. Users are keyed by phone number | Plan §4. The Firebase user id is never the identity |
| **Edge** | Cloudflare, then Caddy | Plan §3 |
| **Deploy** | GitHub Actions builds arm64 images to GHCR, then `deploy.sh` over SSH. The same script deploys to the local VM | Tested with the local VM and a stand-in for Oracle (section 6) |
| **Secrets** | env files, mode 600. Encrypted copies in git with sops and age once there is more than one environment | Plan §4 |

## 5. Data design rules

Write these into the first migration and the code review checklist.

- **Names:** tables and columns in `snake_case`, singular module prefix for ownership (`ledger_*`, `call_*`), one module owns each table (plan §2 rule 1). In Prisma use `@@map` and `@map` so the database stays `snake_case`.
- **Money:** `bigint` paise for rupees and an integer diamond balance. Never `numeric` for money and never a float. **Owner decision (19 Nov 2026): the currency is called diamonds, everywhere**: API fields, database columns, code and documents. The word "coins" is retired. The Q1 plan used it, and `architecture.md` §7.1 and the Flutter app (734 uses in the source) already say diamonds. See ADR-0002.
- **The ledger:** `ledger_accounts`, `ledger_journals` (unique idempotency key), `ledger_lines`. Lines of one journal sum to zero, checked by a deferred constraint trigger and again nightly. The app role has `INSERT` and `SELECT` on journals and lines and nothing else, set in the migration and checked by `db.sh` after a restore (section 6).
- **Hot accounts (open task T-21):** keep a locked running balance only for user wallets. For platform accounts (`platform_revenue`, `gateway_clearing`, `gst_payable`) store no running balance. Every call tick adds lines to them, and a locked row there would serialise every call. Read their totals with `SUM` or a periodic snapshot. This answers T-21 the cheap way, and nothing here blocks the sharded alternative later.
- **Locking:** READ COMMITTED with explicit `SELECT ... FOR UPDATE` on the wallet row and UNIQUE constraints for idempotency. Retry on SQLSTATE `40001` and `40P01`. `lock_timeout` is already set per role.
- **Outbox:** `outbox_events` written in the same transaction as the business change, drained by the worker, delivered at least once to idempotent consumers.
- **Migrations:** forward-only, one concern per file. Expand, deploy, contract: add a column nullable, ship code that writes both, backfill, then drop the old one in a later release. The owner role has `lock_timeout` 5 s, so a migration that would block traffic fails instead.
- **Growth:** `ledger_lines`, `call_ticks` and `webhook_events` grow without bound. Always include `created_at` in their indexes so partitioning by month stays possible. Do not partition before it is needed.
- **Seeds and tests:** seed data is a script in the repo. Tests run against a real PostgreSQL 18, not a mock and not SQLite.

## 6. How a build on the local VM moves to Oracle

Rehearsed on 19 Nov 2026 with a second, blank VM standing in for Oracle (cloned from the clean base, so it had Docker and nothing else).

| Step | What happens | Result |
|---|---|---|
| 1 | Create the VM from the repo (`infra/local/dilki-dev.yaml` and the steps in [document 01](../infra/01-local-vm.md)). On Oracle the same steps run on the Oracle VM | 17 s to boot, a few minutes to finish the base setup |
| 2 | `infra/scripts/deploy.sh <target> <env>`: creates `/opt/dilki`, copies the stack, installs the env file, starts the services and waits for health | Blank machine to a healthy PostgreSQL and Valkey in 64 s |
| 3 | Schema: the migration command run against the new host | Tested against PostgreSQL 18 (section 7) |
| 4 | Data, if any: `infra/scripts/db.sh dump` on the old host, `infra/scripts/db.sh restore` on the new one | Row for row identical, 3,000 ledger rows and non-Latin text included |
| 5 | Switch DNS, TLS and the third-party endpoints | Document 05 and 07 |

The rehearsal found four bugs in my own first versions, all fixed and re-tested. Each is the kind of failure that only shows up on the day:

1. **The init script was not copied** to the new host because an exclude pattern matched too widely. The roles would never have been created. Found with a dry run. (The scripts have since moved out of the stack folder, so that exclude no longer exists.)
2. **A restore collided** with objects the host had already created. The dump now holds only the application schema.
3. **A lost privilege, with no error.** After a restore the "append-only" ledger table could be updated again, because the owner's default privileges grant `UPDATE` to every new table before the dump's own grants run. `db.sh` now switches the defaults off during a restore, switches them back on, and **compares a fingerprint of every privilege** with the one saved next to the dump. A difference fails the restore. The fingerprint was proven to change when one privilege changes.
4. **A restore that silently did nothing.** `psql` inside a script that arrives on standard input swallowed the rest of the script. The restore now fails if no table appears afterwards.

Two things only Oracle can answer, and no local test can: whether the free ARM capacity is available in your region on the day, and how phones on mobile networks reach LiveKit.

**Oracle memory budget (12 GB, plan §5):** PostgreSQL 3 GB, LiveKit 1.5 GB, api 1 GB, worker 0.5 GB, Valkey 0.5 GB, Caddy, OS and monitoring 2 GB, the rest is page cache for PostgreSQL. Measured here at idle: PostgreSQL 60 MB, Valkey 19 MB, the whole VM 440 MB of 2.9 GB.

## 7. What was tested, and what it showed

All on the local VM on 19 Nov 2026, with stand-in tables that were deleted afterwards. They show that the mechanisms work. They are not tests of the real schema, which does not exist yet.

| Claim | Result |
|---|---|
| PostgreSQL 18.7 starts with `builtin` `C.UTF-8`, checksums on, UTC, my config files and the sizes from the env file | Confirmed inside the running server |
| The app role cannot create tables, create roles or read `pg_stat_statements`. The superuser is rejected over the network | Confirmed from the Mac |
| Neither port is reachable from the Mac's Wi-Fi address or from another VM | Confirmed |
| The whole stack comes back after a VM reboot with its data, with nobody running a command | Confirmed, 22 s |
| Prisma 7.10.1 on Node 22.23 and PostgreSQL 18.7: migrate, CHECK constraints, a partial unique index and `REVOKE`, with no drift reported, and a second `migrate dev` creates nothing | Confirmed |
| 14 runtime checks as the app role through the `pg` adapter: UUIDv7, BigInt, unique and CHECK violations, `UPDATE` and `DELETE` refused on the ledger | All passed |
| 25 concurrent credits to one wallet with `FOR UPDATE` | Balance exact, 50 ms. **The same work without the lock lost 88% of the updates**, so the test can fail |
| BullMQ 6.7.8 on Valkey 8.1.12: a delayed job, the same `jobId` not queued twice, and the job still runs after a Valkey restart | Passed. It ran 4,094 ms after enqueue for a 4,000 ms delay |
| A config change to one service recreates only that service | Confirmed |
| Another project's VM, running on the same Mac, was not affected by any of this | 0% packet loss to it throughout, including while a second VM booted and was deleted |

Not tested: Node 24, NestJS, Socket.IO with the Redis adapter, LiveKit, pgBackRest, Caddy. Each has a later document.

## 8. Risks, open items and decisions that are yours

| # | Item | Recommendation |
|---|---|---|
| 1 | ~~Name of the currency: diamonds or coins~~ | **Closed. Owner decision, 19 Nov 2026: diamonds**, everywhere (ADR-0002) |
| 2 | ~~The product name: Dilki or Frndu~~ | **Closed. Owner decision, 19 Nov 2026: Dilki.** The Flutter app, its bundle ids and the older documents still say Frndu until the rename change lands. That change waits for three things: the design set is regenerated with the new name, the domain is chosen, and the app ids are fixed before the first store upload (ADR-0002) |
| 3 | `architecture.md` still says Drizzle, pg-boss and Cloud Run | Update it after sign-off. This document is the newer source |
| 4 | T-21, platform ledger accounts | Section 5. Needs a named owner |
| 5 | One VM is a single point of failure | The plan accepts it. The mitigation is real backups, a monthly restore drill and a rebuild that is a script |
| 6 | Valkey full means refused writes | Alert at 70% of `VALKEY_MAXMEMORY`. Document 03 |
| 7 | The Prisma CLI's `latest` tag is a release candidate (8.0.0-rc.34) | Pin `7.10.x` in `package.json`. `npm i prisma` without a version installs the RC |
| 8 | Oracle can reclaim or run out of free ARM capacity | Upgrade to pay-as-you-go early, and keep the rebuild script current. Plan §5 |
| 9 | Node 24 is installed on this Mac but the shell uses Node 22 (`~/.local/bin` comes first on `PATH`) | Make 24 the default, and add a `.node-version` file, before scaffolding. Node 22 works until Apr 2027 |

## 9. Build order from here

1. **Base stack** ([`02-base-stack.md`](../infra/02-base-stack.md)): PostgreSQL and Valkey run on the local VM. Done.
2. **API guidelines** (`docs/engineering/api-guidelines.md`): the rules every endpoint follows, written before the first endpoint. They start from `architecture.md` §7, fill what it leaves open (versioning and deprecation, webhook handling, what an idempotent replay returns) and record, with reasons, every place where they change it. CI checks them with a lint and a compatibility check.
3. **Scaffold `apps/backend`** with pnpm, NestJS 12 and Fastify: validated configuration, `/v1/health/live` and `/ready`, OpenAPI, the error format, graceful shutdown. Connect it to the VM through the URLs from `infra/scripts/deploy.sh urls local`.
4. **First migration:** `users`, `devices`, `sessions`, `idempotency_keys`, `outbox_events`.
5. **Auth slice**, designed from the PRD and `architecture.md` §7.3: phone sign-in, token refresh, logout, the session, the devices. The contract is reviewed first, then the code.
6. **Connect the Flutter app** to the real API one feature at a time, replacing mock calls with calls through the generated client. The mock (`apps/mobile/tool/mock_api`) is deleted when nothing uses it.
7. **Ledger and wallet** with the heaviest tests (plan weeks 3 and 4), then document 03 (backups) before any real money.
