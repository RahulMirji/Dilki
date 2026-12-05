# Local voice call implementation plan

**Implementation update — 30 November 2026:** the real local/test foreground call path now uses authenticated HTTP polling and provider reconciliation. Follow [the implemented runbook](foreground-voice-calls.md) for current setup and behavior. Sections below preserve the earlier proposal, including its proposed Socket.IO/webhook design. Rahul explicitly deferred Safety integration; [Imtiyaz's handoff](voice-calls-safety-handoff.md) supersedes the earlier Safety coordination requirement for this local slice. Device acceptance and production readiness must still be recorded separately.

| Field | Detail |
|---|---|
| Status | The local RTC foundation and real local/test foreground calling path were implemented on 30 November 2026. Follow the current runbook linked above; the earlier phases preserve the proposal. Two-device audible speech in the normal app and Safety integration remain pending. No Oracle VM exists yet. |
| Purpose | Specify the installation order, local networking, contracts, database work, backend changes, Flutter changes and acceptance checks for the first real foreground voice call. |
| Owner | Rahul Mirji owns the call slice end to end. Coordinate the Safety interface and block events with Imtiyaz, who owns their persistence and public interface in issue #30. |
| Scope | One normal user calls one approved, online host. Both apps remain foreground. Calling is explicitly enabled only for local/test accounts and makes no wallet changes. |
| Related | [q1-architecture-drawing-guide.md](../architecture/q1-architecture-drawing-guide.md), [backend-and-portability.md](../architecture/backend-and-portability.md), [launch-pending-features.md](../planning/launch-pending-features.md), [backend README](../../apps/backend/README.md), [mobile README](../../apps/mobile/README.md) |

## 1. Outcome and boundaries

The completed path is: normal user opens an actual host profile, taps Voice Call, the correct foreground host receives the invitation, the host accepts, and both phones exchange audible audio. Mute, speaker routing, hang-up, decline, cancellation, timeouts and recovery must work. PostgreSQL owns the call state and end reason.

The server rejects this non-billable calling mode outside `APP_ENV=local` or `test`. An explicit enable flag and a configured list of test account UUIDs gate it further. A Flutter dev build or a hidden button alone is not authorization.

Keep paid calling, diamond billing, recharge, video, video moderation, Quick Match, ratings, financial history and native background/killed-app incoming-call delivery in their separate slices. Issue #31 owns the follow-up history/activity work. Notification preference storage in #32 is not a dependency for this foreground event transport.

## 2. Starting point and installation list

The checked machine is an Apple M5 with 10 CPU cores and 16 GB RAM. The Lima VM has 2 vCPUs and 3 GiB RAM; the earlier resource check reported about 538 MiB used, 2.3 GiB available and no swap use. These readings justify trying a two-person voice room; they are not a call-capacity benchmark.

Keep this initial split:

| Location | Processes |
|---|---|
| macOS | NestJS API and worker, Flutter tooling, temporary LAN API relay |
| Existing `dilki-dev` VM | PostgreSQL, Valkey and a new LiveKit container |
| Same Wi-Fi | Two physical test phones, reducing emulator memory use |

Do not resize or recreate the VM before measuring the first room. Single-node LiveKit can be used without introducing a LiveKit cluster datastore; existing Valkey remains available for application rate limits and the planned Socket.IO adapter.

### Dependencies to add during implementation

| Item | Install location | Reason |
|---|---|---|
| `livekit/livekit-server:v1.13.11` | Docker in Lima | Proposed pinned RTC server; verify the image supports `linux/arm64` before adopting it |
| `livekit-server-sdk@2.20.1` | `apps/backend` | Backend token signing, room control and verified callbacks |
| `@nestjs/websockets@12.6.0` | `apps/backend` | Match the existing NestJS core version |
| `@nestjs/platform-socket.io@12.6.0` | `apps/backend` | Socket.IO transport for NestJS |
| `socket.io@4` and `@socket.io/redis-adapter` | `apps/backend` | Foreground call events and shared application-room routing |
| `livekit_client: 2.14.0` | Flutter | Actual microphone capture, subscription and audio controls |
| `socket_io_client: 3.1.6` | Flutter | Client matching the Socket.IO 4 server |
| `socat` | macOS, through Homebrew | Temporary relay from the phone-facing LAN API port to the API's existing loopback listener |

Version references checked for this plan: [LiveKit server release](https://github.com/livekit/livekit/releases/tag/v1.13.11), [server SDK](https://docs.livekit.io/reference/server-sdk-js/), [Flutter SDK](https://pub.dev/packages/livekit_client), [Dart Socket.IO client compatibility](https://pub.dev/packages/socket_io_client). Resolve remaining dependency versions during installation, save exact versions and commit both lockfiles. Treat these as candidate versions until the build and device spike pass together.

Existing Docker Engine/Compose, Node, pnpm and Flutter should be reused. Use Node 24.17.0 and the repository's Flutter 3.44.4. If a matching NestJS package cannot resolve, investigate the dependency set rather than changing core versions as part of the call feature.

## 3. Phase 0 — agree the foundation and preserve current work

1. Preserve the current working changes. Several unrelated files are already modified; do not reset or fold them into the call feature.
2. Start `codex/voice-calls` from the same fresh `dev` baseline as the Safety branch. Use a separate checkout if the current working directory must remain occupied.
3. Rahul coordinates `prisma/schema.prisma`, API/worker registration, dependency manifests, lockfiles, OpenAPI and generated clients. Agree a foundation commit or serialize these edits.
4. Freeze the following Safety contract before either implementation relies on it:
   - Interaction eligibility before call creation and acceptance, checking both block directions.
   - Transaction/lock participation so a concurrent block cannot race between the check and call creation/acceptance.
   - A committed-block event that identifies the affected pair and ends their active call.
   - Retry/deduplication behavior and the maximum delay before an already committed block is enforced.
5. Reuse the existing `blocks/index.ts` seam for the public interface if Imtiyaz agrees. The exact exported names are a coordination decision, not an already implemented API. Do not read the block tables directly from Calling or add a permissive fallback when the interface is unavailable.

**Pass condition:** both owners agree the contract and shared-file order. Calling can be developed against a contract fake in isolated tests, but integrated blocked-call acceptance remains incomplete until the real Safety interface is connected.

## 4. Phase 1 — check the current local tools

Run from the repository root on macOS:

```sh
export PATH="/usr/local/bin:$PATH"
node --version
pnpm --version
flutter --version
limactl list
limactl shell dilki-dev -- docker compose version
limactl shell dilki-dev -- free -m
git status --short
```

Start the existing VM if it is stopped, then use the existing deployment command:

```sh
limactl start dilki-dev --tty=false
make stack-up
```

Keep the real API on port 8080. Stop the mobile mock server if it owns that port. Start the existing API and worker in a separate Mac terminal for the networking checks:

```sh
pnpm backend:dev
```

Existing database credentials and signing keys stay in their ignored files; do not print or copy them into the plan or committed examples.

Install only the additional Mac helper:

```sh
brew install socat
```

Determine the Wi-Fi interface in macOS Network settings and obtain its IPv4 address. The example below assumes the interface is `en0`; substitute the actual interface when different:

```sh
VOICE_WIFI_INTERFACE=en0
VOICE_MAC_LAN_IP=$(ipconfig getifaddr "$VOICE_WIFI_INTERFACE")
test -n "$VOICE_MAC_LAN_IP"
printf '%s\n' "$VOICE_MAC_LAN_IP"
```

**Pass condition:** PostgreSQL/Valkey are healthy, Node and Flutter match the repository, and the Mac has a known LAN address reachable from both phones.

## 5. Phase 2 — solve Lima-to-phone networking

### Target routes

| Purpose | Route |
|---|---|
| Phone REST and application events | Phone → Mac LAN port 8080 → temporary relay → API at `127.0.0.1:8080` |
| RTC signaling | Phone → Mac LAN TCP 7880 → Lima forward → LiveKit in the VM |
| RTC media | Phone → Mac LAN UDP 7882, with TCP 7881 fallback → Lima forward → LiveKit |
| Backend RTC administration | API on macOS → Mac LAN TCP 7880 → LiveKit |
| RTC callbacks | LiveKit in the VM → `host.lima.internal:8080` → API loopback listener |

Keep PostgreSQL and Valkey on their current loopback-only forwards. Do not expose database ports to make phone testing work.

Lima's gRPC forwarder supports TCP and UDP; its SSH forwarder does not support UDP. The current default guest network also lets `host.lima.internal` reach Mac loopback services when `networkOpts.hostLoopback` is enabled. Verify these paths on this machine rather than assuming that a reachable signaling port proves working audio. See [Lima forwarding](https://lima-vm.io/docs/config/port/) and [guest-to-host access](https://lima-vm.io/docs/config/network/user/).

### Files and settings

| File | Planned change |
|---|---|
| `infra/local/dilki-dev.yaml` | Document explicit RTC-only TCP/UDP forwards in the reproducible VM definition |
| Existing Lima instance configuration | Apply the same entries using `limactl edit dilki-dev`; editing the repository template alone does not update an existing VM |
| `apps/backend/.env` | Keep `HOST=127.0.0.1`; add the local RTC configuration later |
| `apps/mobile/env/dev.local.json` — new, ignored | Phone API URL using the actual Mac LAN address |
| `.gitignore` / app ignores | Ignore local phone settings and filled RTC credential files |

Add the following scoped entries to the existing Lima configuration, preserving its other settings and forwarding rules:

```yaml
portForwards:
  - guestPort: 7880
    hostPort: 7880
    hostIP: "0.0.0.0"
    proto: tcp
  - guestPort: 7881
    hostPort: 7881
    hostIP: "0.0.0.0"
    proto: tcp
  - guestPort: 7882
    hostPort: 7882
    hostIP: "0.0.0.0"
    guestIP: "0.0.0.0"
    guestIPMustBeZero: false
    proto: udp
  - guestIP: "0.0.0.0"
    guestIPMustBeZero: false
    proto: udp
    ignore: true
```

These forwards intentionally make the RTC ports reachable through the Mac's network interfaces. Use them on the development network and permit the relevant Lima process through macOS firewall rules. Preserve the existing database restrictions.

Coordinate a brief VM restart after editing; stop active development work first. The restart does not require deleting the VM or its volumes:

```sh
limactl stop dilki-dev
LIMA_SSH_PORT_FORWARDER=false limactl start dilki-dev --tty=false
```

Keep the API's existing loopback bind, which is required by its current App Check-off configuration. In a separate Mac terminal, run a foreground relay bound to the chosen LAN interface:

```sh
socat "TCP-LISTEN:8080,bind=${VOICE_MAC_LAN_IP},reuseaddr,fork" TCP:127.0.0.1:8080
```

Check the API from a phone browser at `http://<MAC_LAN_IP>:8080/v1/health/live`. Check the reverse path with:

```sh
limactl shell dilki-dev -- curl -fsS http://host.lima.internal:8080/v1/health/live
```

The relay aggregates requests behind the Mac's loopback address. For this two-phone test, use a documented local-only IP budget such as `PUBLIC_REQUESTS_PER_IP_PER_MIN=600` instead of disabling rate limiting. Keep OTP-specific abuse limits. Revisit production limit design separately.

**Pass condition:** both phones reach the API, and the VM reaches the callback host. UDP/media verification follows in the RTC spike. If the chosen forwarding path fails, resolve that network problem or explicitly revise the local hosting approach before building the full call feature.

## 6. Phase 3 — add LiveKit to the local stack

### Files

| File | Planned change |
|---|---|
| `infra/stack/compose.local.yaml` | Add a local `livekit` service under profile `voice`, using Linux host networking in the guest and the pinned image |
| `infra/stack/livekit/livekit.local.yaml.example` — new | Commit a config template with address/credential placeholders |
| `infra/stack/livekit/livekit.local.yaml` — new, ignored | Fill the template with the actual Mac LAN address and a generated local key/secret |
| `infra/stack/.gitignore` or root `.gitignore` | Exclude the filled LiveKit configuration |
| `apps/backend/.env.example` | Document local feature flags, allowed accounts and RTC connection variables without real secrets |
| `apps/backend/src/platform/config/environment.ts` | Validate the local/test gate, UUID allowlist and required RTC settings |
| `apps/backend/README.md` | Document start/stop, ports, runtime config and limitations after the spike works |

Use a config shaped like this. The uppercase replacement values below are placeholders, not literal runtime values:

```yaml
port: 7880
bind_addresses: ["0.0.0.0"]
rtc:
  tcp_port: 7881
  udp_port: 7882
  use_external_ip: false
  node_ip: REPLACE_WITH_MAC_LAN_IP
  interfaces:
    includes: ["eth0"]
room:
  auto_create: false
  max_participants: 2
keys:
  local-voice-key: REPLACE_WITH_RANDOM_LOCAL_SECRET
```

Use UDP mux without also setting a UDP range. Advertising the Mac LAN address is necessary because the phones cannot reach the guest's default private address. Verify these keys against the [pinned server configuration](https://raw.githubusercontent.com/livekit/livekit/v1.13.11/config-sample.yaml).

Generate a local secret, put the same value in the ignored server/backend configurations, and do not send that secret to Flutter. Mount the filled configuration read-only from `/opt/dilki/env/livekit.yaml` in the VM. The deployment script deliberately excludes ignored files, so copy this runtime file explicitly with private permissions:

```sh
limactl copy infra/stack/livekit/livekit.local.yaml dilki-dev:/opt/dilki/env/livekit.yaml
limactl shell dilki-dev -- chmod 600 /opt/dilki/env/livekit.yaml
```

Use a local `voice` profile so ordinary stack development does not require RTC configuration. The Compose service should mount `../env/livekit.yaml` from the deployed Compose directory and start with the container's `--config` argument. Apply a bounded memory/CPU budget after observing the first room; do not allocate the entire VM to RTC.

After the service/config changes exist, validate and start it:

```sh
make stack-up
limactl shell dilki-dev -- docker manifest inspect livekit/livekit-server:v1.13.11
limactl shell dilki-dev -- /opt/dilki/compose/dc --profile voice config -q
limactl shell dilki-dev -- /opt/dilki/compose/dc --profile voice up -d livekit
limactl shell dilki-dev -- /opt/dilki/compose/dc logs --tail 50 livekit
```

Confirm `linux/arm64` support from the manifest before adoption. If the config file changes, recreate only `livekit` explicitly so the new bind-mounted configuration is loaded; the existing hash logic covers PostgreSQL and Valkey, not this new service.

For the local backend, propose these configuration names:

```dotenv
LOCAL_VOICE_CALLS_ENABLED=true
LOCAL_VOICE_TEST_USER_IDS=REPLACE_CALLER_UUID,REPLACE_HOST_UUID
LIVEKIT_API_URL=http://127.0.0.1:7880
LIVEKIT_PUBLIC_URL=ws://REPLACE_MAC_LAN_IP:7880
LIVEKIT_API_KEY=local-voice-key
LIVEKIT_API_SECRET=REPLACE_WITH_SAME_LOCAL_SECRET
```

The Mac forwarding configuration above binds all interfaces, including loopback, so the backend can use the loopback API URL. If testing shows a different bind behavior, use the reachable Mac LAN HTTP address for administration. The phone URL must always be phone-reachable.

Defaults in committed examples should keep the enable flag false. Startup must reject enabling this non-billable mode in staging or production, reject missing/invalid allowlists and require matching RTC settings when enabled. Keep `APP_ENV=local` and `HOST=127.0.0.1` in this local deployment.

### First audio spike

Before implementing all business endpoints, use a small local RTC harness or the official Flutter example to join one temporary room from two phones. Mint short-lived, room-scoped participant tokens in an owner-controlled local tool. Do not add an unauthenticated general-purpose token endpoint or put the server secret in the example app.

Record two-way audio, UDP versus TCP connectivity, disconnection, room cleanup and VM memory. See the [Flutter quickstart](https://docs.livekit.io/transport/sdk-platforms/flutter/) and [local server guide](https://docs.livekit.io/transport/self-hosting/local/).

**Pass condition:** both phones exchange audible audio through the VM-hosted server. A signaling connection or participant-joined event alone does not pass this milestone. Public Internet TURN and mobile-data tests remain deferred; a local LAN spike does not establish those behaviors.

## 7. Phase 4 — install application dependencies and freeze the contract

After the network/audio spike, install the backend dependencies from the repository root:

```sh
pnpm --filter @dilki/backend add --save-exact \
  @nestjs/websockets@12.6.0 \
  @nestjs/platform-socket.io@12.6.0 \
  socket.io@4 \
  @socket.io/redis-adapter \
  livekit-server-sdk@2.20.1
```

In `apps/mobile`, add exact versions rather than caret ranges:

```sh
flutter pub add 'livekit_client:2.14.0' 'socket_io_client:3.1.6'
```

Update `apps/backend/package.json`, `pnpm-lock.yaml`, `apps/mobile/pubspec.yaml` and `apps/mobile/pubspec.lock` as one coordinated dependency change. Reuse the existing `permission_handler`. The existing `web_socket_channel` package implements raw WebSocket communication and cannot serve as a Socket.IO client.

### Proposed API contract

Retain the existing mobile wire states: `RINGING`, `CONNECTING`, `ACTIVE`, `ENDED`. Reject video mode for this slice. Use the existing reason vocabulary where appropriate, with an agreed blocked reason if needed.

| Operation | Responsibility |
|---|---|
| `POST /v1/calls` | Create one idempotent voice attempt for an eligible test caller and host |
| `GET /v1/calls/active` — small proposed addition | Recover the signed-in participant's current call after a missed foreground event or app restart; return null when none exists |
| `GET /v1/calls/{id}` | Participant-only authoritative call snapshot |
| `POST /v1/calls/{id}/accept` | Only the invited host/device can move a live ringing call to connecting |
| `POST /v1/calls/{id}/decline` | Only the invited host can decline; retries preserve the result |
| `POST /v1/calls/{id}/end` | Caller cancellation or participant hang-up; server validates the allowed reason |
| `POST /v1/webhooks/livekit` | Provider-authenticated RTC callbacks; no mobile JWT/device headers required |

Agree example JSON before implementation. Extend the existing `{ "call": ... }` response with explicit participant role, non-billable mode, server time, call version and absolute deadlines. Keep rate/earnings fields unavailable rather than inventing prices. For authorized `CONNECTING` or `ACTIVE` participants, return fresh short-lived join credentials in a dedicated `rtc` field. Return `rtc: null` while ringing or ended. Do not broadcast join tokens in common events or persist them in the outbox.

The existing `CallSession` has no RTC credentials, and `InCallLive.hostSide` currently infers role from a missing price. Replace that inference with an explicit role. Non-billable callers also have no price and must not appear as hosts.

Include `ring_expires_at` rather than restarting a fresh full countdown after every GET. Persist actual `connected_at`/`ended_at` and expose accurate duration for the terminal view. `started_at` can remain the existing mobile timing field mapped from actual connection time; its documentation must stop implying that this test slice charges money.

**Pass condition:** request/response, event, Safety and non-billable UI examples are agreed, with no dependency on fabricated financial data.

## 8. Phase 5 — add durable call state

### Files

- Edit `apps/backend/prisma/schema.prisma`.
- Add a uniquely named additive migration under `apps/backend/prisma/migrations/`; agree the name with the Safety author and do not rewrite applied migrations.
- Fill `apps/backend/src/modules/calls/domain/call-session.ts` and `calls.errors.ts`.
- Fill `apps/backend/src/modules/calls/application/ports.ts`.
- Add `apps/backend/src/modules/calls/infrastructure/prisma-calls.repository.ts`.

### Proposed records and invariants

| Record | Contents and invariant |
|---|---|
| Calls | UUID, caller/host identities, relevant session/device identities, room name/SID, voice mode, state/version, timestamps, deadlines and terminal end reason |
| Active participant reservations | One active reservation per user, regardless of caller/host role; both participants reserve within the create transaction |
| Creation idempotency | Unique caller/operation/key, request hash and resulting call ID; same key/different input is rejected |
| Call event outbox | Committed recipient events with call/version, retry/lease state and no RTC tokens |
| RTC callback receipts | Unique provider event ID and safe processing state for duplicate delivery |
| Cleanup work | Durable room termination/reconciliation state so process failure cannot permanently leave media running |

Two independent unique indexes on `caller_id` and `host_id` alone do not prevent a user from holding conflicting calls across roles. Use a participant-reservation table or an equivalent database-enforced invariant.

Adopt one documented lock order compatible with current account/session/host-presence writes and the agreed Safety transaction boundary. Acquire multiple participant locks in a stable order. Account/session eligibility and device-owned host availability must be rechecked inside the mutation transaction.

Atomically insert the call, both reservations, idempotency result and invitation outbox event. A reservation conflict rolls back the whole attempt. Terminal transitions release reservations only when they still belong to that call. Never renew host presence as a side effect of cleanup; an expired lease leaves the host offline.

Keep network calls to LiveKit outside database lock-holding transactions. Persist intent and retryable cleanup instead. A late callback must not turn an `ENDED` call into an active one.

Apply the additive migration using the existing migration URL and command:

```sh
pnpm backend:build
pnpm --filter @dilki/backend migrate
```

**Pass condition:** database tests prove duplicate/racing creation cannot double-reserve participants, and terminal transitions cannot be reversed.

## 9. Phase 6 — implement backend call commands and RTC control

| File or group | Planned change |
|---|---|
| `calls/api/calls.controller.ts` and relevant `calls/api/dto/*.ts` | Implement only the agreed voice endpoints and documented responses |
| `calls/application/create-call.use-case.ts` | Test gate, normal caller, approved host, active device-owned Voice lease, Safety check, idempotency and atomic reservation |
| `calls/application/get-call.use-case.ts` | Participant-only snapshot and scoped RTC credentials when allowed |
| New `calls/application/get-active-call.use-case.ts` | Authorized resync without requiring a previously remembered call ID |
| `calls/application/accept-call.use-case.ts` | Host/device authority, live deadline, repeated Safety check and transition to connecting |
| `calls/application/decline-call.use-case.ts` and `end-call.use-case.ts` | Idempotent terminal state, valid reason and durable media cleanup |
| `calls/infrastructure/livekit.provider.ts` | Mint restricted tokens, query rooms and terminate media; bound network timeouts |
| `calls/api/webhooks/webhooks-calls.controller.ts` | Verify callback authenticity against the original body bytes |
| `calls/application/handle-livekit-webhook.use-case.ts` | Dedupe and validate room SID/name, expected identities and current call version/state |
| `calls/calls.module.ts` and `calls/index.ts` | Wire and expose the call slice |
| `apps/backend/src/app.module.ts` | Register CallsModule |

All paths in the first column except `app.module.ts` are beneath `apps/backend/src/modules/`.

Mint tokens for the server-derived call room and participant identity, with a short initial join lifetime, for example 90 seconds. Restrict publishing to microphone audio and subscription to the authorized room. Do not grant video, screen sharing, room administration or arbitrary identity selection. Obtain fresh credentials through authenticated call reads during a permitted reconnect. The provider's [grant model](https://docs.livekit.io/reference/server-sdk-js/interfaces/VideoGrant.html) supports publication-source restrictions.

Call acceptance means `CONNECTING`, not audible success. Establish `ACTIVE` after verified expected-participant RTC state and confirmed audio-track readiness, reconciled with the server. Record actual connection timing; a client claim alone must not authorize state or any future charge. A muted participant after connection remains a valid active participant.

### Callback integration with existing guards

The current JWT guard uses an explicit public-route allowlist. Register only the exact LiveKit callback route in `apps/backend/src/platform/auth/public-routes.ts`, and enforce provider signature verification in the webhook handler. Do not make all call routes public.

Update `apps/backend/src/bootstrap.ts` for raw-body preservation and the callback content type, with an appropriate size limit. Use the original body string and authorization header with `WebhookReceiver`; do not stringify parsed JSON or set `skipAuth`. See [WebhookReceiver](https://docs.livekit.io/reference/server-sdk-js/classes/WebhookReceiver.html).

After the route works, add a `webhook` section to the local LiveKit configuration using `http://host.lima.internal:8080/v1/webhooks/livekit` and the matching local API key. A global HTTP-rate budget must not silently discard legitimate provider events; use a scoped, bounded webhook policy and verify callback retries/reconciliation.

**Pass condition:** authenticated HTTP tests cover create/read/accept/decline/end, the test environment gate, device/participant authority, Safety and verified callback handling.

## 10. Phase 7 — add foreground call events

| File | Planned change |
|---|---|
| `apps/backend/src/platform/realtime/realtime.module.ts` | Wire the shared application event infrastructure |
| `apps/backend/src/platform/realtime/realtime.gateway.ts` | Authenticated Socket.IO connection, server-owned account/device rooms and connection lifecycle |
| `apps/backend/src/modules/calls/api/ws/call-incoming.event.ts`, `call-accepted.event.ts`, `call-ended.event.ts` | Define agreed call event payloads with versions |
| New call-scoped event dispatcher | Claim committed outbox rows and deliver/retry through the gateway |
| `apps/mobile/lib/features/calls/data/call_events_socket.dart` — new | Implement `CallEvents` using the Dart Socket.IO client |
| `apps/mobile/lib/features/calls/data/calls_repository.dart` | Replace `NoCallEvents` in the actual local feature path, retain test injection |

Use the application's API port 8080 with the Socket.IO engine path `/socket.io` and a documented namespace such as `/calls`. Derive the socket origin from the API base URL by removing `/v1`; do not send an ordinary raw WebSocket client to a Socket.IO namespace. Use WebSocket transport for the Flutter client.

Authenticate the handshake with the existing access token and device identity. Reuse token/session validation and check current account/test eligibility. HTTP guards do not constitute a reviewed socket authorization path: verify how global guards behave for a gateway and add context-aware handling only where needed. Never let a client choose another user's delivery room.

Use separate Redis publisher/subscriber connections for the adapter; do not put the existing rate-limit/OTP Redis connection into subscriber mode. Close all adapter connections on shutdown.

An API-side dispatcher can drain the call outbox and emit through the shared adapter. Workers write call transitions and outbox records; they do not hold a reference to the API process's gateway. This avoids requiring a separate generic event platform for the first slice. Replayed events are deduplicated by call/version, and clients resync after reconnect even if an event was emitted but never received.

Connect at authenticated foreground application scope, not only while a call screen is open. On reconnect/resume, request the current call. On logout, account change or session expiry, close the socket, dispose media and clear stale incoming navigation. Reconnect with current credentials after the existing refresh flow, without creating a second independent refresh implementation.

**Pass condition:** the host receives an invitation from the dashboard or another permitted foreground page, and missed/duplicate events reconcile without duplicate screens or dependence on chat.

## 11. Phase 8 — wire Flutter media and the existing screens

| File | Planned change |
|---|---|
| `apps/mobile/lib/features/calls/data/calls_models.dart` | Explicit participant role, non-billable mode, RTC join data, version and server deadlines/timing |
| `apps/mobile/lib/features/calls/data/calls_repository.dart` | Active-call resync and consistent idempotency key per logical attempt |
| `apps/mobile/lib/features/calls/in_call/call_media.dart` | Add explicit connect/disconnect lifecycle to the existing media seam |
| New `apps/mobile/lib/features/calls/in_call/livekit_call_media.dart` | Implement the seam with the LiveKit SDK; one managed room per call |
| New `apps/mobile/lib/features/calls/call_coordinator.dart` | Own room/event lifetime across outgoing, incoming and in-call routes |
| `apps/mobile/lib/features/calls/ringing/ringing_controller.dart` | Join when the server reports connecting; preserve retry identity and cancellation |
| `apps/mobile/lib/features/calls/incoming/incoming_controller.dart` | Permission checks, accept, join and terminal reconciliation |
| `apps/mobile/lib/features/calls/in_call/in_call_controller.dart` | Real media states and explicit role; authoritative duration/end handling |
| `apps/mobile/lib/features/calls/in_call/voice_call_view.dart` | Actual controls and clearly unavailable financial values |
| `apps/mobile/lib/app/app.dart` and, where required, `app/router.dart` | Install one foreground incoming-call listener and deduplicated navigation |
| `apps/mobile/lib/features/hosts/profile/host_profile_controller.dart` | Enable the real Voice action only when the server feature and host eligibility allow it |
| `apps/mobile/lib/features/host_ops/dashboard/dashboard_controller.dart` | Integrate call busy state and reconcile existing availability when returning |

### Avoid the current connection deadlock

The caller's ringing screen currently moves to the in-call screen only after it sees `ACTIVE`. If media is joined only after that navigation, neither the server nor caller can complete the connection. The coordinator must join during `CONNECTING`, while the caller can still be on the ringing/connecting screen. It survives route replacement and keeps one room, not one new room per widget.

Connect microphone audio only after permission and the server's authorized acceptance state. Subscribe to the peer's actual audio. Map mute, speaker and connection quality to SDK/device facts; stop using the locally simulated `NoCallMedia` in this feature path. Local hang-up, a remote terminal event, logout and failed connection all dispose the room exactly once. Test lifecycle races when a widget is disposed while joining.

### Fix retries and the terminal view without adding history scope

`CallsRemote.start()` currently generates a key on each invocation. Persist one key for the logical attempt through transport retries and uncertain responses. A new intentional call after termination receives a new key.

The existing ended controller requests `/calls/{id}/summary`, and the summary parser requires financial fields by role. For this local non-billable slice, derive a minimal terminal view from the authoritative `GET /calls/{id}` response and its actual timing/peer/role. Update:

- `apps/mobile/lib/features/calls/ended/call_ended_controller.dart`.
- `apps/mobile/lib/features/calls/ended/call_ended_view.dart`.
- The related `CallSummary` parsing/mapping in `calls_models.dart`.

Show actual end reason/duration and a non-billable/unavailable financial state. Set rating eligibility false for this slice and avoid submitting queued ratings. Do not implement financial history, fabricated zero earnings or a full new summary API merely to satisfy the old UI. Preserve existing test injection and later-feature screens while changing the actual local-call route.

Add any visible non-billable/connection text to `apps/mobile/lib/l10n/app_en.arb` and the supported language files, then regenerate localization output with the repository command.

### Phone and platform configuration

| File | Planned change |
|---|---|
| `apps/mobile/env/dev.local.json` — new, ignored | `DILKI_FLAVOR=dev`, API URL `http://<MAC_LAN_IP>:8080/v1` |
| `apps/mobile/android/app/src/dev/res/xml/network_security_config.xml` | Permit only the chosen local development LAN address/hostname for HTTP/WS; retain staging/production restrictions |
| `apps/mobile/android/app/src/main/AndroidManifest.xml` | Reuse existing Internet/microphone permissions; add SDK-required audio-setting permissions and only the Bluetooth permissions actually needed for supported routing |
| `apps/mobile/ios/Runner/Info.plist` and dev build settings | Reuse microphone text, add the applicable local-network description and a development-scoped local transport configuration |
| `apps/mobile/lib/core/env/app_environment.dart` | Derive the event origin if needed; keep RTC room credentials server-provided rather than hardcoding them |

The Android dev network policy currently permits only emulator loopback and localhost, so changing the JSON URL alone is insufficient for a real phone. The backend's local media base URLs also need to be phone-reachable; check host/profile responses for emulator-only addresses.

Start with two physical Android phones if available. iOS is not already proven on this machine: set up Xcode/signing and the required native dependency integration before claiming iOS acceptance. Follow the pinned SDK's native setup and avoid enabling global insecure transport or background VoIP capabilities as a shortcut for this foreground slice.

Once implementation and local settings exist, run the real backend and install each phone build:

```sh
# Repository root, API and worker terminal
pnpm backend:dev
```

```sh
# apps/mobile, use one device ID per invocation
flutter devices
flutter run --flavor dev --dart-define-from-file=env/dev.local.json -d DEVICE_ID
```

**Pass condition:** the complete UI path exchanges real two-way audio, preserves the room across route changes, shows no invented money, and can end then start another eligible call.

## 12. Phase 9 — durable timeouts, cleanup and Safety termination

Fill or add only the lifecycle jobs needed for this slice:

| File | Responsibility |
|---|---|
| `apps/backend/src/modules/calls/jobs/ring-timeout.job.ts` | End unanswered attempts using the database deadline |
| `apps/backend/src/modules/calls/jobs/reconnect-timeout.job.ts` | Enforce bounded reconnection using persisted state |
| `apps/backend/src/modules/calls/jobs/reap-calls.job.ts` | Recover connecting deadlines, terminal-room cleanup and stale work after restart |
| New `apps/backend/src/modules/calls/calls-worker.module.ts` | Register call lifecycle processors without starting an API/gateway in the worker |
| `apps/backend/src/worker.module.ts` | Import the calls worker module |
| Safety public-interface consumer in Calls | End the pair's live call after a committed block, with deduplication |

Reuse the existing PostgreSQL job patterns: persisted deadlines, small batches, leases/ownership checks, bounded retries and `SKIP LOCKED`. This slice does not need to introduce BullMQ just to run three lifecycle jobs. Any process timer only wakes a scan; it is not the authoritative deadline.

Suggested starting values to agree in the contract are a 30-second ring deadline, 15-second initial connection deadline and 10-second reconnect window. Store deadlines and compare server time; do not trust a client-provided timeout reason to end someone else's call.

When ending, persist the terminal transition and cleanup intent, notify participants, terminate media through the provider, and retry provider failures. Releasing a reservation must not release a newer call's reservation. Availability after ending is derived from current eligibility and the existing device-owned presence lease, never from a fresh lease created by cleanup.

Room deletion by itself does not necessarily invalidate a previously issued join token. Test attempted rejoin with an old token after termination. Use the pinned server's supported revocation/admission controls where available, short credential lifetimes and reconciliation; document any bounded cleanup interval. Late room events must never resurrect a terminal database record. A blocked pair must not retain usable ongoing media after the agreed enforcement deadline.

**Pass condition:** API/worker restarts leave no permanently busy participant, late events preserve terminal state, and blocking ends the active interaction within the agreed bound.

## 13. Phase 10 — contracts, automated checks and two-device evidence

Add backend tests in `apps/backend/test/calls.test.ts`, plus a focused RTC/provider test file if isolation helps. Extend existing mobile call tests rather than replacing them with tests that only mirror implementation. Add focused tests for the coordinator, RTC adapter and foreground event listener.

Required cases:

1. Normal user and approved online Voice host can create, accept and end a test call.
2. Offline, expired-lease, Voice-disabled, blocked, restricted and unauthorized requests fail.
3. Two callers race for one host; one succeeds. A participant cannot hold conflicting calls across roles.
4. Repeated create/accept/end requests and late callbacks preserve one consistent call.
5. Same key/different input is rejected; uncertain-response retry recovers the same attempt.
6. SDK join begins in connecting state and survives navigation without duplicate rooms.
7. An incoming event reaches the foreground host without chat. Reconnect recovers a missed event.
8. Microphone denial, network interruption, foreground/background transitions and logout reconcile or end cleanly.
9. API/worker restarts during ringing/connecting and provider cleanup failures recover.
10. A committed block prevents new calls and terminates an existing call.
11. The feature is rejected outside local/test and for non-allowlisted accounts. No wallet writes or fabricated charges/earnings occur.
12. Original-body callback verification rejects tampering; participant tokens cannot join another room or publish video.

Regenerate shared contracts in the coordinated foundation/integration order:

```sh
pnpm --filter @dilki/backend contract
pnpm backend:test
make check
make mobile-check
```

The contract command updates `packages/contracts/openapi.yaml` and the generated Dart transport. Inspect its actual diff rather than hand-editing generated files. Update `apps/backend/scripts/openapi.ts` and HTTP contract tests only as necessary to cover the new slice and provider-authenticated callback semantics.

`make check` may skip Compose validation on a Mac without the Docker CLI. Run the repository Compose checker with `--require` in the VM/CI environment as well, ensuring the new voice profile/config validates. A skipped check is not a pass.

Record each two-device case with device models, OS versions, build revision, local addresses/network type, actual audio outcome, recovery behavior and API/worker/RTC restart details. Do not commit credentials, tokens or raw phone numbers. Identify untested iOS, mobile-data, public TURN and background-delivery behavior explicitly.

**Pass condition:** automated gates pass and the issue's manual acceptance evidence is complete for the claimed platforms. Target the PR at `dev`, include additive migration and local deployment notes, and link Safety #30 and follow-up #31.

## 14. Suggested commit order and immediate next action

| Commit | Deliverable |
|---|---|
| 1 | Agreed contracts, local test gate, coordinated dependencies and additive call schema |
| 2 | Local RTC configuration, explicit networking and recorded two-phone audio spike |
| 3 | Call commands, participant reservations, authorization and signed RTC callbacks |
| 4 | Foreground event gateway, outbox delivery and reconnect resync |
| 5 | Flutter RTC coordinator, UI integration, explicit role and non-billable terminal behavior |
| 6 | Lifecycle recovery, real Safety integration, full evidence and documentation |

The exploratory audio spike in phase 3 can precede the foundation commit so network feasibility is established early. Keep exploratory keys and temporary rooms out of committed artifacts.

**Start with phases 0–3:** coordinate the Safety/shared-file contract, verify the existing stack, configure the three RTC forwards and API relay, then prove one audible room. After that, build one coherent database/backend/Flutter path. Do not spend the first implementation pass on billing, video or a production cloud deployment.

The earlier phases describe the wider implementation. Section 15 records the completed local foundation and the remaining device verification; the plan alone does not certify media behavior or product call readiness.

## 15. Implemented local RTC check

The initial infrastructure and a dedicated audio-check tool were added on 30 November 2026. The normal user's account flow and the production call API are not connected to this probe. It cannot certify the issue's full acceptance criteria.

### Prepare and start

From the repository root:

```sh
infra/scripts/voice-local.sh prepare
infra/scripts/voice-local.sh up
pnpm backend:build
```

The existing Lima instance must have the RTC forwarding entries from section 5, with the gRPC forwarder enabled. Those entries were applied to this machine; changing the source template alone will not configure another existing instance.

Preparation preserves an existing local RTC secret and creates ignored files under `.local/voice/`. `runtime.json` contains the backend-only RTC secret with mode 0600. `dev.json` holds normal phone API settings. `smoke-defines.json` separately enables the dedicated check app. The filled LiveKit YAML is ignored and copied privately into the VM by the `up` command.

Build the check APK from `apps/mobile`:

```sh
flutter build apk --debug --flavor dev --target tool/rtc_smoke.dart \
  --dart-define-from-file=../../.local/voice/smoke-defines.json \
  --target-platform android-arm64
```

Then, from the repository root, copy the APK to the fixed download location and start the expiring owner tool:

```sh
cp apps/mobile/build/app/outputs/flutter-apk/app-dev-debug.apk .local/voice/dilki-rtc-check.apk
pnpm --filter @dilki/backend rtc:smoke
```

The tool creates a room with at most two participants. Each temporary pairing code authorizes one fixed identity and short-lived microphone-only join tokens. Codes expire after 30 minutes, and shutdown removes the test room. The owner tool refuses non-local/test environments. No product API route, user database record or wallet entry is involved.

### Install and check both phones

1. Keep the Mac awake and both Android phones on the same Wi-Fi.
2. Open the tool's printed LAN address with `/apk` appended in each phone's browser and install the downloaded APK. The file is also available locally at `.local/voice/dilki-rtc-check.apk`.
3. Open **Dilki RTC Check**. Its application ID is `in.dilki.mobile.dev.rtccheck`, separate from the normal development app.
4. Read the current server URL and phone A/B pairing codes from `.local/voice/pairing.json`. Enter a different code on each phone.
5. Allow microphone access and join. Check the subscribed remote audio track count and confirm actual speech in both directions. Keep phones in different rooms or use headphones to avoid acoustic feedback.
6. Test mute/unmute, speaker/earpiece and disconnect/rejoin. Record both device models and Android versions, whether each direction is audible, and any failure text.

No server API secret is compiled into the APK. The development Android network policy is generated from the build's private-IP URL; staging and production retain their existing network policy. A release or non-dev invocation of the probe entry point refuses to run.

### Use one emulator and one physical Android phone

Two physical phones are not required for the initial local check. Keep the Mac and physical phone on the same Wi-Fi and use the running ARM64 Android emulator as participant A:

```sh
# Repository root. Replace the device ID if `adb devices` shows a different emulator.
adb -s emulator-5554 install -r .local/voice/dilki-rtc-check.apk
adb -s emulator-5554 emu avd hostmicon
adb -s emulator-5554 shell am start \
  -n in.dilki.mobile.dev.rtccheck/in.dilki.mobile.MainActivity
```

Open **Dilki RTC Check** on the emulator, allow microphone access, and join using code A from the current `pairing.json`. Transfer `.local/voice/dilki-rtc-check.apk` to the physical phone, install it, and join using code B. The server address is the same on both devices. Keep the Mac awake and grant the emulator access to the Mac microphone if macOS requests it. Use headphones to avoid feedback between the Mac and phone.

The emulator connected and published one microphone track on this machine. This proves the local connection and publication path, but does not prove that speech is audible in both directions. Confirm that manually with the physical phone. Repeat on two physical devices before treating emulator results as device coverage.

The first emulator join exposed a stale Android build that omitted `liblivekit_ffi.so`, although the native build hook had produced it. A clean rebuild fixed the package. If this error recurs, run `flutter clean` from `apps/mobile`, rebuild with the exact probe command above, and verify that the APK contains `lib/arm64-v8a/liblivekit_ffi.so` before replacing or installing the saved APK. Do not copy native libraries from the package cache into source control.

The download and pairing server are temporary. Restart `rtc:smoke` for fresh codes when it expires. Stop LiveKit with `infra/scripts/voice-local.sh down` when finished. `infra/scripts/voice-local.sh relay` is available for subsequent regular-app LAN API testing and stops with Ctrl-C; the RTC probe itself does not need that API relay.

The APK's development network policy includes the LAN address used when it was built. If the Mac changes Wi-Fi address, rerun preparation, update/restart LiveKit, and rebuild the APK using the commands above. Editing the address field alone does not change the compiled Android network policy.

### Verification recorded so far

- The pinned ARM64 LiveKit image started inside the existing VM.
- Mac loopback and LAN signaling connections returned HTTP 200, and TCP/UDP RTC listeners were inspected.
- PostgreSQL and Valkey remained loopback-only and returned healthy after the VM restart.
- The separate Android debug APK built and its application ID was inspected.
- The APK's ARM64 LiveKit native library was verified after a clean rebuild. The corrected APK was installed and opened on `emulator-5554`; LiveKit reported `probe-a` connected with one published audio track.
- The three pairing/token/expiry/rate-limit tests passed. The probe entry point passed Flutter analysis, and the 81 existing call UI tests passed.
- The full backend suite passed: 143 tests, zero failures. `make check` passed, including Compose validation, workflow checks and the secret scan.
- Repeated deployment exposed a data-directory ownership bug in `deploy.sh`. The script now creates container data directories only when absent. Valkey ownership was restored, snapshot saving and writes succeeded, and another deploy preserved the corrected owner before rerunning the backend suite.
- Full Flutter analysis reported pre-existing unresolved symbols in the already modified `basic_profile_test.dart`; those user changes were preserved. This prevents claiming a passing full mobile gate.
- LiveKit used about 16.4 MiB at idle when inspected. This is not an active-call capacity measurement.
- Audible-media confirmation between the emulator and the physical Android phone remains pending. The owner will transfer the delivered APK to the physical phone and report the result later. Two-physical-device coverage also remains pending.
