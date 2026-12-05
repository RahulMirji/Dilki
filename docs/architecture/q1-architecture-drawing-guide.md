# Dilki Q1 architecture drawing guide

| Field | Detail |
|---|---|
| Status | Drawing guide, 30 November 2026. The owner selected the newer Oracle VM plan and a lean launch of about 1,000 registered accounts. Usage assumptions, validation targets and scaling thresholds below are proposed, not measured capacity. |
| Purpose | Explain which boxes to draw, where to place them, how to connect them, and how the first-release architecture can grow. |
| Scope | Q1 means the first-release Launch scope. The first two months mean the first two months after launch, not a calendar quarter or a committed launch date. |
| Baseline | One Oracle VM, PostgreSQL, Valkey, a NestJS API and worker, and self-hosted LiveKit. Use the newer backend plan where older documents disagree. |
| Related | [backend-and-portability.md](backend-and-portability.md), [architecture.md](architecture.md), [launch-pending-features.md](../planning/launch-pending-features.md), [repo-structure.md](../engineering/repo-structure.md), [backend README](../../apps/backend/README.md) |

## 1. Prepare three canvases

Draw three separate views so the overview stays readable:

1. **System overview:** the applications, server boundary, data stores, media path and external providers.
2. **Important flows:** separate sequence diagrams for login, calling, purchases and manual payouts.
3. **Scaling:** deployment changes as usage approaches measured limits.

Use a landscape canvas for the overview. Title it **Dilki Q1 launch architecture — first two months**. Keep implementation detail in the flow diagrams and notes rather than placing every endpoint on the overview.

Start with the Flutter app. Place **2Factor beside the backend Auth module**, in the external-provider area. The app calls Dilki's backend; the backend generates and verifies the OTP and asks 2Factor to deliver the SMS.

### Drawing conventions

| Element | Drawing convention |
|---|---|
| Application or process | Rectangle with its name and a short responsibility |
| Data store | Cylinder |
| Oracle VM | Large enclosing boundary labeled with the hosting location |
| Internal business module | Small rectangle nested inside the NestJS application |
| Request or command | Solid directional arrow with a verb or protocol |
| Event or notification | Dashed directional arrow with the event name |
| Audio/video media | Thick, bidirectional arrow labeled WebRTC |
| Implementation status | Text badge: **Built**, **Extend**, or **Planned** |

Use a restrained palette: one color for Dilki applications, another for data stores, and a neutral color for external providers. Keep implementation status in text so color is not the only signal. Use consistent spacing and avoid crossing arrows where possible.

## 2. Place the main boxes

Reserve the top for clients, the middle for the Oracle VM, the right for external providers, and the bottom for operations and storage.

| Position | Box label | Contents or responsibility |
|---|---|---|
| Top left | **Flutter app — User and Host** | One mobile app with two roles |
| Top right | **Admin browser** | Reviewers, support and finance |
| Below clients | **Cloudflare** | DNS, HTTPS proxy, WAF and edge rate limits |
| Large central boundary | **Oracle VM — Docker Compose** | Processes and data services hosted on the server |
| Top inside VM | **Caddy** | Routes incoming HTTPS requests to the API and admin frontend |
| Middle left inside VM | **NestJS API** | API entry points, business modules and integration adapters |
| Beside API | **Next.js Admin UI** | Serves the existing admin frontend; placement on this VM is proposed |
| Below API | **NestJS Worker** | Background work, retries and reconciliation |
| Bottom inside VM | **PostgreSQL** | Durable application and financial records |
| Beside PostgreSQL | **Valkey** | OTP challenges, rate limits, planned queues and temporary coordination |
| Middle right inside VM | **LiveKit + TURN** | Audio/video signaling and transport; planned integration |
| Beside LiveKit | **Video moderation worker — planned** | Video sampling and safety processing |
| Outside VM, right | **External providers** | 2Factor, Google Play, Apple, Firebase App Check, FCM, APNs and Google Vision |
| Outside VM, bottom right | **Object storage** | Separate public and private buckets |
| Bottom strip | **Operations** | Monitoring, alerts, off-host backups, CI/CD and secret management |

This is a target deployment drawing. Existing local services and implemented APIs do not imply that every production process shown here has been deployed. Confirm the actual VM allocation before adding CPU, memory or network capacity to the diagram.

### Overview sketch

The sketch combines existing and planned components. Add status badges from section 3 when redrawing it. Arrow placement here is schematic; use the position table for the manual layout.

```mermaid
flowchart TB
    App["Flutter app<br/>User and Host"]
    Admin["Admin browser"]
    Edge["Cloudflare<br/>DNS · WAF · rate limits"]

    App -->|"HTTPS and WSS"| Edge
    Admin -->|HTTPS| Edge

    subgraph VM["Oracle VM — Docker Compose"]
        Caddy["Caddy"]
        AdminUI["Next.js Admin UI<br/>VM placement proposed"]
        API["NestJS API<br/>Endpoints + business modules"]
        Worker["NestJS Worker<br/>Media · Billing · Push · Reconciliation"]
        DB[("PostgreSQL<br/>Records · Ledger · Outbox")]
        Cache[("Valkey<br/>OTP · Rate limits · Queues")]
        RTC["LiveKit + TURN<br/>Planned"]
        Mod["Video moderation worker<br/>Planned"]

        Caddy --> API
        Caddy --> AdminUI
        API --> DB
        API --> Cache
        Worker --> DB
        Worker --> Cache
        API -->|"Room control"| RTC
        RTC -.->|"Call events"| API
        Mod -->|"Subscribe to video"| RTC
        Mod -.->|"Safety events"| API
    end

    Edge --> Caddy
    App <==>|"WebRTC audio/video"| RTC

    SMS["2Factor"]
    Stores["Google Play / Apple"]
    Push["FCM / APNs"]
    Storage[("Object storage<br/>Separate public/private buckets")]

    API -->|"Send OTP"| SMS
    API -->|"Verify purchases"| Stores
    Stores -.->|"Purchase notifications"| Edge
    Worker -->|"Notifications"| Push
    API -->|"Sign uploads / authorize access"| Storage
    App -->|"Signed upload"| Storage
    Worker -->|"Process media"| Storage
```

The admin browser calls the NestJS admin endpoints through Cloudflare and Caddy. It does not read PostgreSQL directly. The overview omits some provider response arrows and operational connections for readability; add the connections listed in sections 4 and 5 to the full drawing.

## 3. Put business logic inside NestJS

Make **NestJS API** the largest application box. Draw three horizontal layers inside it:

| Layer | Label | Responsibility |
|---|---|---|
| Top | **API entry points** | REST controllers, admin endpoints, webhooks and the planned Socket.IO gateway; authentication, validation and request mapping |
| Middle | **Business modules** | Product decisions, eligibility checks, state transitions, pricing and money rules |
| Bottom | **Data and provider adapters** | Prisma/SQL and adapters for storage, OTP, RTC, payments and push |

Arrange the business modules in two rows:

| First row | Second row |
|---|---|
| **Auth and sessions — Built** | **Wallet and purchases — Planned** |
| **Users, profiles and host onboarding — Built** | **Ledger and billing — Planned** |
| **Discovery and availability — Extend** | **Chat and safety — Planned** |
| **Calls and matching — Planned** | **Payouts, KYC and admin — Extend/Planned** |

These boxes describe responsibilities within one codebase. They are not independently deployed services. The admin group has existing login and host-review functionality; payout and financial KYC operations still require implementation. Current profile, onboarding and availability functionality should be extended rather than rebuilt.

An ordinary request passes through these layers:

```text
Controller → Application service/use case → Repository/adapter → PostgreSQL or provider
```

For example, a call controller accepts a request. The call application service checks account eligibility, blocks, host availability, balance and pricing. Repositories persist the result. The RTC adapter creates or controls the room.

Place these rules beneath the API box:

- **All money changes go through LedgerService.** Wallet credits, call charges, host earnings, refunds and payout holds use the same financial entry point.
- **The API and worker reuse the same business rules.** A separate worker process does not require a second implementation of billing or ledger rules.
- **PostgreSQL is authoritative for money and durable call state.** Valkey coordination and scheduled jobs cannot authorize a conflicting spend or duplicate credit.

### What goes in the worker box

List **media processing, call timeouts, billing triggers, reconciliation, notification delivery and retention**. Mark existing media processing separately from planned financial and call jobs.

Draw **BullMQ as a library used by the API and worker**, with queue data stored in Valkey. It is planned, not an additional server. The current media jobs already claim durable work from PostgreSQL using leases and retries.

Draw the planned outbox inside PostgreSQL. Business changes and their durable events commit together. The worker reads the outbox and dispatches retryable work. Queued consumers remain idempotent, and reconciliation can recreate missing scheduled work from durable state.

## 4. Connect providers to their owning modules

Keep provider boxes outside the Oracle VM boundary. Group them by function instead of placing them in a single login-to-payment chain.

| Provider | Connect to | Arrow label and meaning |
|---|---|---|
| **2Factor** | Auth adapter | Backend sends an OTP delivery request; 2Factor sends SMS to the user's phone |
| **Firebase App Check** | Flutter and the API authentication boundary | App obtains an attestation token; the API validates it |
| **Google Play / Apple** | Wallet and payment adapters | App performs a store purchase; backend verifies purchase evidence |
| **Store notifications** | Cloudflare, Caddy and API webhooks | Purchase changes and reversals enter through authenticated/verified notification handlers |
| **FCM / APNs** | Notification adapter and worker; then Flutter | Incoming-call wake-ups and other notifications |
| **Google Vision** | Media processing | Image moderation; proposed escalation for borderline video samples |
| **Object storage** | Uploads adapter, media worker and authorized clients | Sign uploads, read, process, publish and delete files |
| **Finance / bank transfer** | Admin payout workflow | Human transfer execution and recording of a bank reference |

Use **Google Play and Apple as the planned purchase path**. Put an optional gateway such as Razorpay in a separate **Future / conditional** area. Enabling another purchase path requires a provider and platform-policy decision; this drawing does not select or enable one.

Keep **manual host payouts** visible in Q1. A withdrawal request, an approved payout, a bank transfer and confirmed settlement are separate states. Do not represent them as one immediate wallet-to-bank action.

### Storage boxes

Under the external object-storage group, draw four distinct buckets corresponding to the current storage configuration:

1. **Public assets:** approved public presets and other explicitly public files.
2. **Quarantine:** original uploads awaiting processing.
3. **Private avatars:** approved user photos accessed through backend authorization.
4. **Private verification videos:** restricted reviewer access and retention controls.

The current remote implementation uses R2 for these buckets. The newer architecture plan names Oracle Object Storage for future financial KYC. Keep **Private KYC/evidence storage — planned** as a separate annotation until its location, provider and retention rules are settled. Host video verification and financial KYC are different workflows.

Public assets may use the CDN. Private avatars and verification media retain their existing access rules; do not draw every photo as publicly accessible.

## 5. Separate API, media and file traffic

Use three visibly different paths:

| Path | Route | What travels on it |
|---|---|---|
| **API/control traffic** | Flutter or admin browser → Cloudflare → Caddy → NestJS | Login, profiles, discovery, call commands, wallet requests, webhooks and application events |
| **Live media** | Flutter ↔ LiveKit/TURN | Audio and video |
| **File upload** | Flutter → object storage, using a backend-issued signed URL | Avatar and verification upload bytes |

The API authorizes calls and issues scoped RTC tokens. LiveKit carries the media. LiveKit's own signaling endpoint uses HTTPS/WSS, while its media connectivity requires suitable UDP/TCP/TURN handling. Keep that endpoint distinct from the application's Socket.IO endpoint. Ordinary HTTP proxying does not carry its UDP media traffic. See [LiveKit networking documentation](https://docs.livekit.io/transport/self-hosting/ports-firewall/).

For uploaded files, show a small preliminary arrow from Flutter to the API labeled **Request signed upload**. After direct upload, show **Complete upload** back to the API. The worker then scans and processes the stored bytes. Media becomes available only after the appropriate checks succeed.

Inside the PostgreSQL cylinder, list **users, sessions, host profiles, calls, payments, wallets, ledger, idempotency records and outbox**. Some are planned tables. Place implementation-status badges beside the groups rather than suggesting that all financial storage already exists.

### Operations strip

Put these boxes along the bottom of the overview:

- **GitHub Actions / image registry:** build once, then deploy a pinned artifact to the VM. Full application image deployment remains planned.
- **Monitoring and alerts:** VM resources, API failures and latency, database health, Valkey memory, job age, billing lag and RTC call quality.
- **Off-host backups and recovery:** scheduled backups, archived database logs where required, restore verification and storage retention. A disk or backup on the same VM does not cover VM loss.
- **Secret management:** environment-specific credentials, restricted database roles and signing keys. Show responsibility, never secret values.

The first VM is a shared failure boundary: losing it interrupts its API, worker, database and RTC services together. Backups and a rehearsed rebuild are launch requirements. Separate processes or containers alone do not provide independent availability.

## 6. Draw login on the second canvas

Use a sequence diagram with columns for **App**, **API/Auth**, **Valkey**, **2Factor** and **PostgreSQL**.

1. The app submits the phone number to the API.
2. Auth checks abuse limits, generates an OTP and reserves its challenge in Valkey.
3. The backend asks 2Factor to send the SMS.
4. The user receives the SMS and submits the code to the backend.
5. The backend verifies the challenge and persists the user, device and session in PostgreSQL.
6. The backend returns access and refresh tokens plus the current onboarding/session state.

Add **App Check validation** at the API boundary. Label OTP generation and verification as backend responsibilities. Show 2Factor as delivery rather than as the owner of Dilki sessions.

## 7. Draw calling and billing

Use columns for **Caller**, **API**, **PostgreSQL/Ledger**, **Host**, **LiveKit** and **Worker**. Include the push provider as a side note for background invitations.

1. The caller requests a call with a retry-safe idempotency key.
2. The API checks account eligibility, blocks, host availability, balance and pricing.
3. PostgreSQL records the call and prevents conflicting active calls. Persist the applicable price snapshot.
4. The host receives an invitation through application events and, when needed, a native push wake-up.
5. The host accepts; the API issues scoped room tokens.
6. Both apps connect to LiveKit.
7. Confirmed connection starts server-controlled billing according to the agreed charging policy.
8. The worker triggers each due charge through LedgerService. PostgreSQL deduplicates each call/minute charge and commits its financial entries atomically.
9. Ending, disconnecting or exhausting the allowed balance updates durable call state and stops further billing. Server-side room control enforces termination when required.
10. Reconciliation checks call state, billing records and ledger totals after failures or delayed events.

Draw **minute trigger** and **financial transaction** as separate steps. A repeated or delayed trigger must not create a second charge. Keep connection grace, reconnect timing, price bands and refund rules configurable until the product decisions are settled.

For video, draw the moderation worker as an additional subscriber to the LiveKit room. Safety events return to the backend, which applies warnings, restrictions or termination. Moderator connections must be distinguished from human participants when handling call lifecycle events.

## 8. Draw purchases and refunds

Use columns for **App**, **Store**, **API**, **PostgreSQL/Ledger** and **Worker**.

1. The app requests available diamond bundles and performs the store purchase.
2. The app sends purchase evidence to the API.
3. The backend verifies that evidence with the store and validates its association with the intended account and product.
4. One database transaction records the verified purchase and credits diamonds through LedgerService.
5. Duplicate evidence or retried requests return the existing result without another credit.
6. The purchase acknowledgement/consumption or completion step follows the platform-specific implementation.
7. Store notifications and reconciliation handle pending purchases, refunds, reversals and later changes.

Keep **Purchase pending**, **Verified**, **Credited** and **Reversed** visible as distinct states. A client success screen is not sufficient evidence to credit a wallet.

## 9. Draw manual host payouts

Use columns for **Host app**, **API**, **PostgreSQL/Ledger**, **Admin/Finance** and **Bank**.

1. The host submits a withdrawal request after the required KYC and sensitive-action checks.
2. The API validates the request, snapshots the relevant conversion/fees and holds the earnings through LedgerService.
3. The withdrawal enters an approval workflow with the required admin permissions and audit evidence.
4. Finance executes the bank transfer manually and records its reference.
5. Confirmed settlement completes the withdrawal. An unresolved transfer stays pending while it is investigated.
6. A confirmed failed transfer releases or reverses the held funds exactly once.

Future automated payout providers can replace the manual execution step while keeping the withdrawal state machine and ledger rules.

## 10. Add first-two-month traffic assumptions

Place a card beside the overview titled **Planning assumptions — replace with observed usage after launch**.

The owner selected a lean launch of about 1,000 registered accounts. The usage rates below are a proposed scenario derived for sizing; they are not a marketing forecast or a capacity benchmark.

| Measure | Working assumption | Basis |
|---|---:|---|
| Registered accounts | 1,000 | Selected lean launch target |
| Daily active accounts | 200 | Assumed 20% daily activity |
| Paying callers per day | 100 | Assumed half of daily active accounts initiate paid calls |
| Calling per paying caller | 10 minutes/day | Proposed usage assumption |
| Total call minutes | 1,000/day | 100 callers × 10 minutes |
| Average call duration | 5 minutes | Proposed usage assumption |
| Calls started per day | About 200 | 1,000 call minutes ÷ 5 minutes |
| Busiest-hour share | 20% of daily call minutes | Proposed concentration assumption |
| Average calls active during that hour | About 3–4 | 200 call minutes ÷ 60 minutes |
| Short peak in simultaneous calls | About 10 | Roughly three times the busy-hour average |
| Peak application socket connections to plan for | 100 | Conservative planning budget; not derived from call concurrency |

Daily call minutes count each call once. RTC participant-minutes count each connected participant separately. A two-person call has two human RTC participants, and a video moderator adds another connection. Application sockets and RTC participant connections are separate measures.

The older [architecture.md](architecture.md) contains a larger launch envelope of 1,000–5,000 registered accounts, 500 sockets and 100 simultaneous calls, followed by higher growth targets. Keep those as an alternative growth scenario. Do not combine them with this lean scenario or label them as tested capacity.

### Validation card

Place a second card titled **Validate before launch** next to the assumptions:

| Dimension | Proposed validation target |
|---|---|
| Application sockets | 200 simultaneous authenticated connections |
| Live calls | 20 simultaneous two-person calls |
| HTTP API | 50 requests/second with a realistic request mix and production-like limits |
| Combined workload | Media processing and applicable moderation running during API and call tests |
| Failure behavior | Duplicate purchase events, delayed notifications, expired/reclaimed leases, worker restarts and billing recovery |
| Financial correctness | No duplicate credit or charge; ledger and recorded balances reconcile |

These are test targets, not proven VM capacity. Validate voice, video and TURN fallback separately. Include realistic upload sizes, presence renewal, photo reads, storage latency, callback delivery and background notification behavior. Use controlled provider fakes or sandboxes where appropriate rather than generating real SMS sends or charges at load-test rates.

Record API latency/error rate, database connection pressure and lock waits, job/billing lag, RTC CPU/network usage and call quality. Set acceptance thresholds before running the test and publish the measured result with the actual VM size and codec settings. LiveKit provides [load-testing and benchmarking tools](https://docs.livekit.io/transport/self-hosting/benchmark/).

## 11. Draw scaling on the third canvas

Title the canvas **Growth after the first two months — scale from measurements**. Keep the business modules unchanged and show how deployment boundaries can move. The next step depends on the bottleneck and reliability requirements rather than the calendar alone.

| Observed trigger | Change to draw | What remains shared |
|---|---|---|
| Media traffic or moderation competes with API/database resources | Move LiveKit and heavy moderation onto separate machines | The same API, call records and ledger rules |
| Background jobs accumulate | Add worker processes with separate concurrency budgets for billing, media and notifications | Durable database state and the applicable shared queue |
| API latency rises under measured load | Add a load balancer and a second API instance | PostgreSQL, Valkey and provider integrations |
| Database resources or recovery requirements exceed the shared VM | Move PostgreSQL to a dedicated or managed database | The schema, transactions and business interfaces |
| One LiveKit node approaches its tested workload limit | Add RTC nodes using LiveKit's documented cluster coordination | Application-level call identity and token authorization |

### Suggested growth layout

```text
Clients
  │
Cloudflare
  │
Load balancer / ingress
  ├── API instance 1
  ├── API instance 2
  └── Admin frontend

Shared private data services
  ├── PostgreSQL primary
  └── Valkey

Independent worker capacity
  ├── Billing / reconciliation workers
  ├── Media / moderation workers
  └── Notification workers

Independent RTC capacity
  ├── LiveKit / TURN node 1
  └── Additional RTC nodes when validated demand requires them

External services
  └── Object storage, providers, off-host backups and monitoring
```

Connect every API and worker instance to the relevant shared data services using private networking. Keep financial decisions and ledger writes on the authoritative PostgreSQL primary. Review aggregate database connection limits when adding processes.

For multiple API instances, configure Socket.IO message forwarding. If HTTP long-polling is enabled, configure session affinity; a WebSocket-only deployment has different routing requirements. See [Socket.IO multi-node deployment](https://socket.io/docs/v4/using-multiple-nodes/).

For RTC growth, follow LiveKit's documented shared coordination requirements and test the chosen datastore compatibility. Drain active rooms during deployment instead of terminating their node immediately. See [LiveKit distributed deployment and draining](https://docs.livekit.io/transport/self-hosting/distributed/).

Separate machines provide resource isolation; availability also requires appropriate redundancy, health checks, recovery procedures and tested failover behavior. Preserve off-host backups and restore drills at every stage.

## 12. Review the finished drawing

Before sharing the diagram, check these details:

- The title identifies the release scope and planning horizon.
- Flutter and the admin browser appear as clients; 2Factor appears beside Auth as an external delivery provider.
- Business modules sit inside NestJS rather than appearing as separate deployments.
- The API and worker share business rules while running as separate processes.
- PostgreSQL owns durable calls, payment records, ledger entries and the planned outbox.
- Valkey's current and planned responsibilities are distinguishable. Its current global rate-limit use makes it an API availability dependency.
- Audio/video follows the LiveKit path; uploads use signed storage access; private media retains authorization controls.
- Store purchase verification and manual host payout execution are separate flows.
- Current functionality, planned components and proposed hosting placement carry clear status labels.
- Traffic assumptions and validation targets are visibly separate from measured capacity.
- CI/CD, secrets, monitoring, alerts, off-host backups and recovery are present in the launch view.
- Growth adds capacity around the same modules and preserves financial correctness.

This file is a drawing and planning guide. The illustrative traffic scenario and Mermaid sketch have not been load-tested. They do not certify production deployment or server capacity.
