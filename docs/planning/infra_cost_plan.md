# Dilki: Infrastructure, Third-Party Services and Cost Plan (24 months)

| Field | Value |
|---|---|
| Status | Draft for review. Planning estimates only. Nothing in this file has been purchased, registered, approved or deployed. The Q1 architecture in section 0 (one Compute Engine VM plus Cloud SQL) was agreed with the project owner on 2026-10-14; the client's sign-off is not recorded yet. `architecture.md` and `env_setup.md` still describe Cloud Run + Cloud SQL and have not been edited |
| Version | v3.1, 2026-10-14. Supersedes v3 and v2, written earlier the same day. Main change: the Q1 architecture is locked as one Compute Engine VM plus Cloud SQL (stack B2); stack B (Postgres on the VM) stays as the lowest-cost variant. New: section 2.10 (portability and exit plan) and sections 9.5 to 9.7 (traffic spikes, money controls and security, queue rules). All stacks are priced on-demand with commitments shown separately. The Agora and Cloudflare TURN figures are corrected. Section 3.2 lists every correction; Appendix A keeps the v2 results |
| Written | 2026-10-14 |
| Inputs | Every file in `docs/` (PRD, architecture, env_setup, launch_phase, tasks, memory, ADR-0001, design.md, the three design briefs and the shared rules, and the design set's README and HANDOFF), plus the visible text of all 499 SVG frames across 58 screens in `design_tasks/frndu-design/design`, plus three pasted AI summaries that section 3 checks claim by claim: a first chat (VPS-first advice, an Oracle Free database idea and a "new audit" document), a spike plan with billing charts, and portability advice. The audit document and the charts were not available; rows about them rely on how the pasted text described them |
| Prices | Vendor pages read on 2026-10-14 (links in section 13 and Appendix B). Anything that could not be read, or came from a third-party mirror, is marked "Est." or "third-party" |
| Conventions | ₹88 per $ (same as `architecture.md`). USD prices exclude 18% GST (claimable as input credit if you are GST-registered; confirm with your CA). L = lakh (₹1,00,000). "Base" = the planning case, see section 1. Month 1 = January 2027, the first full month after the Dec 27, 2026 launch. Phase names follow ADR-0001: Launch (Oct 7 to Dec 27, 2026), Retain (Dec 28, 2026 to Mar 31, 2027), Grow (Apr 1 to Jun 30, 2027). The client's Q1, Q2 and Q3 are the retired names for these three phases |
| Not in the totals | Store fees, GST/TDS, people (verification reviewers, moderators, support, engineering time), marketing, legal. Section 1.4 shows how large those are next to infra |
| Related | `architecture.md` (§6, §10, §12, §13, §15, §16, §17, §20), `env_setup.md`, `launch_phase.md`, `tasks.md`, `PRD.md`, `adr/0001-launch-date-and-phase-naming.md` |

Contents: 0 The answer on one page. 1 How the numbers were built. 2 The hosting decision and exit plan. 3 Claim ledger and corrections. 4 Calls. 5 Everything to buy. 6 Backend resources to create. 7 Razorpay, RazorpayX and ID verification. 8 Credits and programs. 9 Phase plan, gates, triggers and playbooks. 10 What changes in the other docs. 11 Gaps found while reading the design frames. 12 What is verified and what is not. 13 Sources. Appendix A: v2 results (superseded). Appendix B: price book.

---

## 0. The answer on one page

### Q1 architecture (agreed 2026-10-14)

The project owner approved this shape on 2026-10-14. The client has not signed off yet (decision 2). "Q1" is the client's name for the Launch phase (ADR-0001 retired the Q names). The shape is meant to carry the Launch and Retain phases and most of Grow.

Agreed on 2026-10-14:
1. Lock the shape in the table below for the Launch and Retain phases.
2. Use managed Postgres (Cloud SQL) instead of Postgres on the VM.
3. Defer the Cloudflare Realtime test to after launch, behind `RtcProvider`.
4. Buy LiveKit Ship before the Dec 10 store submission, so reviewers and beta testers do not hit the Build caps.
5. Add the portability section and drill (section 2.10), and move the credit checkpoint from Feb 15 to Jan 20.

Build locally, start the GCP trial on Nov 23, and run the Launch phase on one Compute Engine VM in Mumbai (asia-south1) under Docker Compose, with the database on Cloud SQL for PostgreSQL. Put Cloudflare, LiveKit Cloud and Firebase's free services around it. Use the $300 trial and the $2,000 Start-tier credit on the VM and Cloud SQL. `architecture.md` and `env_setup.md` still describe Cloud Run + Cloud SQL; section 10 lists what changes.

On the original question, "rely on GCP for everything, or a VPS from day 1?": neither. GCP supplies one VM, a managed Postgres, storage buckets and Firebase's free services. Everything else is vendor-neutral (Compose, plain Postgres, LiveKit, Cloudflare), so the stack can move to a cheaper VPS after the credits are spent. A GCE VM is still a self-managed server. It runs the same Docker stack as a VPS; GCP is chosen for the credits and the managed database beside it, and the team keeps the OS, deploy and backup chores. Section 2.10 gives the exit plan, including what does not move by itself.

```text
  Flutter app (the admin site uses the HTTPS path only)
      |                  |
      | HTTPS, WSS       | WebRTC media (audio, video at 540p / 800 kbps)
      v                  v
  Cloudflare Free     LiveKit Cloud (Ship in prod; Build in dev and staging)
  (DNS, proxy, WAF)        ^
      |                    | tokens, webhooks, hidden moderator
      | origin pull        |
      v                    |
  +----------------- GCE VM dilki-prod (asia-south1) -----------------+
  |  Docker Compose                                                   |
  |    caddy --> dilki-api (NestJS, ROLE=all)                         |
  |              REST, WebSocket, 1-second billing tick, pg-boss      |
  |              dilki-moderation (Python + ONNX, CPU-limited)        |
  |              redis (ephemeral data only)                          |
  |              dump job: nightly pg_dump, encrypted, to R2          |
  +----------------------------------|--------------------------------+
                                     | private IP, TLS
                                     v
                    Cloud SQL Postgres 16 (non-HA, PITR 7 days)
                    the only source of truth for money
                    (the pg-boss queue lives here too)

  Beside it: GCS (private and KYC files), R2 (public images, nightly dumps),
  Secret Manager, Cloud KMS, Artifact Registry, Pub/Sub (Play notifications),
  Vision, Firebase (FCM, App Check, Crashlytics), 2factor.in (OTP), Sentry
```

What is locked for the Launch and Retain phases:

| Layer | Decision | Launch size | Changes when |
|---|---|---|---|
| Application | NestJS modular monolith in one container, `dilki-api`, `ROLE=all`: REST, the WebSocket gateway, the 1-second billing tick and the pg-boss workers (`architecture.md` §13). Flutter app | 1 container | Split `dilki-worker` out when the billing tick lags above 3 s (about month 6) |
| Compute | Compute Engine VM `dilki-prod` in asia-south1 under Docker Compose, built from an instance template, reserved external IP, automatic restart and live migration on | e2-standard-2 (2 vCPU / 8 GB), 40 GB boot disk | e2-standard-4 when CPU p95 is above 60% for a week; a second VM for moderation near month 6 |
| Database | Cloud SQL for PostgreSQL 16, private IP and TLS only, automated backups with point-in-time recovery (7 days), non-HA. Plain Postgres: no Cloud SQL-only features | db-custom-1-3840 (1 vCPU / 3.75 GB), 20 GB | 2 vCPU / 50 GB at month 3; HA on the triggers in section 9.4 |
| Cache | Redis in Compose, ephemeral data only (presence, rate limits, locks, cache). Nothing in Redis is the only copy of anything | 256 MB | 1 GB at month 6 |
| Queue | `pg-boss` on the same Postgres, with its own small connection pool (section 9.7) | n/a | Revisit only if queue depth grows |
| Edge | Cloudflare Free (DNS, proxy, basic WAF) to Caddy on the VM. The firewall opens 80 and 443 to Cloudflare ranges; `X-Edge-Secret` check. Cloudflare Tunnel is tried in staging. No GCP load balancer | n/a | A load balancer only when a second API VM exists (Year 2) |
| Calls | LiveKit Cloud behind the `RtcProvider` interface: Build in dev and staging, Ship in prod. Video capped at 540p / 800 kbps. A fake RTC provider for load tests | Ship, $50 | Scale on the trigger in section 9.4; own media nodes on the trigger in section 4.4 |
| Files and keys | GCS (Mumbai) for quarantine, private and KYC files; R2 for public images behind the Cloudflare CDN. Secret Manager, Cloud KMS `dilki-pii`, Artifact Registry, Pub/Sub for Play notifications, Vision SafeSearch | Buckets with lifecycle rules | n/a |
| Backups | Cloud SQL automated backups and PITR for recovery. A nightly encrypted `pg_dump` to R2 as the off-Google, portable copy. Both are tested: a weekly restore of the dump and a monthly PITR clone (gate 1) | n/a | n/a |
| Auth and abuse | Firebase Phone Auth in dev only. 2factor.in send-only route in prod and a second SMS vendor, Firebase App Check, a daily SMS cap, per-phone and per-device limits in the app | n/a | n/a |
| Observability | Cloud Logging and Monitoring through the Ops Agent, uptime checks, Sentry, Crashlytics, Docker log rotation | Free quotas | n/a |
| Environments | Local Docker. Staging in project `dilki-stg`: an e2-small VM and a Cloud SQL db-g1-small, both stopped when idle. Prod in project `dilki-prod` | Staging about $17 a month at launch (Est.) | Staging VM full time from month 6 |
| Money rules | Server-authoritative billing, an append-only ledger, idempotency keys, daily reconciliation, manual payouts at launch with a hold period and caps (section 9.6) | n/a | Payout automation in Grow |

Not in Q1: a second API VM, a load balancer, an HA database, a read replica, self-hosted LiveKit, Cloudflare Realtime, Kubernetes, a message broker. Each has a trigger in section 9.4 or a reason in section 2.6.

### Why this architecture, and the conditions

1. Credits attach to GCP, not to managed services. A VM and Cloud SQL on GCP use the same $300 trial and $2,000 Start-tier credit; DigitalOcean gets none. The credits are worth up to about ₹2.0L, about ₹1.9L of it landing in Year 1.
2. State stays out of the VM. Money lives in Cloud SQL, Redis holds only ephemeral data, and a nightly encrypted dump goes to R2. The VM can be lost and rebuilt from the instance template without losing ledger rows, and a second VM later needs no data move. Cloud SQL adds about ₹5.7K a month at launch. Credits absorb it, and it shortens the Start-credit runway by about five weeks (to about Jul 11 instead of about Aug 15 with Postgres on the VM).
3. The VM is chosen for fit and exit cost, not for price. Once both designs use Cloud SQL, the core costs are close: ₹13.8K against ₹16.0K a month at launch, and a gap of ₹2K to 4K a month like-for-like through month 6 (section 2.4). v3's claim that Cloud Run costs about twice as much compared it with Postgres on the VM, and is withdrawn. What the VM does give: sockets that are not cut at 60 minutes (Cloud Run ends WebSockets at the request timeout), a static egress IP without Cloud NAT, no global load balancer (Cloud Run custom-domain mapping is Preview and excludes Mumbai, T-17), Redis in Compose instead of Upstash, the same Compose file from laptop to production, and an exit to a VPS that is a redeploy rather than a re-platform. Cloud Run + Cloud SQL stays a fair alternative if nobody can own OS chores.
4. GCP's always-free tier cannot run this stack. The API holds WebSockets and runs a 1-second billing loop, so Cloud Run bills instance-seconds, not requests (about ₹4.6K per always-on vCPU / 1 GiB). The free request quota is irrelevant. Credits are what matter.
5. Credits cover GCP spend from Nov 23 to about Jul 11, 2027 if the Start tier is approved. The $300 trial is gone about Jan 31 (day 69), not after 90 days, because Cloud SQL adds to the burn. Upgrade to a paid billing account by about Jan 15. The $2,000 Start credit lasts to about Jul 11, when the first real GCP bill arrives (about $434, ₹38K). If the Start tier is declined, GCP cash starts in February at about ₹20K a month, so the Start-tier decision is a checkpoint on Jan 20 (section 2.10).
6. Media is the bigger lever. LiveKit Cloud is ₹4.4K at launch and ₹44.5K at month 6 at the 800 kbps cap, and the cap alone is worth about ₹3L in Year 1. LiveKit Cloud charges $0.10 to $0.12 per GB; an India-region VPS overage is about $0.01 per GB. Self-host the media server only, once the LiveKit bill passes about ₹1.5L a month for two months (section 4.4). Cloudflare Realtime and Agora were checked and are not better today (section 3.1, rows 16 to 18).
7. Infra stays a small share of bookings. At the PRD's placeholder prices (₹36 voice, ₹72 video per minute) it is 0.3% to 1.1% of bookings on this plan. At India-market prices (about ₹8 a minute) it is 1.8% to 7.3%. After the 15% store fee the platform keeps about 15 points of bookings, so infra can still take a large share of margin early. Price per minute (T-13) decides how hard to chase savings.
8. Nothing is deployed yet (`tasks.md` T-10 and T-35 say so), so the switch from the documented design costs documentation and scripts, not rework. The client's sign-off is needed before Nov 20, when T-10 and T-19 are due. Section 10 lists the edits to the other docs.

Condition. The plan assumes a named person owns the VM, the dump job and the restore drills, plus a deputy (`tasks.md` T-29 already asks for this). At ₹1,200 an hour, the VM costs less than Cloud Run + Cloud SQL only while its extra chores stay under about 2 hours a month at launch, about 1 at month 3 and about 13 at month 6 (section 2.4; the month-6 figure includes Cloud Run's HA database, like-for-like it is about 3). The chores will probably exceed that in the first weeks while the scripts are written. So the VM is a choice for fit and exit, not for savings. With no owner, keep Cloud Run + Cloud SQL as documented.

Database alternatives. Postgres in the same Compose file (stack B, with WAL-G, a nightly copy to R2 and a weekly restore test) saves about ₹6K a month at launch and ₹6.3K at month 6. It is acceptable only with a named owner, a passed restore test and the client's written acceptance, because it ties the money tables to one disk that the team backs up itself. A shared-core Cloud SQL instance (db-g1-small, about ₹3.2K a month) is not recommended for production because it has no SLA. The application code is the same in every case, because all of them are plain Postgres.

### Monthly bill, Base case (₹ per month, all-in)

All-in = core infrastructure + LiveKit Cloud (800 kbps cap; own media nodes from month 15) + SMS + host payout fees + Vision + Sentry and tools. It excludes people, store fees, GST and TDS. Every stack is priced on-demand; 1-year commitments are shown on their own line.

| Stage | Calendar month | Call-min / month | A: Cloud Run + Cloud SQL (repo docs) | B2: VM + Cloud SQL (agreed) | B: VM with Postgres on it | C: DigitalOcean droplets |
|---|---|---|---|---|---|---|
| Launch (month 1) | Jan 2027 | 36K | 23.1K | 20.9K | 14.8K | 13.5K |
| Month 3 | Mar 2027 | 120K | 50.5K | 49.0K | 37.4K | 35.0K |
| Month 6 | Jun 2027 | 450K | 1.15L | 99.4K | 93.1K | 84.4K |
| Month 12 | Dec 2027 | 1.2M | 3.35L | 3.24L | 2.80L | 2.65L |
| Month 24 | Dec 2028 | 3.6M | 5.19L | 5.13L | 4.31L | 3.65L |

With 1-year commitments from the month-12 stage (VMs -37%, Cloud SQL -25%, Cloud Run -28%), month 12 and month 24 read: A 3.03L and 4.37L, B2 2.84L and 4.13L, B 2.49L and 3.47L. Stack C has no commitment line.

Stack A's month-6 figure includes an HA database and B2's does not. With HA, B2 at month 6 would be about ₹1.12L. The bill keeps rising to a peak in month 14 (B2 ₹4.28L) because LiveKit Cloud is still on Scale, then drops by about ₹1.4L when the media server moves to own nodes in month 15 (Base). Details in section 2.3.

### Year totals (₹ lakh, infra and vendors only)

| Stack | Year 1 | Year 1 after trial and Start credits | Year 1 after the trial only | Year 2 on-demand | Year 2 with 1-year commitments | Media in Year 1 |
|---|---|---|---|---|---|---|
| A: Cloud Run + Cloud SQL | 18.4 | 16.5 | 18.3 | 49.6 | 42.5 | 7.3 |
| B2: VM + Cloud SQL (agreed) | 17.2 | 15.3 | 17.1 | 48.6 | 39.9 | 7.3 |
| B: VM with Postgres on it | 15.0 | 13.1 | 14.8 | 40.8 | 33.7 | 7.3 |
| C: DigitalOcean droplets | 14.0 | 14.0 | 14.0 | 35.7 | n/a | 7.3 |

Stack C gets no Google credits. About ₹1.9L of credit lands in Year 1 (calendar 2027); the rest covers Nov and Dec 2026. Year 1 is on-demand for every stack; commitments start at the month-12 stage and so affect Year 2. Accuracy is about plus or minus 15%. Months 12 and 24 rest on extrapolated DAU. Media is about 40% to 50% of Year 1. These totals are not comparable with v2 section 2.3, which also priced engineering time, and stack A's v3 figures (17.3 and 42.5) already included commitments (section 3.2).

### The client's four options

| Client option | Verdict | Reason | Core at launch (all-in), per month |
|---|---|---|---|
| 1. GCP with $300 trial then $2,000 | Take the credits. Use them on a VM plus Cloud SQL rather than on Cloud Run | The credits (about ₹2L, 11% of Year 1) apply to a VM and Cloud SQL as well. Once the database is Cloud SQL on both sides, Cloud Run costs about the same (core ₹16.0K against ₹13.8K), but it needs a load balancer, NAT and Upstash and ends WebSockets hourly | A ₹16.0K (₹23.1K); B2 ₹13.8K (₹20.9K) |
| 2. VPS, "24,000 upfront" | Right shape for the exit. No prepay is needed. Fallback if the Start tier is declined | Cheapest on list price but forfeits up to ₹2L of credits. Section 2.10 is the plan for moving there | C ₹6.3K (₹13.5K) |
| 3. Cloud SQL, Cloud Run functions and Firebase OTP on a VPS, FCM and the rest on GCP | The agreed architecture: a VM on GCE with Cloud SQL | Read as a fixed machine plus Google's managed database and free edges, it is one VM. Skip a cross-provider Cloud SQL link. Firebase Phone Auth costs $0.07 per SMS in India (`architecture.md` §9.1), so keep it for dev and use 2factor.in in production | B2 ₹13.8K (₹20.9K) |
| 4. AWS or others, minimal cost, easy to manage | Works, no advantage while Google credits last. Fallback if Google credits are declined and the team prefers RDS | Lightsail + RDS is about $73 a month at launch against $157 for the agreed GCE stack, but the credits cover the gap until about Jul 11, 2027 if the Start tier is approved. AWS credits are smaller ($100 + $100 over 6 months, Activate Founders $1,000), and Firebase already puts you in Google | E ₹6.4K (₹13.5K) |

### What to build when

| When | Phase | Build and do | Cost per month (agreed stack B2) |
|---|---|---|---|
| Oct 14 to Nov 22 | Dev | Local Docker for everything. Write the production Compose file, Caddy config, the dump-and-restore scripts, the instance template and a fake RTC provider for load tests now. Long-lead paperwork: legal entity and GST, DLT, domain, startup-program applications, 2factor.in quote. Record the client's sign-off and name the ops owner | ₹0; one-time about ₹26K to 29K |
| Nov 23 to Dec 6 | Prove it (staging) | GCP trial, small staging VM and Cloud SQL, the spike acceptance test (gate 10), 540p call tests on mid-range phones, restore drill, portability drill on a throwaway VPS (gate 9) | ₹0 cash (trial) |
| Dec 7 to Dec 27 | Launch | Production VM and Cloud SQL, Cloudflare in front, LiveKit Ship by Dec 10, 2factor.in live, go/no-go gates by Dec 22 | About ₹21K at month 1 (₹6K to 7K of it cash while credits last) |
| Dec 28 to Mar 31 | Retain | Operate and measure. Replace the assumptions in section 3.3 with data. Upgrade GCP to paid by about Jan 15. Start-tier decision and stay-or-go checkpoint on Jan 20. Cloud SQL to 2 vCPU at month 3 | About ₹49K at month 3 |
| Apr 1 to Jun 30 | Grow | Move moderation to a second VM. Cloud SQL 2 vCPU / 100 GB (HA if triggered). LiveKit Ship to Scale (month 5 in Base). Stay-or-go decision in June | About ₹99K at month 6 |
| Jul to Dec 2027 | After Grow (months 7 to 12) | Start credit ends about Jul 11. Resize and split on the triggers in section 9.4. Buy 1-year commitments in months 9 to 12 only if staying. Watch the self-hosting trigger (first met in month 13 in Base). Ask LiveKit for an Enterprise quote | About ₹1.28L at month 7 rising to ₹3.2L at month 12 |
| 2028 | Year 2 (months 13 to 24) | Self-host LiveKit when the trigger fires (month 15 in Base). HA Cloud SQL plus a read replica. Second API VM behind a load balancer. A recovery region | About ₹3.8L to 4.3L at months 13 to 14, ₹2.9L at month 15, ₹5.1L at month 24 |

Do not build before its trigger: Kubernetes, multi-region, read replicas, self-hosted media, an HA database, a chat vendor. Section 9 has the full plan, the go/no-go gates, the triggers and the spike, money and queue playbooks.

### Verified facts that change the current docs

| # | Finding | Effect |
|---|---|---|
| 1 | After a trial account is upgraded, the remaining credit is kept until it expires ([Google FAQ](https://cloud.google.com/signup-faqs)). Unspent trial credit expires at day 90 | Resolves `tasks.md` T-08. Upgrade before the credit runs out; do not wait for day 90 |
| 2 | On the Cloud Run + Cloud SQL design, $300 lasts about 9 weeks (gone about Jan 26), not 90 days. On the agreed VM + Cloud SQL plan it is gone about Jan 31 (day 69). Only with Postgres on the VM does it last to about Feb 21. v2 said Jan 17 to 20 | Upgrade to a paid billing account by about Jan 15 on the agreed plan (about Jan 5 on Cloud Run), with budget alerts, or prod shuts down |
| 3 | Start tier is $2,000, valid 12 months, needs a company founded within 24 months, a working MVP, no credits beyond the trial, and "plans to seek venture funding soon" ([Google](https://cloud.google.com/startup/pre-funded)). Its free Workspace perk needs a domain not on paid Workspace in the prior 31 days | Apply in December with the beta live. Do not buy Workspace before applying |
| 4 | LiveKit Startup Program: Scale plan fee waived for a year plus $10K credits ([LiveKit](https://community.livekit.io/t/introducing-the-livekit-startup-program-your-whole-stack-on-us/2074/1)) | Apply now. Could cover most of the Year-1 media spend (₹7.3L at the 800 kbps cap). Eligibility rules are not published on the pages that could be read |
| 5 | Cloudflare for Startups: $10K credits for bootstrapped companies, no funding minimum, includes Pro/Business plans and WAF ([Cloudflare](https://www.cloudflare.com/forstartups/)) | Cloudflare Pro ($25 a month) is not needed at launch; R2 credits |
| 6 | The month-6 target (500 concurrent calls) needs about 1,250 LiveKit connections; Ship allows 1,000 ([LiveKit pricing](https://livekit.com/pricing.md)). The Base case needs only about 129 at month 6 and moves to Scale in month 5 because of data volume | Scale plan, the Startup Program, or self-hosting before month 6 if the 500-call target is actually reached |
| 7 | Google Play India is still 15% on the first $1M a year, then 30%. The new 10% + 5% structure covers US/EEA/UK first ([Play Console help](https://support.google.com/googleplay/android-developer/answer/112622)). Apple Small Business Program is 15% ([Apple](https://developer.apple.com/app-store/small-business-program/)) | Store billing only at launch is right. A Razorpay route on Android saves about 1.6 points at best, so skip it |
| 8 | RazorpayX Lite is closed to new merchants; new accounts need a Current Account ([Razorpay docs](https://razorpay.com/docs/razorpayx/payout-overview/)) | Start the Current Account application early; it is a bank process |
| 9 | Upstash pay-as-you-go is $0.20 per 100K commands ([Upstash](https://upstash.com/pricing/redis)). At about 200 commands per DAU per day (estimate, covering counters, locks and cache), month 6 reaches about 45M commands, roughly $90 a month | Only relevant if Cloud Run is kept. Use the Fixed plan ($10 to $20), not pay-as-you-go. The agreed plan runs Redis in Compose |
| 10 | Play Integrity's default quota is 10,000 requests a day ([Android docs](https://developer.android.com/google/play/integrity/setup)) | Request an increase before launch, or App Check will start failing |
| 11 | `architecture.md` §17 omits three cost lines for the Cloud Run design: a load balancer for routing (T-17), a static egress IP for vendors that allow-list IPs, and staging after launch | About ₹3.3K a month at launch (ALB ₹1.8K + NAT ₹0.6K + staging ₹0.9K, Est.; v2 said ₹8.5K using $22, $45 and $30). On the agreed plan these become a static IP ($3.65), a small staging VM and a small staging database |
| 12 | The concurrent-call targets (100 / 250 / 500) are 10 to 25 times the load the Base case produces | Treat them as headroom for sizing, not as a budget basis |
| 13 | Cloud Run custom-domain mapping is Preview, Google calls it not production-ready, and asia-south1 is not on its supported-region list ([Google](https://docs.cloud.google.com/run/docs/mapping-custom-domains)) | Cloud Run in Mumbai needs a global external Application Load Balancer (about $18 a month for forwarding rules at US list price, plus data processing). `tasks.md` T-17 already records this |
| 14 | Cloud Run WebSockets are subject to the request timeout, at most 60 minutes. A static outbound IP needs VPC egress with all traffic through Cloud NAT and a reserved address | Clients must reconnect hourly. Cloud NAT costs about $6 to 15 a month, not $45 |
| 15 | The Cloud SQL SLA covers only HA instances; shared-core and single-zone instances are excluded ([Cloud SQL SLA](https://cloud.google.com/sql/sla)). A single standard Compute Engine VM has a 99.9% monthly uptime SLO for connectivity and disk access ([Compute Engine SLA](https://cloud.google.com/compute/sla)) | The agreed stack's non-HA Cloud SQL has no SLA, and the VM SLO does not cover Postgres or the app crashing. HA comes on a trigger (section 9.4). The application availability target (T-15, 99.9%) still needs a client decision |
| 16 | DigitalOcean managed Postgres: from Oct 15, 2026 for new accounts and Nov 30, 2026 for all accounts, Standard Edition no longer offers plans above 4 GiB or standby and read-only nodes. HA needs Advanced Edition, from $130 ([DigitalOcean](https://docs.digitalocean.com/products/databases/postgresql/details/pricing/)) | A DO droplet with DO managed Postgres is no longer a cheap HA path |
| 17 | Oracle Always Free: idle instances can be reclaimed, "out of host capacity" errors are documented, and the Free Tier FAQ states no SLAs, no Oracle Support for Always Free-only accounts, and possible suspension of accounts idle for 30 days ([Oracle](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm), [FAQ](https://www.oracle.com/apac/cloud/free/faq/)) | Fine for dev, staging and a restore-drill target. Not for money data |
| 18 | LiveKit's 540p preset is 960x540 at 30 fps and 800 kbps. At that cap a video call-minute moves about 13.1 MB downstream instead of 23.6 MB | About 30% lower LiveKit bill, about ₹3L in Year 1. Test quality on mid-range phones first |
| 19 | Cloudflare Realtime bills SFU and TURN egress at $0.05 per GB. The first 1,000 GB a month is free and shared by both, and traffic published into Cloudflare is free ([Cloudflare](https://developers.cloudflare.com/realtime/sfu/pricing/)). The RealtimeKit Flutter SDKs have been discontinued ([release notes](https://developers.cloudflare.com/realtime/realtimekit/release-notes/flutter-core/)). v2 and v3 said TURN was free with the SFU, which was wrong | Cloudflare Realtime stays a post-launch test behind `RtcProvider`. It needs custom WebRTC and our own room, call-state and moderation plumbing, so it is not a launch option |
| 20 | Agora lists voice at $0.99, HD video at $3.99 and Full HD at $8.99 per 1,000 participant-minutes, with 10,000 free minutes. The $0.59 audio figure in v2 and v3 is the audience-only low-latency tier ([Agora](https://www.agora.io/en/pricing/agora-rtc/)) | At about ₹0.70 per HD video call-minute, Agora is roughly three times LiveKit Cloud Scale. No reason to switch |
| 21 | LiveKit quotas: when a quota is reached, new operations of that kind fail. Build is a hard cap; paid plans bill overage. The server API allows 1,000 requests a minute ([LiveKit](https://docs.livekit.io/home/cloud/quotas-and-limits/)). No spend cap was found | A traffic spike is limited by connections (Ship 1,000, Scale 5,000), not by money, and the bill rises instead of calls stopping. Move to Scale before about 800 connections; set a maximum call duration (section 9.5) |
| 22 | Cloudflare WebSockets work on all plans. Idle connections are closed, so an app heartbeat is needed; a release can restart servers and drop sockets; the WAF inspects only the upgrade request ([Cloudflare](https://developers.cloudflare.com/network/websockets/)). Free rate limiting allows 1 rule, matching on IP only, with a 10-second period and block ([Cloudflare](https://developers.cloudflare.com/waf/rate-limiting-rules/)) | The 15-second heartbeat stays (gate 6). Per-phone, per-device and per-user limits belong in the app, not at the edge (section 9.5) |
| 23 | Google spend-cap budgets exist only for the Gemini API, Vertex AI (now Agent Platform), Cloud Run and Cloud Run functions. Compute Engine, Cloud SQL and Vision are not eligible, and caps do not pause fixed usage such as compute and storage ([Google](https://docs.cloud.google.com/billing/docs/how-to/budgets-spend-caps)) | Budget alerts on this stack notify but do not stop spend. Pair them with a runbook and quota caps where they exist (Vision) |
| 24 | LiveKit's own benchmark on a c2-standard-16 ran 150 publishers to 150 subscribers at 720p at 85% CPU, about 51K packets a second in and 763K out ([LiveKit](https://docs.livekit.io/home/self-hosting/benchmark/)) | Suggests the 120 video-call equivalents per 8 vCPU node used in section 4.4 is conservative. It is not a Dilki measurement. Run the LiveKit CLI load test before sizing nodes |
| 25 | pg-boss uses `SKIP LOCKED` and provides retries, dead-letter queues, scheduling and singleton jobs. It needs PostgreSQL 13 or later and Node 22.12 or later, and is maintained by one person ([pg-boss](https://github.com/timgit/pg-boss)) | A good fit for the queue on the same Postgres. Rules in section 9.7; wrap it behind an interface so it can be replaced |
| 26 | DigitalOcean bundled plans bill per second up to a 672-hour monthly cap; the per-resource v5 plans bill hourly with no cap. The $48 plan (4 vCPU / 8 GiB / 160 GiB / 5,000 GiB) is $0.07143 an hour ([DigitalOcean](https://docs.digitalocean.com/products/droplets/details/pricing/)) | A 2-hour portability drill on a $48 droplet costs about ₹13 (section 2.10) |

### Decisions needed

1. Which legal entity registers everything. DLT, Apple and Google org accounts, RazorpayX, the Start tier and the startup programs all need a registered company with GST. Nothing in section 5 can start without it (T-03, T-04).
2. Record the client's sign-off on the Q1 architecture (a VM with Cloud SQL) by Nov 20, when T-10 and T-19 are due, and name the ops owner and a deputy for the VM, the dump job and the restore drills (T-29). Without an owner, keep Cloud Run + Cloud SQL as documented.
3. The wallet-balance figure at which a non-HA database is no longer acceptable (the trigger for Cloud SQL HA), plus the availability target (T-15: the docs say RPO of minutes, RTO of 1 to 2 hours, and leave 99.9% open).
4. Whether the 540p / 800 kbps video cap is acceptable. It is worth about ₹3L in Year 1.
5. Real price per minute (T-13). It decides whether infra is 1% or 7% of bookings.
6. Keep or cut three design additions that carry infra cost: 06A Live Photo for all users, the Nearby tab, and the intro video reel on 16 (section 11).
7. Payout methods at launch: India bank and UPI only, or also PayPal and Local wallet (section 7). And the first-payout hold period and caps; T-22 currently says a 0-day hold (section 9.6).
8. The Jan 20 checkpoint and the move option. Agree now who decides, and that a declined Start tier or exhausted credits triggers the stay-or-go rule in section 2.10.

---

## 1. How the numbers were built

### 1.1 Stages (Base case)

Launch to month 6 follow the client table in `architecture.md` §1. Months 12 and 24 are an extrapolation; replace them when real data exists. Between stages, DAU, registrations and new users are interpolated linearly by month.

| Stage | Calendar month | Registered | DAU | New users / month | Call-min / month | Peak concurrent calls | Peak LiveKit connections | Client design target (sockets / calls) |
|---|---|---|---|---|---|---|---|---|
| Launch (month 1) | Jan 2027 | 3,000 | 600 | 3,000 | 36K | 4 | 10 | 500 / 100 |
| Month 3 | Mar 2027 | 10,000 | 2,000 | 3,000 | 120K | 14 | 34 | 1,500 / 250 |
| Month 6 | Jun 2027 | 40,000 | 7,500 | 8,000 | 450K | 52 | 129 | 3,000 / 500 |
| Month 12 (assumed) | Dec 2027 | 120,000 | 20,000 | 15,000 | 1.2M | 138 | 344 | 6,000 / 1,000 |
| Month 24 (assumed) | Dec 2028 | 400,000 | 60,000 | 30,000 | 3.6M | 412 | 1,031 | 15,000 / 3,000 |

Peak connections = peak calls x 2.5 (two users plus the hidden moderator on the 50% of calls that are video).

### 1.2 Assumptions

| Item | Value | Why |
|---|---|---|
| Engagement | Base 2 call-minutes per DAU per day. v3 sensitivity runs use 1 (Low) and 4 (High); v2 used 0.5 and 5 | One call between a user and a host counts once. Base 2 is plausible at India-market prices; Low fits the PRD's high placeholder prices |
| Video share | 50% of call-minutes | Not in the PRD. Ask the client |
| Video bitrate | Capped at 540p / 800 kbps. Media per call-minute: video 13.1 MB, voice 0.5 MB downstream. (At the 1.5 Mbps cap in `architecture.md` §12.3 a video call-minute is 23.6 MB) | Two receivers plus the moderator's low layer. Real adaptive bitrate may be lower. Needs a test on mid-range phones |
| LiveKit participant-minutes | Video call-minute = 3 (two users plus hidden moderator), voice = 2 | `architecture.md` §12.3 |
| LiveKit plan | The cheaper of Ship ($50, 150,000 min, 250 GB, 1,000 connections) and Scale ($500, 1.5M min, 3 TB, 5,000 connections) that fits the connection cap. Overage: Ship $0.0005 per participant-minute and $0.12 per GB; Scale $0.0004 and $0.10 | LiveKit pricing |
| Media server switch | Stay on LiveKit Cloud until the monthly bill is at or above ₹1.5L ($1,705) for two consecutive months, then own nodes from the following month. Own nodes: nodes x $168 + $10 per TB above 6 TB per node + $80 monitoring and TURN (+$40 above two nodes). Nodes = max(2, ceil(video-call equivalents at peak / 120) + 1) | A trigger, not a date. Section 4.4 |
| Peak concurrency | 55% of daily minutes in a 4-hour window, times 1.5 burst | Gives 4 / 14 / 52 / 138 / 412 calls at Base across the stages |
| API sizing | 30% of DAU connected at peak, 800 sockets per vCPU, average load 65% of peak | Needs a load test (spike 4) |
| Moderation | 0.08 vCPU per concurrent video call at 60% target utilisation. The Cloud Run stack is billed at 45% of peak need (it scales); the VM stacks (B2 and B) are provisioned for peak (they do not) | Needs a measurement. This is why the VM stacks' core converges with Cloud Run's by month 24 |
| Cloud SQL Mumbai | About 20% above the default-region list on Google's pricing page (third-party average +19.8%). Sizes used: 1 vCPU / 3.75 GB / 20 GB non-HA $64.9; 2 vCPU / 7.5 GB / 50 GB non-HA $132.5; 2 vCPU / 7.5 GB / 100 GB non-HA $146.7 and HA $285.5. HA adds $63.3 at the first size, $128.5 at the second and $138.7 at the third | v2 assumed 25%. Check the pricing calculator |
| Compute Engine Mumbai | e2-standard-2 $58.75 a month (1-year commitment $37.01), e2-standard-4 $117.50 and e2-standard-8 $235.00 modelled as 2x and 4x, e2-medium $29.38, e2-small $14.69. Disk $0.12 per GB-month, snapshots $0.031 per GB-month on half the disk, static IP $3.65 | Third-party mirror (gcloud-compute.com). Check the Google calculator |
| Staging (B2) | An e2-small at 60% duty (full time from month 6) plus a Cloud SQL db-g1-small stopped when idle, about $8 a month. $16.8 at launch, $22.7 at month 6, $30 at month 12, $100 at month 24 | Est. |
| SMS | 1.5 sends per new user plus 0.3 per DAU, plus 25% buffer, at ₹0.18 | Est. |
| Host payouts | 8% of DAU withdraw twice a month at ₹5.90 each | From Razorpay's fee example |
| Vision | 2 images per new user, first 1,000 a month free, then $1.5 per 1,000 | `architecture.md` §17.3; verify |
| Sentry and tools | Sentry free at launch, $26 at months 3 and 6, $80 from month 12. Other tools $5 / $8 / $10 / $20 / $30 across the five stages | Est. |
| Base pricing and 1-year commitments | Every stack is priced on-demand in the Base tables. Commitments are shown on separate lines from the month-12 stage. Stack A: Cloud Run -28%, Cloud SQL -25%. Stacks B2 and B: VMs -37% (e2-standard-2 $58.75 to $37.01); B2 also Cloud SQL -25% | Vendor commitment discounts; the VM figure is from the third-party mirror. v3 had applied commitments to stack A only (section 3.2) |
| Engineering time | Not in the totals. v2 priced ₹1,200 an hour with 4 to 20 hours a month for a managed stack, 12 to 80 for a full VPS stack and +10 to 14 for a self-hosted media server. v3 reports the break-even hours instead (section 2.4) | Assumption. Measure it |
| Yearly totals | Core and other costs interpolated linearly between the five stages; media computed per month from the interpolated DAU | Rough by design |

### 1.3 Stack sizing used

| Stage | A: Cloud Run + Cloud SQL | B2: VM + Cloud SQL (agreed) | B: VM with Postgres on it | C: DigitalOcean droplets |
|---|---|---|---|---|
| Month 1 | API on Cloud Run, 1 vCPU / 1 GiB always on (0.65 x the vCPUs needed at peak, minimum 1). Moderation min 0. Cloud SQL 1 vCPU / 3.75 GB, 20 GB, no HA. Upstash Fixed 250 MB $10. ALB $20, Cloud NAT $7. Staging $10 | 1 x e2-standard-2 (2 vCPU / 8 GB) running the API, moderation, Redis, Caddy and the dump job. 40 GB boot disk. Cloud SQL 1 vCPU / 3.75 GB, 20 GB, no HA. Staging: e2-small at 60% duty plus a Cloud SQL db-g1-small stopped when idle (about $8). Static IP $3.65, secrets and KMS $5 | 1 x e2-standard-2 (2 vCPU / 8 GB) running everything. 60 GB disk. Staging e2-small at 60% duty. Static IP $3.65, secrets and KMS $5 | One $48 droplet (4 vCPU / 8 GB), +20% backups, staging $12, other $2 |
| Month 3 | Cloud SQL 2 vCPU / 7.5 GB, 50 GB, no HA. Moderation min 1. Staging $10 | 1 x e2-standard-4 (4 vCPU / 16 GB). 40 GB disk. Cloud SQL 2 vCPU / 7.5 GB, 50 GB, no HA. Same staging | 1 x e2-standard-4 (4 vCPU / 16 GB). 100 GB disk | One $96 droplet (8 vCPU / 16 GB), +20% backups, staging $12 |
| Month 6 | Plus a worker. Cloud SQL 2 vCPU / 7.5 GB HA, 100 GB. Upstash 1 GB $20. ALB $22. Staging $15 | 2 VMs: app e2-standard-4 and moderation e2-standard-4. 80 GB disk. Cloud SQL 2 vCPU / 7.5 GB, 100 GB, no HA (HA on a trigger; with HA the core is about $587). Staging e2-small full time plus the staging database | 3 VMs: app e2-standard-4, Postgres e2-standard-2, moderation e2-standard-4. 250 GB disk. Staging e2-small full time | App $84, Postgres $42, moderation $84 (CPU-optimized), +20% backups, staging $24 |
| Month 12 | 2 workers. Cloud SQL HA 4 vCPU / 15 GB, 250 GB, plus a 2 vCPU replica. Upstash $220 (Fixed plus Prod Pack). ALB $40. Staging $15 | App on 2 x e2-standard-4 (one per 4 vCPU needed), moderation on 2 x e2-standard-8 sized for peak. 150 GB disk. Load balancer $22. Staging $30. Cloud SQL HA 4 vCPU / 15 GB, 250 GB, plus a 2 vCPU replica | App VMs (one e2-standard-4 per 4 vCPU needed), Postgres primary plus replica (2 x e2-standard-4), moderation on e2-standard-8 sized for peak. 500 GB disk. Load balancer $22. Staging $30 | $960 a month (rougher: node counts scaled from stack B at DigitalOcean prices; not re-sized for engagement) |
| Month 24 | 4 workers. Cloud SQL HA 8 vCPU / 30 GB, 800 GB, plus a 4 vCPU replica. Upstash $300. ALB $80. Staging $30 | App on 6 x e2-standard-4, moderation on 5 x e2-standard-8. 400 GB disk. Load balancer $60. Staging $100. Cloud SQL HA 8 vCPU / 30 GB, 800 GB, plus a 4 vCPU replica | Postgres on 3 x e2-standard-8 (primary plus 2 replicas); app and moderation scaled the same way. 1,500 GB disk. Load balancer $60. Staging $100 | $2,454 a month (same caveat) |

All figures are on-demand; commitments are a separate line (section 1.2). Other stacks in section 2.2. D: one Basic droplet ($24, $48, then two CPU-optimized $84), DigitalOcean managed Postgres ($30 for 2 GiB, $60 for 4 GiB at months 3 and 6), +20% backups, staging $12 / $12 / $24, other $2. E: Lightsail ($24, $44, then two $44) plus RDS db.t4g.small (month 1), db.t4g.medium (month 3) and db.t4g.medium Multi-AZ (month 6) with gp3 storage of 30 / 50 / 100 GB, staging $12 / $12 / $24, other $2.

### 1.4 Where bookings go (why infra is not the big number)

The PRD's default commission is 30% and the store fee is 15%, so the platform keeps about 15 points of bookings before GST, TDS, support, moderation and marketing. Infra as a share of bookings, with bookings = call-minutes x blended price per minute, stack B2 all-in:

| Price point | Launch | Month 3 | Month 6 | Month 12 | Month 24 |
|---|---|---|---|---|---|
| Placeholder blended ₹54 a minute (PRD ₹36 voice, ₹72 video, 50/50) | 1.08% | 0.76% | 0.41% | 0.50% | 0.26% |
| India-market blended ₹8 a minute | 7.3% | 5.1% | 2.8% | 3.4% | 1.8% |

On the Cloud Run design (stack A) the same two rows read 1.19% / 8.0% at launch, 0.78% / 5.3% at month 3, 0.47% / 3.2% at month 6, 0.52% / 3.5% at month 12 and 0.27% / 1.8% at month 24.

---

## 2. The hosting decision

### 2.1 The client's four options

Numbers follow the client's list, not the option numbers in v2 (v2's options are in Appendix A).

| Client option | Verdict | Reason | Stack (section 2.2) | Core at launch | All-in at launch |
|---|---|---|---|---|---|
| 1. GCP with the $300 trial then $2,000 startup credits | Take the credits. Use them on a VM plus Cloud SQL rather than on Cloud Run | The credits (about ₹2L, 11% of Year 1) apply to a VM and Cloud SQL as well. Once the database is Cloud SQL on both sides, Cloud Run costs about the same (core ₹16.0K against ₹13.8K at launch), but it needs a load balancer, NAT and Upstash, ends WebSockets hourly, and uses up the trial by about Jan 26 and the Start credit by late June | A (managed) or B2 (credits on a VM) | A ₹16.0K; B2 ₹13.8K | A ₹23.1K; B2 ₹20.9K |
| 2. VPS with "24,000 upfront", where spikes, backups and crash handling fall on the team | Right shape for the exit. No prepay is needed. Fallback if the Start tier is declined | ₹24K is roughly twelve months of a $24 droplet; none of GCE, DigitalOcean or Lightsail requires a prepaid year. Spikes, backups and crashes are real but small at launch scale (peak about 4 concurrent calls; media runs on LiveKit, not on the VM). Controls are in sections 2.7 and 9.5. The plan for moving there is section 2.10 | C | ₹6.3K | ₹13.5K |
| 3. Cloud SQL, Cloud Run functions and Firebase OTP on a VPS, with FCM and the rest in GCP | The agreed architecture: a VM on GCE with Cloud SQL | Read as one fixed machine plus Google's managed database and free or pay-per-use edges, this is the shape agreed. A cross-provider Cloud SQL link would add a network hop to every query (reasoned, not measured), so the VM sits on GCE beside the database. Firebase Phone Auth costs $0.07 per SMS in India (`architecture.md` §9.1), so keep it for dev and use 2factor.in in production. Cloud Run functions are not needed: the NestJS monolith covers them, and one Firebase trigger later would fit the free invocation allowance | B2 | ₹13.8K | ₹20.9K |
| 4. AWS or others, minimal cost, easy to manage | Works, no advantage while Google credits last. Fallback if Google credits are declined and the team prefers RDS | Lightsail + RDS is about $73 against $157 for the agreed GCE stack at launch, but the credits cover the gap until about Jul 11, 2027. Credits are smaller ($100 + $100 over 6 months, Activate Founders $1,000). Firebase already puts the project in Google, so AWS would be another vendor beside Firebase and LiveKit | E | ₹6.4K | ₹13.5K |

Where each option fits in time:
- Dev: local Docker (option 2's shape, on laptops).
- Staging and the Launch phase: the VM on GCE with Cloud SQL (option 3's shape, with option 1's credits).
- When the Cloud SQL triggers fire (section 9.4): HA (option 1's managed piece).
- After the credits: option 2's shape, if the stay-or-go rule in section 2.10 says go.
- Year 2: self-hosted media nodes in India (option 2's shape).
- Option 4 stays a fallback.

### 2.2 The stacks compared

| Stack | What it is | Credits usable |
|---|---|---|
| A | Cloud Run (API, worker, moderation), Cloud SQL, Upstash, global load balancer, Cloud NAT. The design in the repo docs | $300 trial + $2,000 Start tier |
| A2 | A with Cloud SQL db-g1-small (shared core, no SLA) at launch | Same |
| B2 | Compute Engine VM(s) with Redis in Compose and Cloud SQL (1 vCPU at launch, 2 vCPU at month 3, HA on a trigger). Agreed for Q1 | Same |
| B | Compute Engine VM(s) with Postgres and Redis in Compose. The lowest-cost GCP variant; needs a named owner and a tested restore | Same |
| C | DigitalOcean BLR1 droplets, Postgres and Redis self-managed | None, cash from day one |
| D | One DigitalOcean droplet plus DigitalOcean managed Postgres | None |
| E | AWS Lightsail Mumbai plus RDS PostgreSQL t4g | AWS $100 + $100 over 6 months; Activate Founders $1,000 |

v3's stack B+ (B with Cloud SQL g1-small at launch) is dropped: a shared-core instance has no SLA and is not for production.

Core infrastructure only, $ per month, on-demand (₹ in brackets for the key cells). Core = compute, database, cache, edge, staging, storage and egress. It excludes LiveKit, SMS, payouts and Vision.

| Stack | Month 1 | Month 3 | Month 6 | Month 12 | Month 24 |
|---|---|---|---|---|---|
| A: Cloud Run + Cloud SQL (ALB, NAT, Upstash) | 182 (₹16.0K) | 305 (₹26.8K) | 628 (₹55.3K) | 1,762 (₹155.1K) | 4,202 (₹369.8K) |
| A2: A with db-g1-small at launch | 154 | n/a | n/a | n/a | n/a |
| B2: VM + Cloud SQL (agreed) | 157 (₹13.8K) | 288 (₹25.3K) | 448 (₹39.4K) | 1,634 (₹143.8K) | 4,143 (₹364.6K) |
| B: VM with Postgres on it | 87 (₹7.7K) | 156 (₹13.7K) | 376 (₹33.1K) | 1,134 (₹99.8K) | 3,202 (₹281.8K) |
| C: DigitalOcean droplets, self-managed Postgres | 72 (₹6.3K) | 129 | 278 | 960 | 2,454 |
| D: DO droplet + DO managed Postgres | 73 | 132 | 288 | n/a | n/a |
| E: Lightsail + RDS t4g (Multi-AZ from month 6) | 73 (₹6.4K) | 126 | 263 | n/a | n/a |

Notes:
- Compute Engine Mumbai prices come from a third-party mirror; check the Google calculator before committing.
- D is understated: from Oct 15, 2026 for new accounts, DigitalOcean Standard Edition Postgres no longer offers standby nodes or plans above 4 GiB, so HA needs Advanced Edition from $130.
- A's month-6 figure includes an HA database, as the repo docs specify. B2's does not: it stays non-HA until a trigger fires. With HA, B2's month-6 core is about $587 (₹51.6K). Without HA, A's would be about $490 (₹43.1K), so the like-for-like gap in B2's favour is ₹3.7K, not ₹15.9K.
- B2 at month 6 has two VMs where B has three, because Postgres is no longer on a VM.
- Staging is inside every figure; for B2 it includes the staging database. Cloud SQL is about 48% of B2's month-12 core ($785 of $1,634).

Costs common to all stacks, $ per month (Base, 800 kbps cap):

| Stage | LiveKit | SMS | Host payout fees | Vision | Sentry and tools |
|---|---|---|---|---|---|
| Month 1 | 50 (Ship) | 12.0 | 6.4 | 7.5 | 5 |
| Month 3 | 193 (Ship) | 13.0 | 21.5 | 7.5 | 34 |
| Month 6 | 506 (Scale) | 36.4 | 80.5 | 22.5 | 36 |
| Month 12 | 1,616 (Scale) | 72.9 | 214.5 | 43.5 | 100 |
| Month 24 | 689 (own nodes, 3) | 161.1 | 643.6 | 88.5 | 110 |

### 2.3 Monthly and yearly cost

All-in per month, $ (₹), on-demand:

| Stack | Month 1 | Month 3 | Month 6 | Month 12 | Month 24 |
|---|---|---|---|---|---|
| A | 263 (23.1K) | 574 (50.5K) | 1,310 (1.15L) | 3,809 (3.35L) | 5,894 (5.19L) |
| B2 | 238 (20.9K) | 557 (49.0K) | 1,129 (99.4K) | 3,681 (3.24L) | 5,835 (5.13L) |
| B | 168 (14.8K) | 425 (37.4K) | 1,058 (93.1K) | 3,181 (2.80L) | 4,894 (4.31L) |
| C | 153 (13.5K) | 398 (35.0K) | 959 (84.4K) | 3,007 (2.65L) | 4,146 (3.65L) |

With 1-year commitments from the month-12 stage (VMs -37%, Cloud SQL -25%, Cloud Run -28%), all-in at month 12 and month 24 is: A 3.03L and 4.37L, B2 2.84L and 4.13L, B 2.49L and 3.47L.

Stack B2 around the media-server switch, $ (₹) per month. The bill peaks in month 14, just before the move to own nodes:

| Month | DAU | Core | LiveKit | Other | Total |
|---|---|---|---|---|---|
| 7 | 9,583 | 646 | 591 (Cloud) | 218 | 1,455 (1.28L) |
| 12 (Dec 2027) | 20,000 | 1,634 | 1,616 (Cloud) | 431 | 3,681 (3.24L) |
| 13 | 23,333 | 1,843 | 1,952 (Cloud) | 479 | 4,274 (3.76L) |
| 14 | 26,667 | 2,052 | 2,288 (Cloud) | 526 | 4,867 (4.28L) |
| 15 | 30,000 | 2,261 | 418 (own, 2 nodes) | 574 | 3,254 (2.86L) |
| 16 | 33,333 | 2,471 | 624 (own, 3 nodes) | 622 | 3,716 (3.27L) |
| 18 | 40,000 | 2,889 | 624 (own, 3 nodes) | 717 | 4,230 (3.72L) |

Totals, ₹ lakh:

| Stack | Year 1 | Year 2 | 24 months |
|---|---|---|---|
| A on-demand | 18.4 | 49.6 | 68.0 |
| A with 1-year commitments from month 12 | 18.4 | 42.5 | 60.9 |
| B2 on-demand | 17.2 | 48.6 | 65.8 |
| B2 with 1-year commitments from month 12 (VMs -37%, Cloud SQL -25%) | 17.2 | 39.9 | 57.1 |
| B on-demand | 15.0 | 40.8 | 55.8 |
| B with 1-year commitments from month 12 (-37% on VMs) | 15.0 | 33.7 | 48.7 |
| C | 14.0 | 35.7 | 49.7 |

Credits (up to ₹2.0L in total, about ₹1.9L landing in Year 1) come off Year 1 of A, B2 and B only. After both credits Year 1 is A 16.5, B2 15.3 and B 13.1; after the trial only it is A 18.3, B2 17.1 and B 14.8. Media is ₹7.3L of Year 1 and ₹9.2L of Year 2 for every stack. Accuracy is about plus or minus 15%.

Engagement sensitivity (₹ lakh, on-demand; stack C is not re-sized for engagement, so it is left out):

| Case | A Year 1 / Year 2 | B2 Year 1 / Year 2 | B Year 1 / Year 2 | Media Year 1 / Year 2 | Own media nodes from month (trigger first met) |
|---|---|---|---|---|---|
| Low, 1 call-minute per DAU per day | 14.3 / 48.8 | 12.9 / 46.7 | 10.7 / 38.9 | 3.7 / 11.1 | 21 (19) |
| Base, 2 | 18.4 / 49.6 | 17.2 / 48.6 | 15.0 / 40.8 | 7.3 / 9.2 | 15 (13) |
| High, 4 | 21.6 / 55.2 | 20.7 / 57.9 | 18.5 / 50.1 | 9.4 / 9.5 | 10 (8) |
| Base at the 1.5 Mbps cap (23.6 MB per video call-minute) | 21.4 / 47.9 | 20.2 / 46.9 | 18.0 / 39.1 | 10.3 / 7.5 | 13 (11) |

- The 540p cap saves ₹3.0L in Year 1 (₹10.3L to ₹7.3L of media) and ₹1.3L over 24 months, because at 1.5 Mbps the trigger fires two months sooner and the move to own nodes comes earlier.
- At High engagement B2 is no cheaper than stack A from month 12 (core $2,104 against $2,001), and B2's Year 2 is ₹9.3L above its Base. Stack B stays cheaper (core $1,604). The reason is the model: the VM stacks' moderation tier is provisioned for peak on VMs, while Cloud Run's scales. It is not a measurement. Revisit with real moderation CPU, or move moderation to autoscaled instances in Year 2.
- The Low case lifts Year-2 media above Base because the move to own nodes comes later.

### 2.4 Operating time: when the VM stops beating Cloud Run

v2 priced engineering time at ₹1,200 an hour: 4 to 20 hours a month for a managed stack, 12 to 80 for a full VPS stack (self-managed Postgres with a standby, WAL-G backups) and +10 to 14 for a self-hosted media server. v3 and v3.1 do not guess the hours. They report how many extra hours the VM can cost before Cloud Run is cheaper in total. The agreed comparison is B2 against A, both with Cloud SQL; B (Postgres on the VM) is shown for reference.

| Stage | A core per month | B2 core per month | B2 cheaper by | Break-even extra hours per month (B2) | B core per month | Break-even extra hours per month (B) |
|---|---|---|---|---|---|---|
| Month 1 | ₹16.0K | ₹13.8K | ₹2.2K | 1.8 | ₹7.7K | 6.9 |
| Month 3 | ₹26.8K | ₹25.3K | ₹1.5K | 1.3 | ₹13.7K | 10.9 |
| Month 6 (A includes HA) | ₹55.3K | ₹39.4K | ₹15.9K | 13.2 | ₹33.1K | 18.5 |
| Month 12 | ₹155.1K | ₹143.8K | ₹11.3K | 9.4 | ₹99.8K | 46.1 |
| Month 24 (on-demand) | ₹369.8K | ₹364.6K | ₹5.2K | 4.3 | ₹281.8K | 73.3 |
| Month 24 (1-year commitments on every stack) | ₹288.0K | ₹263.8K | ₹24.2K | 20.2 | ₹197.6K | 75.3 |

- Once both designs use Cloud SQL, the VM is not chosen on price. At launch B2 beats A by ₹2.2K a month, which is 1.8 hours of engineering time. The case for the VM is fit and exit (section 0, reason 3), not savings.
- The month-6 gap is inflated because A includes an HA database and B2 does not. Like-for-like (A without HA) it is ₹3.7K, about 3 hours.
- The VM's extra chores are OS patching, Docker and Caddy upgrades, disk and log hygiene, deploy scripts and the restore drills. They will probably exceed 2 hours a month in the first weeks while the scripts are written, then fall. Log the hours for the first eight weeks.
- The agreed plan is smaller than the VPS stack v2 priced: one VM, a managed database, no standby until a trigger fires, no self-managed media server until about month 15. So v2's 12 to 80 hours probably overstates it. That is an assumption.
- If the measured extra time stays above the break-even, the VM costs more than Cloud Run in total. Then the case rests on WebSockets, the static IP, no load balancer and the exit alone, and Cloud Run + Cloud SQL (A) is a fair alternative.
- The month-24 on-demand gap is small because the VM stacks' moderation tier is provisioned for peak (section 2.3). Commitments widen it.

### 2.5 Why the "free tier then VPS" idea does not work for this stack

| Free item | Why it does not help |
|---|---|
| Cloud Run free quota (240K vCPU-seconds on instance billing, 2M requests on request billing) | 240K vCPU-seconds is 2.8 days of one always-on vCPU. The WebSocket gateway and billing loop must run all month |
| Cloud SQL | No always-free tier; only a 30-day trial instance per Google's docs |
| Cloud Storage "Always Free" | US regions only; Mumbai storage is a few rupees |
| Firebase free tiers | Real help: FCM, App Check, Crashlytics, Analytics, Hosting cost nothing |
| Upstash, Cloudflare, Sentry free tiers | Fine for dev and staging. Production needs the paid or credit-funded tier (Upstash only if Cloud Run is kept) |
| Oracle Always Free | Real, but not for money data (section 2.6) |

What things really cost (Cloud Run is Verified list price, and Mumbai is Tier 1 for Cloud Run):

| Item | Per month |
|---|---|
| Cloud Run, 1 vCPU / 1 GiB always on, instance billing | $52.56, about ₹4.6K |
| Cloud Run, same size, request-based billing while a socket is open | About 33% more per vCPU-second; worse for sockets |
| Cloud SQL smallest sensible prod (1 vCPU / 3.75 GB, 20 GB, PITR) | About $65, ₹5.7K (Est. with the 20% Mumbai uplift; v2 said $67) |
| Same with high availability | About $128, ₹11.3K (v2 said $134) |
| Cloud SQL db-g1-small, 20 GB | About $36, ₹3.2K ($25.55 for the instance alone). No SLA |
| Global load balancer (to front Cloud Run, T-17) | About $18 for forwarding rules at US list price plus data processing; modelled at $20 (v2: $22) |
| Static egress IP via Cloud NAT (payout/KYC allow-lists) | About $6 to 15; modelled at $7 (v2: $45). On a VM it is the VM's static IP, $3.65 |
| Compute Engine e2-standard-2, Mumbai, on-demand | $58.75; 1-year commitment $37.01 (third-party mirror) |
| Compute Engine e2-small / e2-medium | $14.69 / $29.38 (third-party mirror) |

### 2.6 Rejected alternatives and why

| Alternative | Why it is not the default | When it makes sense |
|---|---|---|
| Cloud Run + Cloud SQL (stack A) | About the same core cost as the agreed stack once both use Cloud SQL (₹16.0K against ₹13.8K at launch), so price is not the reason. It needs a global load balancer (domain mapping is Preview and excludes Mumbai), Cloud NAT for a fixed IP and Upstash. Non-HA Cloud SQL has no SLA. WebSockets end at 60 minutes. Credits run out sooner (trial gone about Jan 26, Start credit by late June) | No one can own OS chores. It is also the documented design, so nothing is wasted if the team stays. Cloud Run is also one of the few services with a Google spend cap |
| Postgres on the VM (stack B) | Saves about ₹6K a month at launch (₹6.3K at month 6) but ties the money tables to one disk that the team backs up itself: WAL-G, a tested restore and a named owner. Durability and compute are coupled, so losing the VM loses the primary, and a second VM later needs a data move | A named owner, a passed restore test and the client's written acceptance. It is the lowest-cost variant and moves to Cloud SQL by dump and restore |
| Cloud SQL db-g1-small for production | Shared core with no SLA | Staging only |
| Oracle Always Free for production data | Idle-reclaim rule, "out of host capacity" errors, no SLA, no Oracle Support, accounts idle for 30 days can be suspended | Dev, shared staging, a restore-drill target, an off-Google backup copy. The 2 OCPU / 12 GB allowance would carry the Base load (about 250 queries per second peak at month 6, an assumption) |
| Supabase | The Free plan pauses after about a week of inactivity; paid plans do not pause. Postgres is already in Compose or Cloud SQL, so it adds a vendor | A throwaway prototype |
| AWS or Azure as the primary cloud | Core cost is close to DigitalOcean's; credits are smaller (AWS $100 + $100 over 6 months, Activate Founders $1,000; Azure for Startups up to $5K; the Azure free account's PostgreSQL B1ms for 12 months is from a Microsoft Learn page of about 2024, confirm at signup). Adds a cloud beside Firebase and LiveKit | Google credits are declined and the team prefers RDS: Lightsail + RDS is about $73 against $157 for the agreed stack at launch |
| DigitalOcean managed Postgres for HA | From Oct 15 (new) and Nov 30, 2026 (all), Standard Edition has no standby nodes or plans above 4 GiB; HA needs Advanced from $130 | A non-HA managed node (from $15) as a cheaper stand-in for Cloud SQL after a move |
| Cloudflare Realtime (SFU + TURN) instead of LiveKit | The RealtimeKit Flutter SDKs are discontinued, so it means custom WebRTC and our own room, call-state and moderation plumbing. Egress is $0.05 per GB for SFU and TURN alike, with the first 1,000 GB a month free and shared | A post-launch test behind `RtcProvider`. Its WebSocket adapter can output JPEG video frames and PCM audio, which might replace the hidden-moderator participant |
| Agora | Roughly three times LiveKit Cloud Scale at month 24 (about ₹15.8L a month against ₹5.0L). Rates verified: voice $0.99, HD $3.99, Full HD $8.99 per 1,000 participant-minutes | Not needed |
| A GCP load balancer in Q1 | About $18 to 20 a month plus data processing, and one VM does not need it. Cloudflare Load Balancing (price not verified) is probably cheaper when a second VM arrives | A second API VM exists (Year 2) |
| Firebase Hosting in front of Cloud Run | WebSocket support is not documented | Admin site only, as already planned |
| Hetzner Singapore for calls | About 60 to 90 ms from India | CI and batch |
| Self-hosting LiveKit at launch | Two nodes, TURN, monitoring, +10 to 14 hours a month, against a $50 plan | The trigger in section 4.4 |
| A chat vendor (Sendbird, Stream) | About $399 to $499 a month and cannot run the pay-per-message ledger or contact masking | Not needed |

### 2.7 Verdict and risks

- Run the Launch phase on one VM with Cloud SQL (stack B2). Stack B (Postgres on the VM) is the lowest-cost variant and is acceptable only with a named owner, a passed restore test and the client's written acceptance. Stack A remains a fair alternative if nobody can own OS chores.
- Keep the move cheap. The portability rules are in section 2.10: one image per service, plain Postgres, interfaces for storage, calls, OTP and key management, secrets injected at deploy.
- Keep a second copy of backups outside Google: the nightly encrypted dump in R2.
- Credit checkpoint on Jan 20: if the Start tier is declined, price a DigitalOcean BLR1 droplet against GCE cash (section 8) and run the stay-or-go rule in section 2.10.

Risks of the one-VM plan:

| Risk | Mitigation | Gate or owner |
|---|---|---|
| VM loss (host failure, bad deploy, disk corruption) | The VM holds nothing that cannot be rebuilt. Rebuild from the instance template and the Compose file; target under 30 minutes (to be measured). GCE auto-restart and live migration | Gate 8; T-29 owner |
| Database loss or corruption | Cloud SQL automated backups with PITR (7 days); a nightly encrypted dump to R2; a weekly automated restore of the latest dump plus the ledger check; a monthly PITR clone drill | Gate 1 |
| Zonal outage | Non-HA Cloud SQL and one VM share a zone, so recovery is a rebuild in another zone from the template plus the latest Cloud SQL backup or the R2 dump: hours, not minutes. HA is the answer if the client needs better | Decision 3 (T-15) |
| Cloud SQL maintenance restart (non-HA) | A maintenance window in a low-traffic hour and a deny period around the Dec 27 launch week. Calls keep running on LiveKit during the restart; the billing tick should resume from `next_tick_at` and catch up, because the unique `(session_id, minute_index)` makes retries harmless (`architecture.md` §9.7). Test it once in staging | Test in the staging phase |
| Silent backup failure | Alerts on Cloud SQL backup failure, a missing nightly dump and a failed R2 upload; the weekly restore test | Gates 1 and 3 |
| Google account or billing suspension | The R2 copy (a second provider), two owners with MFA (`env_setup.md`), budget alerts and a valid payment method. The portability drill proves the dump restores outside Google | Gates 3 and 9 |
| Disk fills (Docker logs) | Log rotation, a disk alert at 70% | Gate 3 |
| Database or Redis exposed to the internet | Cloud SQL on a private IP with no authorised networks; Redis not published on host ports; the firewall opens 80 and 443 to Cloudflare ranges only; SSH through IAP or OS Login; the `X-Edge-Secret` check (`architecture.md` §6) | Gate 2 |
| SSRF or theft of VM credentials through the metadata server | A dedicated least-privilege service account for the VM; containers blocked from the metadata address unless needed; an outbound allow-list for any user-supplied URL fetch | Gate 2 |
| Deploy downtime | Expand/contract migrations (`architecture.md` §16), rolling container restart, 15-second client heartbeat reconnects | Test in the staging phase |
| Cloudflare drops idle WebSockets | App heartbeat of 15 seconds (`architecture.md` §6); test an hour-long socket | Gate 6 |
| One operator | Runbook and a named deputy | Decision 2, gate 8 |

### 2.8 Other hosting providers (if a VPS or a second box is used)

| Provider | Region | Price points | Bandwidth | Note |
|---|---|---|---|---|
| DigitalOcean ([pricing](https://www.digitalocean.com/pricing/droplets)) | Bangalore (BLR1) | Basic $24: 2 vCPU / 4 GB; $48: 4 / 8; CPU-optimized $42, $84, $168 ($168: 8 vCPU / 16 GB) | 4 to 6 TB included, pooled at team level; overage $0.01 per GiB | Reference for stack C and for the portability drill. Bundled plans bill per second up to a 672-hour monthly cap; per-resource (v5) plans bill hourly with no cap. The $48 plan is $0.07143 an hour. Spaces exists in BLR1 |
| DigitalOcean managed Postgres | Bangalore | Single node from $15 (1 GiB); HA from $30 primary + $30 standby; 7-day PITR | n/a | Standard Edition limits from Oct 15 / Nov 30, 2026; Advanced from $130 |
| Vultr | Mumbai, Delhi, Bangalore | From $5 | Overage $0.01 per GB | Alternative for media nodes. Managed details not verified |
| AWS Lightsail ([pricing](https://aws.amazon.com/lightsail/pricing/)) | Mumbai | $24: 2 vCPU / 4 GB / 80 GB / 4 TB; $44: 8 GB / 5 TB; $84: 16 GB (IPv4 bundles) | Mumbai gets half the usual allowance; overage from $0.09 per GB | Avoid for media nodes. Managed databases exist (7-day PITR); price not verified |
| AWS RDS PostgreSQL | Mumbai | Single-AZ per month: t4g.micro $15.33, t4g.small $30.66, t4g.medium $61.32, t4g.large $121.91. Multi-AZ doubles it. gp3 storage $0.131 per GB-month; backup storage $0.095 per GB | n/a | Managed Postgres with a standby available |
| Azure | Central India | B1MS $0.0245 an hour, B2S $0.098 an hour; storage $0.131 per GB | n/a | Fallback only |
| Oracle Always Free | Home region chosen at signup (Always Free instances must be created there) | Arm VM: 1,500 OCPU-hours and 9,000 GB-hours a month (2 OCPU / 12 GB); 200 GB block storage | First 10,240 GB a month outbound free, then $0.025 per GB (APAC) | Dev, staging, restore target. Section 2.6 |
| Hetzner ([Singapore](https://www.hetzner.com/cloud-singapore/)) | Singapore | CPX11 about €8 to 9 | 0.5 to 5 TB; overage $8.49 per TB | Cheapest bandwidth, but about 60 to 90 ms from India. Good for CI and batch, not calls |

Put media nodes in an Indian city. Latency to the SFU is the call quality.

### 2.9 Where the money goes (Base case)

| Line | B2 launch | B2 month 6 | A launch | A month 6 |
|---|---|---|---|---|
| Compute (B2: Compute Engine VMs; A: Cloud Run API, worker, moderation) | ₹5.2K | ₹20.7K | ₹5.3K | ₹21.5K |
| Boot disks (B2 only) | ₹0.5K | ₹0.9K | 0 | 0 |
| Database (Cloud SQL; A month 6 is HA) | ₹5.7K | ₹12.9K | ₹5.7K | ₹25.1K |
| Redis (A: Upstash; B2: in Compose) | 0 | 0 | ₹0.9K | ₹1.8K |
| Edge (A: load balancer + NAT; B2: none) | 0 | 0 | ₹2.4K | ₹2.6K |
| Staging (B2 includes its database) | ₹1.5K | ₹2.0K | ₹0.9K | ₹1.3K |
| Storage, secrets and KMS, static IP, egress | ₹0.9K | ₹2.9K | ₹0.9K | ₹3.0K |
| Core subtotal (credit-eligible) | ₹13.8K | ₹39.4K | ₹16.0K | ₹55.3K |
| Vision (credit-eligible) | ₹0.7K | ₹2.0K | ₹0.7K | ₹2.0K |
| LiveKit Cloud | ₹4.4K (Ship) | ₹44.5K (Scale) | ₹4.4K | ₹44.5K |
| SMS | ₹1.1K | ₹3.2K | ₹1.1K | ₹3.2K |
| Host payout fees | ₹0.6K | ₹7.1K | ₹0.6K | ₹7.1K |
| Sentry and tools | ₹0.4K | ₹3.2K | ₹0.4K | ₹3.2K |
| Total | ₹20.9K | ₹99.4K | ₹23.1K | ₹115.3K |

Lines are rounded and may not add to the total. Stack B (Postgres on the VM) is about ₹6.1K cheaper at launch and ₹6.3K cheaper at month 6 than B2: its core is ₹7.7K and ₹33.1K.

### 2.10 Portability and exit plan

The agreed stack runs on Google for the credits, not because it has to. Moving to a cheaper VPS later is realistic on three conditions: the API, workers, queue and database move together in one rehearsed night; the Google-specific couplings below are planned for; and the move is timed against credits, launch and store review. A GCE VM is not an external VPS. It runs the same Docker stack, but GCP is chosen for billing and credit advantages, and the team keeps the self-hosting duties either way.

What moves, and what needs work:

| Part | How it moves | Work and risk |
|---|---|---|
| API, workers, Redis, pg-boss | Redeploy the same images with the same Compose file on the new host | Low. One image per service; secrets injected at deploy |
| Postgres | Restore the nightly R2 dump into Postgres on the new host (self-managed, or a managed Postgres at the new provider). A Cloud SQL backup restores only into Cloud SQL | Medium. The dump is the portable artifact. The downtime window is dump plus restore plus DNS; rehearse its length. If the database is large the dump takes hours, so measure it |
| Files (GCS) | Copy the buckets to R2 or the new provider's S3-compatible storage. Keep the `ObjectStorage` interface and its S3 driver green in CI | Medium. Signed URLs and resumable upload sessions (T-06) are GCS-specific today |
| PII encryption (Cloud KMS) | Keep calling KMS from outside Google, or re-wrap data under a new key behind a key-management interface | Medium to high. Every encrypted field depends on KMS, and calling it from another host needs a service-account key or workload identity federation |
| Secrets, Pub/Sub (Play notifications), Vision, Artifact Registry, CI (WIF), `firebase-admin` (FCM, App Check) | Keep using the Google APIs from the new host with a service-account key or federation. Secret Manager becomes deploy-time secrets | Medium. These are APIs, not hosting, so they stay available, but the credentials need a plan, and the Pub/Sub push endpoint changes |
| Edge and DNS | Point the Cloudflare origin at the new IP, or use Cloudflare Tunnel so the origin can change without opening ports | Low. The tunnel carries WebSockets and is outbound-only |
| Vendor allow-lists | Tell payout and KYC vendors the new static IP before the move | Low, but it has lead time |
| LiveKit, Firebase, 2factor.in, R2, Sentry | Unchanged | None |

Rules to keep the move cheap:
1. One image per service, built in CI, with no host-specific paths.
2. Secrets injected at deploy as environment variables; nothing reads Secret Manager at runtime.
3. Interfaces for `ObjectStorage`, `RtcProvider` and `OtpProvider` (already in the design), plus a key-management interface for KMS. Keep the S3 driver for `ObjectStorage` working in CI.
4. Provision the VM from an instance template or a cloud-init style script, so a new host is one command.
5. Logs as JSON on stdout; no agent-only features.
6. Plain Postgres only: no Cloud SQL-only features or GCP-specific extensions.
7. A credential plan for Google APIs from outside Google (a rotated service-account key held as a deploy secret, or workload identity federation), decided before the drill.
8. No 1-year commitments before the stay-or-go decision.

Move order. Move the API, workers, pg-boss and the database together in one rehearsed night. Never leave the API on a VPS with the database in Cloud SQL: every query would cross the public internet and the billing tick would depend on that link (reasoned, not measured). Sequence: lower the DNS TTL a week before; announce a maintenance window; put the API in maintenance mode; take the final dump; restore it on the new host; run the ledger check; switch the Cloudflare origin; smoke-test sign-in, a call and a recharge; keep the old VM and Cloud SQL stopped, not deleted, for 7 days. Once the new host has accepted writes, a rollback loses or must replay them, so agree the point of no return before the night.

Timing. Do not move within 90 days of launch (before about Mar 28, 2027) or during a store review. Move in a low-traffic window.

The drill. Restore the nightly R2 dump onto a throwaway DigitalOcean droplet (or any VPS) by Dec 6, bring the app up from the same images and Compose file, run the ledger check and write down the time of each step. Repeat quarterly. A $48 droplet (4 vCPU / 8 GiB) for 2 hours is about ₹13 at $0.07143 an hour. This is gate 9.

Stay-or-go rule. Move only if all four hold: (1) the sustained saving is at least about ₹15K a month; (2) the credits are spent, or the Start tier was declined; (3) the last portability rehearsal passed within the previous 90 days; (4) an owner is named for the move and for the new host. A move costs about 3 to 4 engineer-days (₹30K to 40K at ₹1,200 an hour), so a ₹15K saving pays it back in two to three months.

What the saving could be. B2 against DigitalOcean (stack C) saves about ₹7.5K, ₹14.0K and ₹15.0K a month in core cost at months 1, 3 and 6, and ₹59.3K at month 12 on-demand (about ₹19K against a committed B2). A droplet with DigitalOcean managed Postgres (stack D) saves about the same: ₹7.4K, ₹13.7K and ₹14.1K. So the saving reaches the threshold only around month 6. If the Start tier is declined, GCP cash is about ₹20K in February, ₹26K in March and ₹31K in April (section 8), which makes late March or April the earliest sensible move.

| Date | Event | Decision |
|---|---|---|
| Jan 15 | Upgrade the billing account to paid | Keeps the remaining trial credit; production must not stop |
| Jan 20 | Start-tier decision (moved from Feb 15) | Approved: stay, and decide again in June. Declined: plan a move for late March or April |
| About Jan 31 | Trial credit spent | From here GCP bills the Start credit, or cash if the Start tier was declined |
| About Mar 28 | 90 days since launch | Earliest move date |
| June | Credit runway check | Run the stay-or-go rule while the Start credit still covers the bill |
| About Jul 11 | Start credit spent | First cash bill: about $434 in July (₹38K) |
| Months 9 to 12 | Commitments | Buy 1-year commitments only if staying |

---

## 3. Claim ledger and corrections

### 3.1 Claims from the pasted chats, checked against vendor pages

Rows 1 to 15 come from the first pasted chat. Rows 16 to 23 come from two later pasted summaries (a spike plan with billing charts, and portability advice).

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| 1 | The app is React Native + Expo | Wrong | The project docs specify Flutter (`architecture.md` §5, `env_setup.md`, the SDK list in section 6.3). The call and push plan depends on Flutter packages such as `livekit_client` and `flutter_callkit_incoming` |
| 2 | The $300 trial lasts the full 90 days | Wrong for Cloud Run + Cloud SQL and for the agreed VM + Cloud SQL stack | At $145 to $183 a month, plus staging from Nov 23, the credit is gone between about Jan 26 and Feb 6 (day 64 to 75) on Cloud Run + Cloud SQL, and about Jan 31 (day 69) on the agreed VM + Cloud SQL stack. It lasts nearly all 90 days (to about Feb 21) only with Postgres on the VM. Upgrading to paid before it runs out keeps the remaining credit ([Google FAQ](https://cloud.google.com/signup-faqs)) |
| 3 | Cloud Run custom domains map directly in Mumbai | Wrong | Domain mapping is in Preview and Google calls it not production-ready. asia-south1 is not on its supported-region list. Production needs a global external Application Load Balancer, about $18 a month for forwarding rules at US list price plus data processing ([Google](https://docs.cloud.google.com/run/docs/mapping-custom-domains)). `tasks.md` T-17 already records this |
| 4 | On AWS you self-manage the database | Misleading | RDS for PostgreSQL in Mumbai is a managed service: db.t4g.micro $15.33, t4g.small $30.66, t4g.medium $61.32 a month single-AZ; Multi-AZ doubles it; gp3 storage $0.131 per GB-month (AWS price list). Lightsail also sells managed databases (price not verified) |
| 5 | Lean GCP costs $145 a month | Optimistic | $154 with a shared-core db-g1-small (no SLA) and $182 with the 1 vCPU database the repo docs specify, once the load balancer (about $20), NAT (about $7), Upstash ($10) and a minimal API are counted. Core only; excludes LiveKit and SMS |
| 6 | An 800 kbps cap keeps you on LiveKit Ship much longer | Overstated | The Ship to Scale break-even moves from about 206K to about 269K call-minutes a month (1.3 times). The bill is about 30% lower, worth about ₹3L in Year 1. It does not defer Scale by quarters: in Base, Scale starts in month 5 instead of month 4. LiveKit's 540p preset is 960x540 at 30 fps and 800 kbps |
| 7 | The 1-second billing loop changes the hosting choice | Neutral on cost | The tick worker is an indexed `FOR UPDATE SKIP LOCKED` poll, cheap on Postgres. The API stays always-on because of WebSockets (chat, presence, signalling), which holds on any host |
| 8 | Option 3 means paying a VPS and GCP's managed services together | Misread | Read as a VPS for the core plus Google's free or pay-per-use edges (FCM, Firebase, storage), the fixed cost is one machine. That is the shape agreed here, with Cloud SQL as the managed piece |
| 9 | Supabase Free pauses inactive projects | True | Free projects pause after about a week of inactivity; paid plans do not ([Supabase](https://supabase.com/pricing)). Fine for a prototype, not for production |
| 10 | Oracle Always Free can host the database | True as a fact, wrong for production | The Arm allowance is 1,500 OCPU-hours and 9,000 GB-hours a month (2 OCPU, 12 GB) and 200 GB block storage. Oracle may reclaim an instance when, over 7 days, p95 CPU, network and memory are all under 20%. "Out of host capacity" errors are documented ([Oracle](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm)). The Free Tier FAQ states no SLAs, no Oracle Support for Always Free-only accounts, and possible suspension of accounts idle for 30 days ([Oracle FAQ](https://www.oracle.com/apac/cloud/free/faq/)). Good for dev, staging and a restore-drill target |
| 11 | Cloud Run needs NAT for a fixed outbound IP | True | A static egress IP needs VPC egress with all traffic routed through Cloud NAT and a reserved address. Cost is about $6 to 15 a month ($0.0014 per VM-hour up to 32 VMs, $0.045 per GiB, $0.005 per IP-hour). v2 said $45, which was too high. On a VM the egress IP is the VM's static address ($3.65 a month) |
| 12 | db-g1-small is about $26 a month and has no SLA | True | $0.035 an hour, $25.55 a month, at default-region list price. The Cloud SQL SLA covers only HA instances; shared-core and single-zone instances are excluded ([Cloud SQL pricing](https://cloud.google.com/sql/pricing)). By contrast a single standard Compute Engine VM carries a 99.9% monthly uptime SLO for connectivity and disk access ([Compute Engine SLA](https://cloud.google.com/compute/sla)). That covers Google's side only, not Postgres or the app crashing |
| 13 | DigitalOcean $24 and Lightsail $24 are 2 vCPU, 4 GB | True | DO Basic $24: 2 vCPU, 4 GB, 4 TB ([DO](https://www.digitalocean.com/pricing/droplets)). Lightsail $24: 2 vCPU, 4 GB, 80 GB SSD, 4 TB, but Mumbai gets half the transfer allowance and overage starts at $0.09 per GB ([AWS](https://aws.amazon.com/lightsail/pricing/)) |
| 14 | A VPS needs ₹24,000 upfront | Not required | ₹24K is roughly twelve months of a $24 droplet. None of GCE, DigitalOcean or Lightsail requires a prepaid year; they bill for the time used |
| 15 | Spikes, backups and crash handling fall on us | True, and manageable | Real, but small at launch scale: the Base case peaks at about 4 concurrent calls at launch, and media runs on LiveKit, not on the VM. Controls are in sections 2.7 and 9.5 to 9.7 and the gates in section 9.3 |
| 16 | Cloudflare Realtime SFU and TURN cost $0.05 per GB, and the first 1,000 GB a month is free | True, with a correction to this doc | Egress is $0.05 per GB for SFU and TURN alike. The first 1,000 GB a month is free and shared by both, and traffic published into Cloudflare is free ([Cloudflare](https://developers.cloudflare.com/realtime/sfu/pricing/)). v2 and v3 said TURN was free with the SFU; that was wrong (section 3.2) |
| 17 | The RealtimeKit Flutter SDKs are discontinued | True | The Flutter core release notes say so ([Cloudflare](https://developers.cloudflare.com/realtime/realtimekit/release-notes/flutter-core/)); the August 2026 date in the chat was not visible on the page. The raw SFU limits are 50 API requests per second per session, a 30-second timeout for tracks without media, codecs H.264, H.265, VP8, VP9, AV1, Opus and G.711, and adapters that output PCM audio and JPEG video ([limits](https://developers.cloudflare.com/realtime/sfu/limits/)). So Cloudflare Realtime means custom WebRTC and our own plumbing: a post-launch test only |
| 18 | Agora voice is $0.99, HD video $3.99 and Full HD $8.99 per 1,000 minutes, far dearer than LiveKit | True, and this doc was wrong | Rates are per participant-minute ([Agora](https://www.agora.io/en/pricing/agora-rtc/)). The $0.59 audio figure in v2 and v3 is the audience-only tier. That is about ₹0.17 a voice call-minute and ₹0.70 an HD video call-minute, roughly three times LiveKit Cloud Scale |
| 19 | A $48 DigitalOcean droplet is 4 vCPU, 8 GiB, 160 GiB disk and 5,000 GiB transfer | True | It costs $0.07143 an hour. Bundled plans bill per second up to a 672-hour cap and per-resource v5 plans bill hourly with no cap; overage is $0.01 per GiB, pooled ([DigitalOcean](https://docs.digitalocean.com/products/droplets/details/pricing/)) |
| 20 | Month 24 at ₹4.31L cannot be correct | Misread | The ₹4.31L figure (stack B at month 24) assumes own media nodes from month 15 ($689 a month at month 24). Staying on LiveKit Cloud Scale for all 24 months would put month 24 at about ₹8.7L on stack B. v3.1 shows ₹5.13L for the agreed stack B2 |
| 21 | Self-hosted media costs ₹39K and ₹77K a month | Stale | Those are v2's figures. v3 re-modelled the node counts: ₹36.6K for 2 nodes (enough through month 15) and ₹60.6K for 3 nodes (month 24) |
| 22 | Keep backups on GCS only and reassess R2 | Disagree | `architecture.md` §11 already puts public assets on R2, so the vendor is in the stack anyway, and a nightly dump copied to R2 protects against a Google account or billing suspension. Keep it, and restore from the R2 copy in the drill |
| 23 | Move the API to the VPS first and the database later | Disagree | Move them together in one rehearsed night. An API on a VPS with the database in Cloud SQL puts every query on the public internet, and Cloud SQL backups restore only into Cloud SQL. Section 2.10 has the move order, the Google couplings to plan for, the drill and the stay-or-go rule |

### 3.2 Corrections to v2 and v3

Changes made in v3.1 (this version):

| Item | Earlier | Now | Why |
|---|---|---|---|
| Core recommendation | v3: one Compute Engine VM with Postgres on it (stack B) | One Compute Engine VM with Cloud SQL (stack B2), agreed 2026-10-14. Stack B stays as the lowest-cost variant | Data durability is separated from compute, a second VM later needs no data move, and the credits absorb the cost. Sections 0 and 2 |
| "Cloud Run costs about twice as much at launch" | v3: core ₹16.0K against ₹7.7K | Withdrawn. About the same once both use Cloud SQL: ₹16.0K against ₹13.8K | The v3 comparison was Cloud Run + Cloud SQL against Postgres on the VM. Like-for-like the gap is ₹2.2K at launch and ₹1.5K at month 3 (section 2.4). The VM is chosen for fit and exit |
| Pricing basis of the Base tables | v3: stack A's month-12 and month-24 figures and its Year 2 already included 1-year commitments; B's did not | Every stack is on-demand; commitments are a separate line | Like-for-like. v3 understated A's all-in cost by about ₹32K a month at month 12 (3.03L against 3.35L) and about ₹82K at month 24 (4.37L against 5.19L). A's Year 1 moves from 17.3 to 18.4 and its Year 2 from 42.5 to 49.6 |
| Credit dates | v3: trial to Feb 21, Start credit to about mid-August, upgrade by about Feb 1, checkpoint Feb 15 | Trial gone about Jan 31, Start credit to about Jul 11, upgrade by about Jan 15, checkpoint Jan 20 | Cloud SQL adds about ₹5.7K a month to the burn. The old dates still describe stack B |
| Stack B+ | v3 priced a VM with Cloud SQL g1-small | Dropped | A shared-core database has no SLA and is not for production |
| Month 12 as the peak | v3: "Month 12 is the peak" | The bill peaks in month 14, just before the move to own nodes | The monthly path in section 2.3 |
| Agora audio rate | v2 and v3: $0.59 per 1,000 minutes | Voice $0.99, HD $3.99, Full HD $8.99 per 1,000 participant-minutes | $0.59 is the audience-only low-latency tier |
| Cloudflare TURN | v2 and v3: TURN free with the SFU | TURN is billed at $0.05 per GB like the SFU; the first 1,000 GB a month is free and shared | Cloudflare Realtime pricing page |
| DigitalOcean billing | v3: per second with a monthly cap | Bundled plans bill per second up to a 672-hour cap; per-resource v5 plans bill hourly with no cap | DigitalOcean billing docs; it sets the cost of the portability drill |
| Staging | v3: $10 to 15 | About $17 a month at launch on B2 (an e2-small at 60% duty plus a stopped Cloud SQL g1-small, Est.) | Staging needs its own database |
| Backup and storage lines in section 5 | v3: persistent disks, snapshots, WAL-G bucket, R2 backup bucket | Cloud SQL prod about $65, Cloud SQL staging about $8, boot disks and the R2 dump bucket about $6 to 7 | Section 5, part G |
| Go/no-go gates | v3: eight | Ten. Gates 1, 3, 6 and 8 are reworded; gate 9 (portability drill) and gate 10 (spike acceptance test) are new | Section 9.3 |
| Playbooks | v3: none | Section 2.10 (portability and exit), 9.5 (traffic spikes), 9.6 (money controls and security), 9.7 (queue rules) | Added with the Q1 sign-off |

Changes made in v3 against v2 (still valid unless v3.1 says otherwise):

| Item | v2 | v3 | Why |
|---|---|---|---|
| Core recommendation | Cloud Run + Cloud SQL | One Compute Engine VM (v3.1 adds Cloud SQL to it) | Sections 0 and 2 |
| Static egress via Cloud NAT | About $45 | $6 to 15 | Google's NAT rates, ledger row 11 |
| Global load balancer | About $22 | About $18 list, modelled at $20 | Forwarding-rule price at US list, plus data processing |
| Staging | $30 to 100 | $10 to 15 (v3.1: about $17 on B2) | One e2-small VM ($14.69) stopped when idle, or a lean Cloud Run stack. A prod-sized VM for a load test costs about $0.08 to 0.16 an hour |
| Cloudflare Pro | $25 optional | Not needed | Free covers DNS, proxy and basic WAF at launch |
| Cloud SQL Mumbai uplift | 25% | About 20% | Third-party average of +19.8%; the Google calculator is the final check |
| Cloud SQL smallest prod / with HA | $67 / $134 | $65 / $128 | The 20% uplift |
| Cost of HA at launch / month 3 | +₹5.8K / +₹11.8K | +₹5.6K / +₹11.3K | The 20% uplift |
| DigitalOcean sizing | $104 at launch | $72 | Sized by load, not by plan names |
| Video bitrate | Not modeled | 540p at 800 kbps | About 30% lower LiveKit bill |
| Ship to Scale break-even | About 206K call-minutes and 2.5 TB | About 269K call-minutes and 1.8 TB | The 540p cap |
| Own media nodes, cost | ₹39K (month 12) and ₹77K (month 24) | ₹36.6K (2 nodes, enough through month 15) and ₹60.6K (3 nodes, month 24) | Re-modeled node counts |
| Media self-host switch | Month 12 to 24 if triggered | Trigger first met in month 13, switch in month 15 in Base (month 21 Low, month 10 High) | Modelled monthly with the trigger rule |
| Trial credit lifetime | Gone Jan 17 to 20 | About Jan 26 on Cloud Run; the full 90 days (Feb 21) on a VM with Postgres on it (v3.1: about Jan 31 on the agreed plan) | Recomputed month by month |
| Upgrade-to-paid date | By about Jan 5 | By about Feb 1 on a VM with Postgres on it, about Jan 5 on Cloud Run (v3.1: about Jan 15 on the agreed plan) | Follows the credit lifetime |
| Credit burn table | Cloud Run design, first cash $573 in June | VM plan, first cash $344 in August (v3.1: agreed plan, first cash $434 in July; section 8) | Recomputed with Vision counted as GCP spend and the day-90 expiry |
| Totals | Year 1 ₹16.4L infra and ₹18.0L with time (v2 Option 4) | Stack A ₹17.3L, stack B ₹15.0L (v3.1: A 18.4, B2 17.2, B 15.0), infra and vendors only | New month-by-month model. v2 priced engineering time and used a different switch rule; the two are not comparable |

Unchanged from v2: LiveKit is the biggest line, so apply to its Startup Program now. The media server moves to own nodes on a trigger, not a date. Do not upgrade any Firebase project to Blaze or attach billing on the Google account that will take the trial before Nov 23.

### 3.3 Assumptions no web page can settle

| Assumption | Value used | How to measure | When |
|---|---|---|---|
| DAU at months 12 and 24 | 20K and 60K | Extrapolated from the client table for months 1, 3 and 6. Replace with the retention curve | After 8 weeks live |
| Call-minutes per DAU per day | 2.0 (Low 1, High 4) | Analytics: total call-minutes divided by DAU | Beta |
| Video share of calls | 50% | Call-type mix | Beta |
| Downstream MB per video call-minute | 13.1 at 540p / 800 kbps (23.6 at 1.5 Mbps) | LiveKit usage dashboard on test calls with mid-range phones | Nov 23 to Dec 6 |
| API sockets per vCPU | 800 | k6 WebSocket load test on a prod-sized VM (spike 4) | Nov 23 to Dec 6 |
| Database load | About 250 queries per second at the month-6 peak | `pg_stat_statements` during the load test | Nov 23 to Dec 6 |
| Moderation CPU | 0.08 vCPU per concurrent video call | Container CPU during test calls | Nov 23 to Dec 6 |
| SMS volume and price | 1.5 sends per new user plus 0.3 per DAU at ₹0.18 | Written 2factor.in quote (rate page was blocked) | Before Nov 15 |
| Operating time | ₹1,200 an hour; the agreed VM beats Cloud Run + Cloud SQL only while its extra chores stay under about 2 hours a month at launch and about 13 at month 6 (a break-even, not an estimate; section 2.4) | Time log for the first 8 weeks | Retain phase |
| Credit approvals | GCP Start $2,000; LiveKit $10K plus the Scale fee waived | Applications; the Start-tier decision point is Jan 20 | Now and December |
| Downtime the client accepts | Docs: RPO of minutes, RTO of 1 to 2 hours; the 99.9% target is open (T-15) | One conversation | Before Nov 23 |
| Cloud SQL connection budget | The API pool plus the pg-boss pool plus admin tools must fit under the instance's `max_connections` | `pg_stat_activity` during the load test; check the default for db-custom-1-3840 in the console | Nov 23 to Dec 6 |
| Cost and length of a move | 3 to 4 engineer-days (₹30K to 40K) and a downtime window of dump plus restore plus DNS | Time every step of the portability drill (gate 9) and note the dump size | By Dec 6, then quarterly |

### 3.4 What was not checked

- The "new audit" document named in the first pasted chat, and the charts named in the later summaries, were not available. Verdicts on them rest on how the pasted text described them. If the documents are shared, check them line by line against section 3.1.
- No restore, load test or call-quality test has been run. Every figure is a plan or a model until the staging-phase tests are done.
- The unverified vendor items are listed in section 12.

---

## 4. Calls: the decision that moves the bill

### 4.1 Cost per call-minute by provider

| Provider | Video call-minute | Voice call-minute | Notes |
|---|---|---|---|
| LiveKit Cloud Ship overage | ₹0.27 at 800 kbps (₹0.38 at 1.5 Mbps) | ₹0.09 | $0.0005 per participant-minute, $0.12 per GB (Verified) |
| LiveKit Cloud Scale overage | ₹0.22 (₹0.31) | ₹0.075 | $0.0004, $0.10 per GB (Verified) |
| Self-hosted LiveKit on an India VPS | About ₹0.02 marginal | Near zero | Plus node cost: ₹36.6K a month with 2 nodes (enough through month 15 in Base) and ₹60.6K with 3 nodes (month 24) |
| Cloudflare Realtime SFU + TURN | About ₹0.06 (₹0.10 at 1.5 Mbps) | About ₹0.002 | $0.05 per GB egress for SFU and TURN alike, before the shared 1,000 GB a month free allowance ([Cloudflare](https://developers.cloudflare.com/realtime/sfu/pricing/)). The RealtimeKit Flutter SDKs are discontinued, so it means custom WebRTC. Post-launch test only (section 2.6) |
| Agora | About ₹0.70 (HD, two participants; more if the moderator is billed) | About ₹0.17 | Voice $0.99, HD $3.99, Full HD $8.99 per 1,000 participant-minutes, 10,000 free minutes a month ([Agora](https://www.agora.io/en/pricing/agora-rtc/)). About ₹15.8L a month at month 24, roughly three times LiveKit Cloud Scale. v2 and v3 quoted $0.59, which is the audience-only tier |
| In-call frame moderation (the ONNX classifier) | About ₹0.01 to 0.03 | n/a | Compute only. Per-image vendor APIs would be about ₹1.1 per video minute at 8.6 frames a minute, so keep the classifier |

### 4.2 LiveKit plan against the targets

| Plan | Price | Includes | Caps |
|---|---|---|---|
| Build | $0 | 5,000 min, 50 GB | 100 connections |
| Ship | $50 | 150,000 min, 250 GB | 1,000 connections |
| Scale | $500 | 1.5M min, 3 TB; region pinning; metrics export | 5,000 connections |

- Ship is right until Scale is cheaper. At the 540p / 800 kbps cap that is about 269K call-minutes a month (about 134K video call-minutes at a 50/50 mix, with downstream data about 1.8 TB). At 1.5 Mbps it was about 206K call-minutes and 2.5 TB. In Base the move comes in month 5 (month 4 at 1.5 Mbps). Connections above about 800 (80% of Ship's 1,000 cap) are a separate reason to move. At the crossover both plans cost about $500 a month.
- The design targets need 250 / 625 / 1,250 / 2,500 / 7,500 connections at the five stages (calls x 2.5). Month 6 already exceeds Ship. The Base case needs only 10 / 34 / 129 / 344 / 1,031.
- Region pinning is Scale-only. If Legal wants media routed only inside India, that forces Scale or self-hosting. LiveKit has an India region group.
- Build is for dev and staging. Buy Ship by Dec 10 as planned: $50 matters less than a store reviewer or beta tester hitting a Build limit.
- Quotas behave as follows ([LiveKit](https://docs.livekit.io/home/cloud/quotas-and-limits/)): when a quota is reached, new operations of that kind fail; Build is a hard cap; paid plans bill overage; the server API allows 1,000 requests a minute. No spend cap was found, so a spike raises the bill instead of stopping calls. Load-test traffic on LiveKit Cloud counts toward the allowances ([LiveKit](https://docs.livekit.io/home/self-hosting/benchmark/)), so test with a fake `RtcProvider` (gate 10).

### 4.3 The 540p / 800 kbps cap

LiveKit's 540p preset is 960x540 at 30 fps and 800 kbps. Capping publishing there moves a video call-minute from about 23.6 MB to about 13.1 MB downstream and cuts the LiveKit Cloud bill by about 30%.

| Month | Call-minutes | LiveKit at 1.5 Mbps | LiveKit at 800 kbps | Plan at 800 kbps |
|---|---|---|---|---|
| 1 | 36K | $72 | $50 | Ship |
| 3 | 120K | $269 | $193 | Ship |
| 6 | 450K | $742 | $506 | Scale |
| 12 | 1.2M | $2,246 | $1,616 | Scale |
| 24 | 3.6M | $7,538 | $689 on own nodes ($5,648 on Scale) | Own nodes |

- Year-1 media at Base: ₹10.3L at 1.5 Mbps, ₹7.3L at 800 kbps, a saving of ₹3.0L. Over 24 months the saving is ₹1.3L (section 2.3).
- The claim that the cap keeps Ship "much longer" is overstated (ledger row 6): it is about 1.3 times the volume.
- Risk: picture quality on mid-range phones and weak 4G. Test on two or three phones before launch (gate 4). Adaptive bitrate may already deliver less than the cap, which would make the real saving smaller.

### 4.4 When to self-host the media server

Trigger, whichever comes first:
- LiveKit bill at or above about ₹1.5L a month for two months, or
- about 1M call-minutes a month, or
- connections above about 4,000 on Scale.

| Item | Plan |
|---|---|
| Nodes | CPU-optimized 8 vCPU / 16 GB in Bangalore or Mumbai ($168 each, 6 TB included). The model uses one node per about 120 video-call equivalents at peak plus one spare, minimum two. A voice call counts as 0.1 of a video call. Load test with the LiveKit CLI. (v2 said two nodes plus a spare past 240 equivalents; this is the re-modeled rule) |
| Extras | Redis for multi-node, TURN on 443/UDP, TLS certificates, monitoring: about $80 to 120 a month |
| Cost | $416 a month with 2 nodes (₹36.6K, enough through month 15 in Base) and $689 with 3 nodes (₹60.6K, month 24), against $1,616 (month 12) and $5,648 (month 24) on LiveKit Cloud Scale at 800 kbps ($2,246 and $7,538 at 1.5 Mbps) |
| When it fires | Base: trigger first met in month 13 ($1,952), met again in month 14, own nodes from month 15. Low (1 call-minute): month 21. High (4): month 10 |
| Safety | Keep LiveKit Cloud behind `RtcProvider` as overflow and fallback |
| Ops | +10 to +14 engineer-hours a month and an on-call owner |

Before self-hosting, ask LiveKit for an Enterprise quote. A 30% volume discount changes the break-even. If the Startup Program accepts Dilki ($10K credits and the Scale fee waived for a year), most Year-1 media is covered and the trigger moves later.

LiveKit's own benchmark (a c2-standard-16 running 150 publishers to 150 subscribers at 720p at 85% CPU) suggests that 120 video-call equivalents per 8 vCPU node is conservative ([LiveKit](https://docs.livekit.io/home/self-hosting/benchmark/)). It is not a Dilki measurement. Run the `lk load-test` tool on a staging node before choosing node counts.

---

## 5. Everything to buy

"When" is the latest sensible date. Costs are launch-month unless stated.

### A. Company, accounts, domain

| Item | Used for | When | Cost | Notes |
|---|---|---|---|---|
| Registered company, GST, business PAN, current account | Gate for DLT, Apple/Google org accounts, RazorpayX, Start tier, startup programs | Now | CA fees (not infra) | The About screen in the design uses "Dilki Technologies Pvt Ltd" as a placeholder |
| Domain (`dilki.in`, bought on 12 Nov 2026) and a live landing page | Store links, legal pages, startup-program applications | Domain done; landing page this week | About ₹1.2K a year (Est.) | Needed before the programs below accept an application |
| Google Workspace | support@, grievance@, admin Google SSO | After the Start-tier application | Free 12 months via Start tier if eligible; else a few hundred ₹ per seat | Do not subscribe first |
| Apple Developer Program | iOS distribution, APNs, IAP | Oct (started) | $99 a year, about ₹8.7K | Needs D-U-N-S for an organization |
| Google Play Console | Android distribution, Play Billing, RTDN | Oct (started) | $25 once, about ₹2.2K | Organization accounts skip the 12-tester, 14-day rule |
| App Store Small Business Program | 15% instead of 30% | Before first sale | Free | Enroll |

### B. Phone sign-in and abuse control

| Item | Used for | When | Cost | Notes |
|---|---|---|---|---|
| Firebase Phone Auth, Auth Emulator | Dev OTP (screens 02, 03) | Now | $0 with emulator and test numbers | Production would cost $0.07 per SMS in India per `architecture.md` §9.1; do not use |
| DLT registration | Every production SMS | Start now | ₹5,900 + GST a year (Jio, Airtel, Vi); BSNL ₹4,000 + GST ([SMSLocal guide](https://www.smslocal.in/blog/dlt-registration-guide/), a vendor source; another vendor lists the fee GST-inclusive). Headers and templates free | One operator is enough; it syncs. Needs incorporation certificate, GSTIN, business PAN, board authorization letter, signatory KYC. Entity approval about 24 hours typical, up to 72; first live SMS same day to 5 days. Template text must match what is sent exactly, including the `<#>` prefix and the 11-character app hash variable for Android auto-read |
| 2factor.in (production OTP) | Screens 02, 03, deletion reminders, critical fallbacks | Integrate by Nov 15 | Est. ₹0.15 to 0.25 per SMS; market range ₹0.10 to 0.18 for specialist OTP routes, up to ₹0.45 ([MessageCentral](https://messagecentral.com/blog/sms-otp-pricing-india)). The 2factor.in price page could not be read (blocked). Get a written quote | Use the send-only route so the server generates, hashes and verifies the code and enforces 5 sends an hour and the 15-minute lockout. About ₹1.1K at launch volume |
| Secondary SMS provider (Screen 02 fallback) | Failover | Before launch | Pay per use | MSG91 or Fast2SMS; the DLT entity can bind more than one provider |
| Firebase App Check (Play Integrity, App Attest) | Auth and sensitive routes | Dev now | Free | Raise the Play Integrity 10,000 a day quota before launch |
| Daily SMS spend cap and alert | SMS pumping defense | Launch | Free | Already required by `architecture.md` §14 |

### C. Calls

| Item | Used for | When | Cost | Notes |
|---|---|---|---|---|
| LiveKit Cloud | Screens 17 to 20, 22, 23, 38 | Build now; Ship by Dec 10 | Ship $50, ₹4.4K, plus overage; Scale $500 | Apply to the Startup Program first. Cap video at 540p / 800 kbps (section 4.3) |
| APNs VoIP and CallKit; FCM high priority | Incoming call on locked phones (screen 18) | Spike 2 | Free (inside the $99) | One `.p8` key serves normal and VoIP topics |
| TURN | Calls behind strict NATs | Included | Included in LiveKit Cloud | Self-hosting later: run it on 443/UDP |

### D. Chat and push

| Item | Used for | When | Cost | Notes |
|---|---|---|---|---|
| Chat (screens 27, 28) | Threads, requests, free quota, paid messages, contact masking | Build | ₹0 extra | Build it on Postgres + WebSocket. Vendors start at about $399 a month for 5,000 monthly users (Sendbird) or about $499 (Stream, third-party figure) and cannot run the pay-per-message ledger or masking |
| FCM | All Android pushes, normal iOS pushes | Now | Free | |
| Transactional email | Receipts export (31), admin invites, data export (Grow) | Before launch | Negligible (SES, ZeptoMail or Brevo) | Screen 31 also shows "Download PDF" invoices; confirm GST invoice rules with the CA |

### E. Payments, payouts and ID checks

| Item | Used for | When | Cost | Notes |
|---|---|---|---|---|
| Apple In-App Purchase | Recharge on iOS (30, 48) | IAP products by Nov 2 | 15% (Small Business Program) | Server verification via App Store Server API plus notifications |
| Google Play Billing | Recharge on Android | Same | 15% on the first $1M a year, then 30% | Play Billing supports local methods including UPI in India (confirm in a test purchase). Google says billing-fee details for other markets are coming, so watch for a change |
| Razorpay payment gateway | Not at launch | Grow, after the store-policy review (T-25) | 2% + 18% GST on UPI and cards, so 2.36% ([Razorpay](https://razorpay.com/blog/razorpay-payment-gateway-pricing-explained/)). New accounts activated from Jul 1, 2026 get 0% for 90 days or ₹5L of volume, plus a ₹199 KYC fee | Activate it only when it will be used: the 90 days start at activation. From Oct 15, 2026 UPI above ₹2,000 carries 0.4% network MDR; the bundles are under ₹1,000 |
| RazorpayX (payout automation) | Withdrawals (34, 35), Grow | Apply once the entity and a business current account exist; no later than Jan 2027 | ₹5 + ₹0.90 GST on a ₹10,000 payout in Razorpay's example ([billing doc](https://razorpay.com/docs/x/manage-teams/billing/)) | Needs a Current Account (Lite is closed to new merchants). Launch payouts are manual from CSV per D22 |
| Bank and UPI verification | Screens 33, 51 | Grow | Est. ₹3 to 5 + GST per check (fee not found) | RazorpayX Fund Account Validation sends ₹1 and returns the registered name; Reverse Penny Drop has the host pay ₹1 from their own UPI app |
| PAN verification API | Screen 51 | Grow | Est. ₹1 to 5 per check | Cashfree Secure ID, Surepass, Digio, IDfy or Signzy; PAN verification was not found in Razorpay's docs. Launch is manual review (A7) |
| Face liveness / face match | Host verification automation (A2) | Grow | Est. per check | Launch is human review |
| Static egress IP | Payout and KYC vendors that allow-list IPs | Before the first such integration | Agreed plan: the VM's reserved address, $3.65 a month (tell the vendors the new address before any move). Cloud Run: Cloud NAT, about $6 to 15 (v2 said $45); a tiny proxy VM is about $8 | Missing from `architecture.md` §17 |

### F. Moderation

| Item | Used for | When | Cost | Notes |
|---|---|---|---|---|
| Google Cloud Vision SafeSearch | Avatars, covers, borderline frames | Launch | Free for the first 1,000 a month, then about $1.5 per 1,000 (`architecture.md` §17.3; verify) | About $22 a month at month 6 |
| Self-hosted NSFW model (ONNX) | In-call frames, screen 38 | Spike 1 | Compute only: ₹0.01 to 0.03 per video minute | Check model licence and accuracy (T-28) |

### G. Cloud, edge and tooling

| Item | Used for | When | Cost | Notes |
|---|---|---|---|---|
| GCP projects `dilki-stg`, `dilki-prod` | Everything in section 6 | Nov 23 and Dec 7 | See section 2 | Credit-funded |
| Compute Engine VMs | `dilki-stg` (e2-small, stopped when idle) and `dilki-prod` (e2-standard-2, later e2-standard-4), both built from an instance template | Nov 23 (staging), Dec 7 (prod) | e2-small $14.69, e2-standard-2 $58.75 a month on-demand; 1-year commitment on e2-standard-2 $37.01 (third-party mirror) | Credit-funded. Temporary prod-sized VM for load tests, about $0.08 to 0.16 an hour |
| Cloud SQL for PostgreSQL, prod | Money, ledger, pg-boss queue | Dec 7 | db-custom-1-3840, 20 GB, PITR 7 days: about $65 a month, ₹5.7K (Est., with the 20% Mumbai uplift) | Credit-funded. Non-HA; HA adds about $63 at this size when a trigger fires |
| Cloud SQL, staging | Staging database | Nov 23 | db-g1-small, stopped when idle: about $8 a month (Est.) | Credit-funded |
| Boot disks and the R2 dump bucket | VM boot disks (40 GB) and the nightly encrypted dump | Dec 7 | Boot disk about $5 a month ($0.12 per GB-month); R2 about $1 ($0.015 per GB-month, free egress); about $6 to 7 in all | The dump protects against a Google account or billing suspension. In the Postgres-on-VM variant add snapshots at $0.031 per GB-month |
| Upstash Redis | Only if Cloud Run is kept (stack A): presence, locks, rate limits, pub/sub | Staging now | Fixed 250 MB $10, 1 GB $20; Prod Pack +$200 | Not pay-as-you-go. The agreed plan runs Redis in Compose |
| Cloudflare | DNS, WAF, CDN, R2 public assets | Now | Free; Pro not needed; startup program may cover; R2 $0.015 per GB, free egress ([R2](https://developers.cloudflare.com/r2/pricing/)) | R2 is cheap: about $1 to 15 a month. Free rate limiting is thin (1 rule, IP only). Try Cloudflare Tunnel in staging (price not verified) |
| Sentry | Backend and admin errors | Launch | Free, then about $26 (Est.) | |
| Firebase: Crashlytics, Analytics, Hosting, App Distribution | Mobile crashes, events, admin hosting | Now | Free | BigQuery export is optional (T-26) |
| GitHub, Fastlane, Codemagic or a Mac | CI/CD and store uploads | After M2 | Free tiers | iOS CI on macOS runners costs more minutes; build iOS on a Mac at first |
| Uptime and alerts | Health checks for the API; Cloud SQL backup failures, CPU, storage and connections; the nightly dump job; disk | Launch | Free tiers (Cloud Monitoring uptime checks, UptimeRobot) | Alert to a phone; test it (gate 5) |
| Caddy, Docker Compose, the dump job | Reverse proxy and TLS, process supervision, the nightly encrypted `pg_dump` to R2 and the restore script | Phase 0 | Open source, no licence cost | The work is writing and testing the scripts. WAL-G only in the Postgres-on-VM variant |
| Oracle Always Free (optional) | Shared dev or staging database, restore-drill target, off-Google backup copy | Optional | Free. Needs a card; one account per person | Not for production money data (section 2.6) |
| Helpdesk | Support, Grow screens 66, 67 | Grow | Free tiers (Freshdesk, Zoho) or in-house | Shared inbox at launch |
| Deep-link attribution | Refer & Earn (47) | Grow | Play Install Referrer free; iOS needs Branch or AppsFlyer free tier | |

### H. People and compliance (not servers, but real)

Verification reviewers with 1 to 2 hour SLA coverage, moderators, support agents, CA/GST filing, legal documents (Terms, Privacy, Community Guidelines, Host Terms, Refund Policy, Grievance Officer), a basic penetration test before submission, and the TDS/GST opinion (T-14). These will outweigh infra for the first year. The agreed plan adds one more: the ops owner and deputy for the VM, the dump job and the restore drills (T-29).

### Cash needed before launch (Oct 14 to Dec 27)

| Item | Amount |
|---|---|
| Apple $99 + Play $25 | About ₹10.9K |
| Domain | About ₹1.2K |
| DLT | About ₹7K |
| SMS wallet top-up for tests and launch | ₹2K to 5K |
| LiveKit Ship (by Dec 10), or $0 if the Startup Program accepts Dilki | ₹4.4K |
| GCP trial, Firebase, Cloudflare, Sentry free tiers | ₹0 |
| Total, excluding company, CA and legal set-up | About ₹26K to 29K |

---

## 6. Backend resources to create

### 6.1 Agreed: the VM + Cloud SQL stack

| Layer | Choice | Launch size | Next step and trigger |
|---|---|---|---|
| Host | Compute Engine VM `dilki-prod` in asia-south1, built from an instance template, automatic restart on, live migration on host maintenance, reserved external IP, a dedicated least-privilege service account | e2-standard-2, 2 vCPU / 8 GB, 40 GB boot disk | Resize to e2-standard-4 when CPU p95 is above 60% for a week or RAM above 75% (stop, change machine type, start: a few minutes). A second VM for moderation near month 6. The Linux image (Ubuntu LTS or Debian with unattended security upgrades, or Container-Optimized OS) is decided at build |
| Edge and TLS | Cloudflare proxy (Free) to Caddy on the VM. Firewall opens 80 and 443 to Cloudflare ranges. `X-Edge-Secret` header check (`architecture.md` §6). WAF skip for `/v1/webhooks/*` | n/a | Evaluate Cloudflare Tunnel in the staging phase (WebSockets are supported and it is outbound-only; price not verified) |
| API + WebSocket + job loops | Container `dilki-api`, `ROLE=all` (`architecture.md` §13) | 1 container | Split `dilki-worker` as a second container when the billing tick lags above 3 s, about month 6. Move the gateway to dedicated VMs behind a load balancer near 5K concurrent sockets |
| Moderation | Container `dilki-moderation` (Python + ONNX) with a CPU limit | 1 container | Second VM when moderation or worker CPU raises API p95 latency. Autoscaled instances in Year 2 (section 2.3) |
| Postgres 16 | Cloud SQL Enterprise, private IP and TLS only (no public IP, no authorised networks), automated daily backups with PITR for 7 days, automatic storage increase on, non-HA, maintenance window in a low-traffic hour. The VM reaches it over the VPC | db-custom-1-3840 (1 vCPU / 3.75 GB), 20 GB SSD | 2 vCPU / 7.5 GB / 50 GB at month 3; HA when a trigger in section 9.4 fires; a read replica near month 12. Weekly automated restore test of the R2 dump and a monthly PITR clone drill |
| Redis | Container with `maxmemory` and an eviction policy set per use. Ephemeral and coordination data only; Postgres stays the system of record (`architecture.md` §10) | 256 MB | 1 GB at month 6 |
| Job queue | `pg-boss` on the same Postgres, with its own small connection pool (section 9.7) | n/a | Revisit only if queue depth grows |
| Object storage | GCS quarantine and private (Mumbai); R2 public behind Cloudflare CDN | Buckets with lifecycle rules | Weekly R2 sync to a Nearline bucket is optional (T-34) |
| Backups | Cloud SQL automated backups and PITR. A nightly `pg_dump` in custom format from the VM, encrypted with a key held outside the VM (age or gpg), uploaded to an R2 bucket with a lifecycle rule using R2 credentials scoped to that bucket only; the job reports success to monitoring | n/a | Alerts on Cloud SQL backup failure and on a missing or failed dump |
| Secrets, keys | Secret Manager, Cloud KMS `dilki-pii`; secrets reach containers as environment variables at deploy | About $5 | n/a |
| Events | Pub/Sub topic for Play notifications | Free tier | n/a |
| Registry and CI | Artifact Registry, GitHub Actions + Workload Identity Federation (T-10) | Free tiers | The deploy step pushes an image and the VM pulls and restarts (IAP SSH or a pull-based updater, decided at build) |
| Observability | Cloud Logging and Monitoring through the Ops Agent, uptime checks, Sentry, Crashlytics; Docker log rotation | Free quotas | Logging above 50 GiB a month costs $0.50 per GiB |
| Static egress IP | The VM's reserved external IP ($3.65 a month) | Included | Give it to payout and KYC vendors that allow-list IPs; update them before any move to another host |
| Admin | React on Firebase Hosting | Free | n/a |
| Analytics | Firebase Analytics, BigQuery export, Looker Studio | Free tier | Money events stay in Postgres |
| Calls | LiveKit Cloud: Build in dev and staging, Ship in prod, video capped at 540p / 800 kbps, behind `RtcProvider` | Ship | Section 4 |
| Staging | Project `dilki-stg`: an e2-small VM and a Cloud SQL db-g1-small, both stopped when idle, same Compose file. A temporary prod-sized VM for load tests | About $17 a month at launch (Est.) | e2-medium ($29.38) if the moderation container does not fit in 2 GB |
| Naming | `dilki-{env}-{resource}` (`architecture.md` §20) | | |

Postgres-on-VM variant (stack B). If the client prefers the lowest cost and names an owner, Postgres runs as a container with data on the persistent disk. WAL-G archives WAL to GCS (archive timeout of 60 seconds, so the RPO should be about a minute in normal operation; a design target to be measured), with a daily base backup, a daily disk snapshot and a nightly copy to R2, all encrypted. A weekly automated restore test and a monthly human drill are launch gates. The core cost falls by about ₹6K a month at launch (₹6.3K at month 6). Moving to Cloud SQL later is a dump and restore, because both are plain Postgres.

### 6.2 Fallback: if Cloud Run + Cloud SQL is kept

| Layer | Choice | Launch size | Next step and trigger |
|---|---|---|---|
| API + WebSocket + job loops | Cloud Run `dilki-api`, `ROLE=all`, instance billing, min 1 | 1 vCPU / 1 GiB, max 5 | Split `dilki-worker` at about month 6 (billing tick lag above 3 s); raise socket concurrency after a load test; move the gateway to VMs or GKE near 5K sockets |
| Moderation | Cloud Run Python + ONNX, min 0, pre-warm on ring | 1 vCPU / 2 GiB | Min 1 once video calls are steady; concurrency from spike 1 |
| Postgres 16 | Cloud SQL Enterprise, PITR 7 days | 1 vCPU / 3.75 GB, 20 GB | 2 vCPU HA by month 3 to 6 (decision T-15); read replica around month 12; 1-year commitment (-25%) once stable |
| Redis | Upstash Fixed | 250 MB | 1 GB at month 6; Prod Pack around month 12 |
| Job queue | `pg-boss` on Postgres | n/a | Revisit only if queue depth grows |
| Object storage | GCS quarantine and private (Mumbai); R2 public behind Cloudflare CDN | Buckets with lifecycle rules | Backup sync is optional (T-34) |
| Edge | Cloudflare proxy to Cloud Run; load balancer or origin rules (T-17) | Free plan | Test the free origin-rule route in spike 6 first (its plan entitlement is unverified); if it works it avoids about $18 to 20 a month, and the run.app bypass is covered by `X-Edge-Secret` |
| Secrets, keys | Secret Manager, Cloud KMS `dilki-pii` | About $5 | n/a |
| Events | Pub/Sub topic for Play notifications | Free tier | n/a |
| Registry and CI | Artifact Registry, GitHub Actions + Workload Identity Federation | Free tiers | Implement T-10 before first deploy |
| Observability | Cloud Logging, Monitoring, Trace; Sentry; Crashlytics | Free quotas | Logging above 50 GiB a month costs $0.50 per GiB |
| Static egress IP | Cloud NAT (VPC egress with all traffic through it) or a proxy VM | When a vendor requires it | About $6 to 15 with Cloud NAT; a tiny proxy VM is about $8 |
| Admin | React on Firebase Hosting | Free | n/a |
| Analytics | Firebase Analytics, BigQuery export, Looker Studio | Free tier | Money events stay in Postgres |
| Calls | LiveKit Cloud | Ship | Section 4 |
| Staging | Cloud Run min 0, `db-g1-small` that is stopped when idle | About $10 to 15 a month (v2 said $30) | Keep a prod-sized stack only for load tests |

### 6.3 SDKs and APIs to integrate

| Side | Packages and APIs |
|---|---|
| Server (NestJS) | `livekit-server-sdk`, `firebase-admin` (FCM, App Check), Google Play Developer API client, Apple App Store Server library, `apns2` (VoIP), `@google-cloud/storage`, S3 client for R2, `@google-cloud/kms`, `@google-cloud/vision`, `ioredis`, `pg-boss`, `drizzle-orm`, `sharp`, ffprobe, `@sentry/node`, the SMS vendor REST API; Grow: Razorpay, KYC vendor |
| Flutter | `livekit_client`, `firebase_messaging`, `firebase_app_check`, `firebase_crashlytics`, `firebase_analytics`, `in_app_purchase`, `flutter_callkit_incoming`, `sms_autofill`, `google_mlkit_face_detection`, `camera`, `record`, `permission_handler`, `app_links`, `safe_device` |
| Consoles and keys | APNs `.p8`, App Store Connect and Server API keys, Play Console API access and RTDN topic, Play Integrity link, LiveKit keys per environment |
| Agreed plan, no SDK | Caddy (reverse proxy and TLS), Docker Compose, the Ops Agent, `pg_dump`, an encryption tool for the dump (age or gpg) and the S3 CLI or rclone for the R2 copy. WAL-G only in the Postgres-on-VM variant |

---

## 7. Razorpay, RazorpayX and ID verification: what to use when

| Phase | Recharge (users) | Payouts (hosts) | ID checks |
|---|---|---|---|
| Launch, Dec 27 | Apple IAP and Play Billing only. A gateway for in-app diamonds on iOS breaks Apple's rules, and on Android it only works as an India "alternative billing" program that must sit beside Play Billing and reduces Google's fee by 4 points, which nets about 13.4% vs 15% | Manual: Finance approves in A7 and pays from a CSV | Manual PAN and document review in A7 |
| Retain, to Mar 2027 | Same | Same. Start the RazorpayX Current Account application once the legal entity and a business current account exist, and no later than January, so Grow is not blocked | Same |
| Grow, Apr to Jun 2027 | Only if the store-policy review clears (T-25) | RazorpayX API payouts; validate bank/UPI before the first payout; keep the minimum withdrawal | PAN API plus penny drop or reverse penny drop; liveness vendor if review volume justifies it |

- PayPal and Local wallet payouts (screen 33 design) are outside RazorpayX and conflict with an India-only launch. Recommend bank and UPI only at launch.
- Payout fees are small: about ₹5.90 on a ₹3,000 minimum cash-out is 0.2%.
- TDS on host payouts and GST on host earnings are not infrastructure but will affect payout timing. They sit with T-14.
- If a payout or KYC vendor allow-lists IPs, give it the VM's static address (agreed plan) or the Cloud NAT address (Cloud Run).

---

## 8. Credits and programs: sequence

| Program | What it gives | Rules that matter | Action |
|---|---|---|---|
| GCP free trial | $300, 90 days, resources and unspent credit kept on upgrade. Unspent trial credit expires at day 90 | Auto-closes at $0 or day 90; 30-day grace to upgrade. Open only to Google accounts that were never a paying Google Cloud, Maps Platform or Firebase customer and never took the trial | Start Nov 23; upgrade to paid by about Jan 15 on the agreed plan (the credit is gone about Jan 31), with budget alerts |
| GCP Start tier | $2,000, 12 months, Workspace Business Plus 12 months | Founded in last 24 months, working MVP, no credits beyond trial, acceptance at Google's discretion; excludes dev shops and consultancies | Apply in December with the beta live. Have the billing account ID ready. Decision checkpoint on Jan 20 (section 2.10) |
| LiveKit Startup Program | Scale fee waived 1 year, $10K credits | Form on livekit.com/startups; very popular; eligibility not published on the pages that could be read | Apply this week |
| Cloudflare for Startups | $10K (bootstrapped), Pro/Business plans, WAF | Incorporated within 10 years, live site, business email, first-time applicant | Apply once the landing page is live |
| AWS Activate and Free Tier | Activate Founders $1,000; new-account Free Tier $100 + $100 credits over 6 months; more via partners | Pre-Series B, website, paid-tier account | Fallback only; splitting clouds adds complexity |
| Microsoft Founders Hub, Azure for Startups | $1,000 now, up to $5,000 after verification. The Azure free account lists PostgreSQL B1ms for 12 months (a Microsoft Learn page of about 2024; confirm at signup) | Registered business | Fallback only |
| Oracle Always Free | 2 OCPU / 12 GB Arm VM and 200 GB block storage, no time limit | Section 2.6; one account per person; idle accounts can be suspended | Optional: dev, staging, restore target |

Traps:
- Before Nov 23, do not upgrade any Firebase project to Blaze or attach billing to any GCP project using the Google account that will take the trial. That can make the account ineligible. The plan to keep `dilki-dev` on Spark is right.
- Do not take other Google Cloud credits first; the Start tier requires none beyond the trial.
- Credits cover GCP only. LiveKit, Upstash, SMS, Apple and Google fees, and the R2 dump copy are cash.
- Credits are consumed soonest-expiring first: trial, then Start.
- On the agreed plan the trial is used up by about Jan 31, before its day-90 expiry, so nothing expires unspent. On a VM with Postgres on it about $28 would expire unspent on Feb 21.
- Approval time for the Start tier is not published. The trial covers GCP until about Jan 31, so the Start credit needs to land by then (decision checkpoint on Jan 20). Each month later is paid in cash: about ₹20K in February and ₹26K in March.
- Google budget alerts notify but do not stop spend on this stack. Spend caps exist only for the Gemini API, Vertex AI, Cloud Run and Cloud Run functions (section 0, finding 23). Set alerts at 50%, 80%, 100% and 120% of the monthly plan and keep a runbook.

### Credit burn on the agreed plan (Base, GCP-billable only)

GCP-billable = core infrastructure + Vision. LiveKit, SMS, payout fees, Sentry and tools are cash and are not in this table. The Start credit is assumed approved in December. The trial credit is spent by about Jan 31 (day 69), before its day-90 expiry.

| Month | GCP spend | Trial credit left | Start credit left | Cash |
|---|---|---|---|---|
| Nov 23 to 30 | $5 | $295 | $2,000 | $0 |
| Dec (prod from the 7th) | $131 | $164 | $2,000 | $0 |
| Jan 2027 | $164 | $0 | $1,999 | $0 |
| Feb | $230 | $0 | $1,769 | $0 |
| Mar | $295 | $0 | $1,474 | $0 |
| Apr | $354 | $0 | $1,120 | $0 |
| May | $412 | $0 | $708 | $0 |
| Jun | $470 | $0 | $238 | $0 |
| Jul | $672 | $0 | $0 | $434 (₹38K) |
| Aug | $873 | $0 | $0 | $873 (₹77K) |
| Sep | $1,074 | $0 | $0 | $1,074 (₹95K) |
| Oct | $1,275 | $0 | $0 | $1,275 (₹1.12L) |
| Nov | $1,476 | $0 | $0 | $1,476 (₹1.30L) |
| Dec 2027 | $1,678 | $0 | $0 | $1,678 (₹1.48L) |

- The Start credit runs out about Jul 11, so the first real GCP bill is about $434 (₹38K) in July. That is five weeks earlier than with Postgres on the VM.
- If the Start tier is not approved, GCP cash is about ₹20K in February, ₹26K in March, ₹31K in April, ₹36K in May, ₹41K in June and ₹59K in July, and about ₹7.75L ($8,810) cumulative to Dec 2027. Section 2.10 has the stay-or-go rule; the earliest sensible move is about Mar 28.
- For comparison, a VM with Postgres on it (stack B) keeps the trial to Feb 21 (about $28 expires unspent) and the Start credit to about Aug 15. Its first cash is $344 (₹30K) in August, and without the Start tier its cumulative GCP cash is about ₹5.5L ($6,276).
- The Cloud Run design (stack A) spends $143 in December and $179 in January (trial gone about Jan 26), $241 in February, $302 in March, $412 in April, $521 in May and $631 in June (Start credit gone about Jun 24, cash $135, ₹12K), then $790 in July. Without the Start tier its GCP cash is about ₹2K in January and ₹21K in February, rising to ₹56K by June, and about ₹8.15L ($9,262) cumulative to Dec 2027.
- v2's table used the Cloud Run design with $15 for Nov 23 to 30 and no Vision spend, and showed the first cash ($573) in June.

---

## 9. Phase plan, gates and triggers

The client's Q1, Q2 and Q3 are the Launch, Retain and Grow phases (ADR-0001). Launch has 51 screens, Retain 9 and Grow 16, 76 in total (`launch_phase.md`). Dates below follow `env_setup.md` and ADR-0001: production environment about Dec 7, store submission Dec 10, fix and resubmission buffer Dec 10 to 22, go/no-go Dec 22, public availability Dec 27.

### 9.1 Phase plan

| Phase | Dates | Build and do | Shape | Cost per month (agreed stack B2) |
|---|---|---|---|---|
| 0. Dev | Oct 14 to Nov 22 | Local Docker for everything (as `architecture.md` §4): Postgres 16, Redis, API, worker, moderation, Firebase emulators with test phone numbers, LiveKit Build. Write the production Compose file, Caddy config, the dump-and-restore scripts, the instance template and a fake RTC provider for load tests now. Long-lead paperwork: legal entity and GST, DLT, domain, LiveKit and Cloudflare startup applications, 2factor.in quote, RazorpayX Current Account application once the entity exists. Record the client's sign-off and name the ops owner | Laptops | ₹0 a month; one-time about ₹26K to 29K (store accounts, domain, DLT, SMS wallet, LiveKit Ship) |
| 1. Prove it | Nov 23 to Dec 6 | Start the GCP trial on a Google account that was never a paying Google Cloud or Firebase customer. `dilki-stg` small VM and Cloud SQL (private IP), deploy from CI. The spike acceptance test (gate 10) on a temporary prod-sized VM, call tests at 540p / 800 kbps on mid-range phones, restore drill from the R2 dump, the portability drill on a throwaway VPS (gate 9), budget and uptime alerts. Apply to the Start tier once the beta is live | 1 small VM + small Cloud SQL | ₹0 cash (trial) |
| Launch | Dec 7 to Dec 27 | `dilki-prod` e2-standard-2 and Cloud SQL in Mumbai from Dec 7, Cloudflare in front, store submission and LiveKit Ship by Dec 10, 2factor.in live, daily SMS cap, go/no-go on Dec 22, public availability Dec 27 | 1 VM + Cloud SQL + edges | About ₹21K all-in at month 1; about ₹6K to 7K of it cash while credits last |
| Retain | Dec 28 to Mar 31 | Operate and measure. Replace the section 3.3 assumptions with real data. Upgrade GCP to paid by about Jan 15; Start-tier decision and stay-or-go checkpoint on Jan 20. Cloud SQL to 2 vCPU / 50 GB at month 3 with real DAU. Resize the VM on CPU p95. Weekly restore test, monthly PITR clone | Same | About ₹49K a month at month 3 |
| Grow | Apr 1 to Jun 30 | Move moderation to a second VM. Cloud SQL 2 vCPU / 100 GB (HA if triggered). LiveKit Ship to Scale (month 5 in Base). Razorpay gateway and payout automation when the Grow screens need them. Stay-or-go decision in June | 2 VMs + Cloud SQL | About ₹99K a month at month 6 |
| After Grow | Jul to Dec 2027 (months 7 to 12) | Start credit ends about Jul 11. Resize and split on the triggers in section 9.4. Buy 1-year commitments in months 9 to 12 only if staying. Watch the self-hosting trigger (first met in month 13 in Base). Ask LiveKit for an Enterprise quote | 3 or more VMs | About ₹1.28L at month 7 rising to ₹3.2L at month 12 |
| Year 2 | 2028 (months 13 to 24) | Self-host LiveKit on 2 or more nodes in India when the trigger fires (month 15 in Base). HA Cloud SQL plus a read replica. Second API VM behind a load balancer. A recovery region. Moderation on autoscaled instances | Multi-node | Peak about ₹3.8L to 4.3L at months 13 to 14 on LiveKit Cloud, then about ₹2.9L at month 15 and ₹5.1L at month 24 |

Do not build before its trigger: Kubernetes, multi-region, read replicas, self-hosted media, an HA database, a chat vendor.

### 9.2 Month-by-month roadmap

| When | Do |
|---|---|
| Oct 14 to 31 | Confirm legal entity and GST. Start DLT. Buy domain and publish a landing page. Apply to LiveKit and Cloudflare programs. Get 2factor.in and a second SMS vendor quote. Create `dilki-dev` Firebase (Spark) and LiveKit Build projects. Local Docker only (₹0). Get the client's answers to the decisions in section 0. Start the production Compose file, Caddy config, dump-and-restore scripts, instance template and fake RTC provider |
| Nov | Card check by Nov 10. DLT templates approved and tested. Request the Play Integrity quota raise. Client sign-off and the named ops owner by Nov 20. Beta on staging from Nov 23 (trial starts): spike acceptance test, restore drill, portability drill, 540p call tests |
| Dec | Portability drill passed by Dec 6. `dilki-prod` and Cloud SQL on Dec 7. Apply to the Start tier. Buy LiveKit Ship by Dec 10 if no program credit. Set budget alerts (GCP and LiveKit), a daily SMS cap and a Vision quota cap. Restore drill and the go/no-go gates (Dec 22). Launch Dec 27 |
| Jan 2027 | Upgrade GCP to paid by about Jan 15. Start-tier decision and stay-or-go checkpoint on Jan 20. Trial credit spent about Jan 31. Review actual numbers against this model and the section 3.3 list. Apply for the RazorpayX Current Account if not already done. Log operating hours |
| Feb | If the Start tier was declined, GCP cash starts (about ₹20K). Weekly restore tests and the monthly PITR clone continue |
| Mar | Cloud SQL resize with real DAU. Mar 28 is 90 days since launch, the earliest move date if the stay-or-go rule says go. Measure LiveKit connections, GB per call-minute, API CPU per 1,000 sockets and operating hours |
| Apr to Jun | Move moderation to a second VM. Move to Scale (month 5 in Base; when data passes about 1.8 TB a month at the 800 kbps cap, or 2.5 TB at 1.5 Mbps). Stay-or-go decision in June. Start credit ends about Jul 11; set a monthly budget |
| Month 9 to 12 | Check the self-hosting trigger. Buy 1-year commitments on stable VMs and Cloud SQL, only if staying. Ask LiveKit for an Enterprise quote |
| Month 12 to 24 | Self-host the media server if triggered (month 15 in Base). Add Cloud SQL HA and a read replica. Consider a second region for recovery. Move moderation to autoscaled instances |

### 9.3 Go/no-go gates (all must pass by Dec 22)

1. Automated restore test, weekly. The latest nightly dump from R2 restores onto a fresh VM, the app boots, and the ledger check passes (every user's balance equals the sum of their ledger entries). A Cloud SQL point-in-time clone is also restored and checked monthly. RPO and RTO are measured and written down. Primary recovery is Cloud SQL PITR (RPO of minutes); the R2 dump is the off-Google copy and its RPO is up to 24 hours. The docs target an RPO of minutes and an RTO of 1 to 2 hours.
2. Cloud SQL has no public IP, and Postgres and Redis are not reachable from the internet. The firewall opens 80 and 443 to Cloudflare ranges only. SSH goes through IAP or OS Login. Containers cannot reach the metadata server unless a service needs it.
3. Alerts and caps are set: budget alerts (GCP, LiveKit), a daily SMS spend cap, a Vision quota cap, a disk alert at 70%, alerts for Cloud SQL backup failure, CPU, storage and connections, a dump-job failure alert, the nightly R2 upload reporting success, and two owners with MFA on every account.
4. 540p / 800 kbps tested on two or three mid-range Android phones on 4G.
5. Uptime alert tested: stop the API container and get paged within 2 minutes.
6. WebSockets stay up for an hour through Cloudflare with the 15-second heartbeat, and clients reconnect after a dropped socket and after an API restart.
7. Credit applications submitted (LiveKit and Cloudflare now, Start tier in December).
8. The ops owner and a deputy are named and a runbook for "the VM is gone" exists; rebuilding from the instance template takes under 30 minutes (a target, to be measured) (T-29).
9. Portability drill passed by Dec 6: the R2 dump restores onto a throwaway VPS, the app boots from the same images and Compose file, the ledger check passes, and the time of each step is written down.
10. Spike acceptance test passed against a fake RTC provider (not LiveKit Cloud): 500 sockets and 100 simulated calls, API p95 latency under 500 ms under test load (the steady-state SLO is 300 ms, `architecture.md` §15), billing-tick lag under 3 s, VM CPU p95 under 60%.

### 9.4 Triggers to move

Scale triggers beyond `architecture.md` §17.5:

| Signal | Action | Rough cost |
|---|---|---|
| Restore test fails or is not automated | Block launch | n/a |
| VM CPU p95 above 60% for a week, or RAM above 75% | e2-standard-2 to e2-standard-4 (stop, change machine type, start) | About +$59 a month |
| Cloud SQL CPU p95 above 60% for a week, memory or connections near the limit, or storage above 70% | Reduce pool sizes, then resize Cloud SQL (1 to 2 vCPU) | About +$68 a month at the sizes in section 1.2 |
| DAU above about 2K to 5K, wallet balances above the figure the client agrees, a zonal-outage scare, or any data-loss scare | Add Cloud SQL HA | About +$63 at launch size, +$128.5 at 2 vCPU / 50 GB, +$139 at 2 vCPU / 100 GB (Est.) |
| Billing tick lag above 3 s | Split `dilki-worker` into its own container | None |
| WebSocket gateway near 5K concurrent sockets | Dedicated gateway VMs behind a load balancer | One e2-standard-4 per about 3,200 sockets at 800 per vCPU (an assumption) |
| Moderation or worker CPU raises API p95 latency | Move them to a second VM | About +$59 to 117 |
| LiveKit connections above 800, or above about 270K call-minutes a month, or downstream data above about 1.8 TB a month (2.5 TB at 1.5 Mbps) | Ship to Scale | $500 base |
| LiveKit bill above ₹1.5L for 2 months, or about 1M call-minutes a month, or above 4,000 connections on Scale | Self-host the media server on 2 or more nodes in India | $416 to $689 a month (Est.) against $1.6K to 5.6K on Scale |
| VM sizes unchanged for 3 months, or the GCP bill steady above about ₹2L, and the stay-or-go rule says stay | Buy 1-year commitments | About 37% off those VMs, 25% off Cloud SQL |
| Start tier declined on Jan 20, or credits spent | Run the stay-or-go rule (section 2.10) | About ₹7.5K to 15K a month saved against DigitalOcean at months 1 to 6 |
| More than 2K payouts a month | Automate with RazorpayX | n/a |
| SMS spend above the daily cap | Alert, block prefix, review OTP abuse | n/a |
| Upstash commands above 5K a second or memory above 200 MB (Cloud Run design only) | Next Fixed plan | n/a |

### 9.5 Traffic spikes: what breaks first and what to do

A viral moment is the likeliest way to meet an outage or a surprise bill early. The Base case peaks at about 4 concurrent calls at launch; the design targets (500 sockets, 100 calls) are about 25 times that. On this plan the order of failure is moderation CPU, then the VM, then LiveKit connections, then Cloud SQL.

| Order | What breaks | Signal | Action |
|---|---|---|---|
| 1 | Moderation CPU. At 0.08 vCPU per concurrent video call, 100 concurrent calls with half of them video need about 6.7 vCPU for moderation alone, more than an e2-standard-2 has | Container CPU, API p95 latency | CPU limits on every container so moderation cannot starve the API; resize the VM; move moderation to a second VM (section 9.4) |
| 2 | VM CPU, memory or sockets | CPU p95, RAM, socket count | Resize: stop the VM, change the machine type, start it (a few minutes; clients reconnect on the 15-second heartbeat). Announce a short maintenance window |
| 3 | LiveKit connections | Connections near 800 (Ship caps at 1,000, and new connections fail at the cap) | Move to Scale before about 800 connections. Set a maximum call duration and an empty-room timeout in the backend. Watch the server API limit of 1,000 requests a minute |
| 4 | Cloud SQL CPU or connections | Cloud SQL CPU p95, connection count | Reduce pool sizes, then resize (1 to 2 vCPU is about +$68 a month) |
| 5 | Cloudflare Free limits | Rate-limit hits, bot traffic | Free allows one IP-only rule with a 10-second window, so per-phone, per-device and per-user limits live in the app (Redis counters); OTP sends keep their own caps |
| 6 | The bill | Budget alerts, daily SMS cap, call-minute alert | Google budgets only alert on this stack (finding 23) and LiveKit has no spend cap, so use the cost guards below and the runbook |

- Control the inflow first: Play staged rollout percentages, an invite or waitlist, and the A9 feature flags.
- Shed load in this order, each step a feature flag (the kill switches in `architecture.md` §15): feeds, uploads, notifications, then moderation sampling (`moderation.sampling_enabled`). Never shed the wallet, the ledger or the billing tick. Moderation sampling goes last and only with a person on call; report and block flows stay on.
- Cost guards: GCP budget alerts at 50%, 80%, 100% and 120% of the monthly plan, a daily SMS spend cap, a Vision quota cap and a call-minute alert.
- Runbooks to add to the list in `architecture.md` §15: the VM is gone, the API died mid-call, a traffic spike, and the move to another host (section 2.10).
- Acceptance test: gate 10, against a fake RTC provider. Do not load-test against LiveKit Cloud: test traffic counts toward the plan allowances and limits.

### 9.6 Money controls and security baseline

Money controls:
1. Server-authoritative billing. The client never decides a balance or a charge. Every debit and credit is an append-only ledger row, balances are derived, and they are checked daily.
2. Idempotency keys on every money-moving request: recharge verification, billing ticks, refunds, payouts and webhooks. A repeated request must not move money twice.
3. Daily reconciliation: user balances against ledger sums, store receipts against credited diamonds, LiveKit usage against billed minutes. Any difference raises an alert.
4. If the API dies mid-call, calls continue on LiveKit. When the API is back, bill the elapsed time from LiveKit join and leave events, allow a bounded negative balance per user, and flag anything above the bound for review. Write this in the runbook before launch.
5. Manual payouts at launch (D22), with a hold period before the first payout and per-host caps. T-22 notes that the draft holds payouts for 0 days; decision 7 sets the numbers.
6. Dual approval: wallet adjustments need approval (A4), and payout batches should be prepared by one person and approved by another (a proposal for A7). Every admin action on money goes to the audit log (A13).
7. The legal and tax opinion (T-14) on TDS, GST and the payout flow comes before the first real payout.

Security baseline:
1. Least privilege: separate service accounts for the VM, for CI deploys and for Cloud SQL access; no owner roles on workloads; keys rotated on a schedule.
2. No public database: Cloud SQL on a private IP with no authorised networks, Redis not published, SSH through IAP or OS Login only.
3. Edge: all traffic through Cloudflare with the `X-Edge-Secret` check, an origin that does not answer direct requests, and signature checks on webhooks (`/v1/webhooks/*`).
4. SSRF and metadata: containers cannot reach the metadata server unless a service needs it, and outbound fetches of user-supplied URLs go through an allow-list.
5. Secrets in Secret Manager and injected at deploy; none in images, repositories or logs; a secret scan in CI.
6. Images and dependencies: pinned versions, image scanning in CI, unattended OS security upgrades, images rebuilt monthly.
7. Admin and accounts: MFA everywhere, two owners on every account, the admin site behind SSO, the audit log on.
8. Data: PII fields encrypted with KMS, KYC files in the private bucket behind short-lived signed URLs, the dump encrypted before it leaves the VM and the R2 bucket's location agreed with Legal (T-14), retention per the DPDP decisions (T-32).
9. A basic penetration test before store submission (section 5, part H).

### 9.7 Queue rules (pg-boss)

pg-boss runs on the same Postgres as the ledger, so a careless job can slow money. Five rules:
1. A separate, small, capped connection pool for pg-boss, apart from the API pool, so a job burst cannot starve requests. Size both pools against the Cloud SQL connection limit and measure in the load test.
2. Every job is idempotent and carries an idempotency key. Money effects go through the ledger's own keys, never through the assumption that a job ran once.
3. Retries with backoff and a dead-letter queue. Alert on dead-letter depth and on the age of the oldest queued job.
4. Keep the queue tables small: set retention for completed jobs and watch table bloat and autovacuum.
5. The 1-second billing tick stays its own indexed `FOR UPDATE SKIP LOCKED` loop (`architecture.md` §13). It does not share a pool or a queue with background jobs. Wrap pg-boss behind a small `JobQueue` interface, because one person maintains it (finding 25) and a replacement must stay possible.

---

## 10. What changes in the other docs if this plan is accepted

None of these files has been edited. They carry uncommitted changes from the team, and the client's sign-off is not recorded yet. Nothing is deployed yet (`tasks.md` T-10 and T-35 say so), so the switch costs documentation and scripts, not rework. Because Cloud SQL stays, the data sections of `architecture.md` mostly remain valid; the compute, routing and CI sections change. Decide before Nov 20, when T-10 and T-19 are due. If accepted, record the decision as a new ADR (for example ADR-0002, hosting for the Launch phase).

| Item | Today | With the agreed plan |
|---|---|---|
| T-15 Cloud SQL HA or revise the 99.9% target | Open | Stays open as the HA decision: non-HA at launch, HA on the triggers in section 9.4. A single standard Compute Engine VM has a 99.9% infrastructure SLO; the application target still needs the client's decision |
| T-16 Cloud Run max instances | Open | Closes. Replace with VM sizing from the spike acceptance test (gate 10) |
| T-17 Domain routing for Cloud Run | Open | Closes. Cloudflare proxies to the VM, no load balancer |
| T-19 Bootstrap gaps (WIF and budget APIs, public Cloud Run org policy, `sa-worker`, Cloud SQL restore step) | Open | Partly replaced. Keep the WIF and budget APIs and the Cloud SQL restore step; drop the Cloud Run org policy and `sa-worker`; add the VM bootstrap (instance template, service account, firewall, IAP) |
| T-22 Cash-out fraud controls | The draft holds payouts for 0 days | Set a hold period and caps (section 9.6, decision 7) |
| T-23 Separate Cloud Run service for media and verification jobs | Open | `ROLE=all` in one container at launch; a second container in the same Compose file later |
| T-27 Redis on Upstash | Open | Redis container with `maxmemory`; ephemeral data only |
| T-35 Moderation hosting model | Open | One more Compose service with a CPU limit |
| T-10 CI/CD security model | Not started | Keep WIF for GitHub to Google auth. The deploy step becomes: push an image to Artifact Registry, then the VM pulls and restarts. Roles change (no `run.developer`) |
| T-29 Name the ops owner and restore-drill owner | Open | Becomes a launch blocker (gate 8) |
| `env_setup.md` §5 to §6 | Cloud Run + Cloud SQL + Upstash bootstrap, `gcloud run deploy`, `gcloud sql instances create` | Rewrite for the VM: Compose, instance template, a private-IP Cloud SQL instance, the dump job and the restore drill as scripts |
| `architecture.md` §6 (routing), §13 (worker on Cloud Run), §16 (CI/CD), §17 (cost), §20 (inventory) | Cloud Run + Cloud SQL | Rewrite for the VM |
| `architecture.md` §10 (data), §15 (backups and recovery) | Cloud SQL | Mostly stays. Add the nightly dump to R2, the weekly restore test, the portability drill and the new runbooks (section 9.5) |

---

## 11. Gaps found while reading the design frames

| Item | Where | Infra effect | Ask |
|---|---|---|---|
| Live Photo for normal users | New screen 06A (not in the PRD) | Camera permission for everyone, a selfie per user in private storage, one more Vision call per signup (small), and DPDP retention rules | Keep, and how long to retain? |
| Nearby tab | Screen 13; no location permission in the primer (12) | Choose coarse IP geolocation (Cloudflare country header is free) or GPS with a new permission | Cut or define |
| Intro video reel | PRD screen 16 and the brief ("Play intro"), but the host editor (26) only uploads a cover photo and intro audio | A video upload and transcode path, or drop the video. Hosted video would be a few dollars a month at the expected host count (Est.) | Decide |
| Host tutorial video | Screen 11A | Video hosting only if the client supplies one | Confirm |
| PayPal and Local wallet payouts | Screen 33 | Not supported by RazorpayX; cross-border payout rules | Cut at launch |
| Receipt export to email and PDF invoices | Screen 31 | Email provider, PDF generation, GST invoice rules | Confirm with CA |
| Dollar-priced micro-bundles ($0.49) | Screen 22 | Store prices should be INR | Localize (PRD #5) |
| Emergency numbers | Screen 59 | Content only | Legal to confirm before launch |
| 100 / 250 / 500 call targets | architecture.md §1 | Imply 20 to 50 call-minutes per DAU per day if actually reached | Use as headroom only |

---

## 12. What is verified and what is not

Verified from the vendor's own page on 2026-10-14: GCP trial and upgrade rules, Start tier terms, Cloud Run prices and region tier, Cloud Run domain mapping, WebSocket timeout and static outbound IP, Compute Engine SLA, Cloud SQL list rates and SLA (default region shown; the Mumbai uplift is an estimate), Application Load Balancer and Cloud NAT rates, Google budget spend-cap eligibility, LiveKit plans, overage rates, quotas and limits, the self-hosting benchmark, the 540p preset and the India region group, Upstash plans, R2 prices, Cloudflare startup tiers, Cloudflare Realtime SFU and TURN pricing and limits, the discontinued RealtimeKit Flutter SDKs, Cloudflare WebSocket behaviour, Free-plan rate limiting and Tunnel WebSocket support, Razorpay gateway fees and the RazorpayX Lite closure and payout fee example, Play service fees for India, Apple Small Business Program, DigitalOcean plan prices, droplet billing, overage and the managed Postgres changes, Lightsail bundles, AWS RDS PostgreSQL Mumbai prices (AWS price list), Azure Central India retail prices, AWS and Microsoft startup credits, Oracle Always Free resources and FAQ, Supabase pause policy, Hetzner Singapore traffic and overage, Agora RTC rates, and the pg-boss and WAL-G feature lists (project pages).

Third-party mirrors: Compute Engine Mumbai prices (gcloud-compute.com), Cloud SQL Mumbai uplift (cloudprice.net).

Estimated or from secondary sources: Cloud SQL Mumbai uplift, persistent disk rates used in the model, the static external IP rate ($3.65, matching the NAT per-IP rate), the staging database cost (about $8, Est.), Vultr details, Sentry and Workspace prices, SMS per-message prices (vendor blogs), DLT fees (a vendor guide; GST treatment differs between sources), the 2factor.in rate card (page blocked), bank/UPI and PAN verification fees, Stream chat pricing (third-party figure), the Lightsail managed database price, whether the Azure free PostgreSQL offer is still current, Oracle's older note of 5 volume backups (a 2019 post), whether Dilki qualifies for the LiveKit and Start programs.

Not verified: Cloudflare Load Balancing's current price (an older article says $5 a month for 2 origins), Cloudflare Tunnel's price, whether Google's load balancer keeps WebSockets open by default (a community post says 30 seconds; the docs say it depends on the load balancer type, and the agreed plan has none), the date of the RealtimeKit Flutter discontinuation (not visible on the release-notes page), and whether the Start credit can be attached while the billing account is still on the free trial (the plan upgrades to paid by about Jan 15 either way).

Not modeled: GST, TDS, store fees, people, marketing, legal. Engagement and video share are assumptions; change them first if the price per minute changes.

Not tested: no restore, load test, call-quality test or portability drill has been run. Every figure above is a plan or a model until the staging-phase tests are done.

### This week

1. Record the client's sign-off on the Q1 architecture (a VM with Cloud SQL) and name the ops owner and a deputy (T-29).
2. Name the legal entity and confirm GST.
3. Start DLT registration.
4. Publish a landing page on `dilki.in` (the domain is bought).
5. Apply to the LiveKit Startup Program.
6. Apply to Cloudflare for Startups after the page is live.
7. Ask 2factor.in and one backup vendor for written quotes and test credentials.
8. Get the client's answers on the wallet-balance threshold, the 540p cap, the price per minute, the payout methods and hold period, and the three design items in section 11.
9. Do not attach billing or Blaze to the Google account that will take the trial before Nov 23.
10. Start the production Compose file, Caddy config, dump-and-restore scripts, instance template and fake RTC provider.
11. Put the dates in the calendar: portability drill by Dec 6, LiveKit Ship by Dec 10, upgrade GCP to paid by about Jan 15, Start-tier decision on Jan 20.

---

## 13. Sources

Google Cloud: [free trial FAQ](https://cloud.google.com/signup-faqs), [Start tier](https://cloud.google.com/startup/pre-funded), [Cloud Run pricing](https://cloud.google.com/run/pricing), [Cloud Run domain mapping](https://docs.cloud.google.com/run/docs/mapping-custom-domains), [Cloud Run WebSockets](https://cloud.google.com/run/docs/triggering/websockets), [Cloud Run static outbound IP](https://cloud.google.com/run/docs/configuring/static-outbound-ip), [Cloud SQL pricing](https://cloud.google.com/sql/pricing), [Cloud SQL SLA](https://cloud.google.com/sql/sla), [Compute Engine SLA](https://cloud.google.com/compute/sla), [Compute Engine pricing](https://cloud.google.com/compute/vm-instance-pricing), [VPC network pricing (load balancing, NAT)](https://cloud.google.com/vpc/network-pricing), [budget spend caps](https://docs.cloud.google.com/billing/docs/how-to/budgets-spend-caps). LiveKit: [pricing (plain text)](https://livekit.com/pricing.md), [quotas and limits](https://docs.livekit.io/home/cloud/quotas-and-limits/), [self-hosting benchmark](https://docs.livekit.io/home/self-hosting/benchmark/), [Startup Program](https://community.livekit.io/t/introducing-the-livekit-startup-program-your-whole-stack-on-us/2074/1), and the LiveKit docs for video presets. [Upstash](https://upstash.com/pricing/redis). Cloudflare: [R2](https://developers.cloudflare.com/r2/pricing/), [startups](https://www.cloudflare.com/forstartups/), [Realtime SFU and TURN pricing](https://developers.cloudflare.com/realtime/sfu/pricing/), [Realtime SFU limits](https://developers.cloudflare.com/realtime/sfu/limits/), [RealtimeKit Flutter release notes](https://developers.cloudflare.com/realtime/realtimekit/release-notes/flutter-core/), [WebSockets](https://developers.cloudflare.com/network/websockets/), [rate limiting rules](https://developers.cloudflare.com/waf/rate-limiting-rules/), [Tunnel FAQ](https://developers.cloudflare.com/cloudflare-one/faq/cloudflare-tunnels-faq/). Razorpay: [gateway pricing](https://razorpay.com/blog/razorpay-payment-gateway-pricing-explained/), [RazorpayX billing](https://razorpay.com/docs/x/manage-teams/billing/), [payouts overview](https://razorpay.com/docs/razorpayx/payout-overview/), [UPI MDR change](https://razorpay.com/blog/lowest-upi-mdr-india-2026-what-merchants-actually-pay-per-payment-gateway/). Stores: [Google Play service fees](https://support.google.com/googleplay/android-developer/answer/112622), [Play billing changes](https://android-developers.googleblog.com/2026/06/play-expanded-billing.html), [Apple Small Business Program](https://developer.apple.com/app-store/small-business-program/). Hosting: [DigitalOcean droplets](https://www.digitalocean.com/pricing/droplets), [DigitalOcean droplet billing](https://docs.digitalocean.com/products/droplets/details/pricing/), [DigitalOcean managed Postgres pricing and Standard Edition changes](https://docs.digitalocean.com/products/databases/postgresql/details/pricing/), [AWS Lightsail](https://aws.amazon.com/lightsail/pricing/), [AWS RDS for PostgreSQL](https://aws.amazon.com/rds/postgresql/pricing/), [Azure retail prices API](https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices), [Oracle Always Free resources](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm), [Oracle Free Tier FAQ](https://www.oracle.com/apac/cloud/free/faq/), [Supabase pricing](https://supabase.com/pricing), [Hetzner Singapore](https://www.hetzner.com/cloud-singapore/). Third-party price mirrors: [gcloud-compute.com](https://gcloud-compute.com/), [cloudprice.net](https://cloudprice.net/). Software: [pg-boss](https://github.com/timgit/pg-boss), [WAL-G for PostgreSQL](https://github.com/wal-g/wal-g/blob/master/docs/PostgreSQL.md). India SMS: [DLT guide](https://www.smslocal.in/blog/dlt-registration-guide/), [OTP price ranges](https://messagecentral.com/blog/sms-otp-pricing-india). Credits: [AWS Activate](https://aws.amazon.com/startups/credits), [Microsoft for Startups](https://learn.microsoft.com/en-in/startups/microsoft-for-startups/overview). Other: [Play Integrity setup](https://developer.android.com/google/play/integrity/setup), [Agora RTC pricing](https://www.agora.io/en/pricing/agora-rtc/), [Sendbird pricing](https://sendbird.com/pricing/chat).

Content from these sources was rephrased for compliance with licensing restrictions.

---

## Appendix A. v2 results (superseded)

These are the v2 figures, kept so earlier numbers can be traced. They use v2's own option names (Option 1 to 4), which are not the client's option numbers in section 2.1. Do not use them for decisions.

### A.1 What v2's four options were

| | Option 1: all-in managed GCP | Option 2: GCP first, VPS later | Option 3: VPS from day 1 | Option 4: managed core, offload media (v2 recommended) |
|---|---|---|---|---|
| Matches the question | "Rely on GCP for everything" | "Few GCP resources, then move to a VPS" | "VPS from the beginning" | "Local dev, GCP trial, launch, then Start-tier credits", plus one targeted change |
| API, worker, moderation | Cloud Run | Cloud Run through month 6, VMs by month 12 | VMs (DigitalOcean Bangalore as the reference) | Cloud Run |
| Postgres | Cloud SQL, HA from month 6 | Cloud SQL, then self-managed with WAL archiving by month 12 | Self-managed Postgres with a standby and WAL-G backups | Cloud SQL, 1-year committed-use discount from month 12 |
| Redis | Upstash Fixed | Upstash Fixed, then self-hosted | Self-hosted on app nodes | Upstash Fixed |
| Call media | LiveKit Cloud throughout | LiveKit Cloud through month 6, self-hosted by month 12 | LiveKit Cloud through month 6, self-hosted by month 12 | LiveKit Cloud through month 6, self-hosted by month 12 (earlier if the trigger fires) |
| Credits usable | $300 + $2,000 | $300 + $2,000 | None for the core | $300 + $2,000 |
| Engineering time | Lowest | Low, then high | Highest | Low, plus the media server |

v2's Option 4 is stack A in this plan (Cloud Run + Cloud SQL).

### A.2 v2 monthly cost, Base case (₹ per month)

| Stage | Call-min / month | Opt 1 | Opt 2 | Opt 3 | Opt 4 |
|---|---|---|---|---|---|
| Launch (month 1) | 36K | ₹33.7K | ₹33.7K | ₹22.2K | ₹33.7K |
| Month 3 | 120K | ₹66.3K | ₹66.3K | ₹52.8K | ₹66.3K |
| Month 6 | 450K | ₹1.47L | ₹1.47L | ₹1.29L | ₹1.47L |
| Month 12 | 1.2M | ₹4.06L | ₹1.84L | ₹1.84L | ₹2.19L |
| Month 24 | 3.6M | ₹11.44L | ₹4.13L | ₹4.13L | ₹4.92L |

Same stages at Low (0.5) and High (5) call-minutes per DAU per day:

| Stage | Opt 1 Low | Opt 4 Low | Opt 1 High | Opt 4 High |
|---|---|---|---|---|
| Launch | ₹31.3K | ₹31.3K | ₹44.9K | ₹44.9K |
| Month 3 | ₹48.2K | ₹48.2K | ₹92.2K | ₹92.2K |
| Month 6 | ₹1.00L | ₹1.00L | ₹2.76L | ₹2.76L |
| Month 12 | ₹2.42L | ₹2.01L | ₹7.86L | ₹2.83L |
| Month 24 | ₹5.73L | ₹4.04L | ₹22.86L | ₹6.72L |

At High engagement v2 found the media bill already ₹1.8L a month at month 6, so the self-hosting trigger fires before month 12.

### A.3 v2 years 1 and 2, with engineering time priced in (Base)

| Option | Year 1 infra | Year 1 ops time | Year 1 total | Year 2 infra | Year 2 ops time | Year 2 total |
|---|---|---|---|---|---|---|
| 1: all GCP + LiveKit Cloud | ₹23.0L | ₹1.2L | ₹24.1L | ₹96.7L | ₹2.4L | ₹99.0L |
| 2: GCP, VPS by month 12 | ₹15.2L | ₹3.0L | ₹18.2L | ₹37.0L | ₹11.0L | ₹47.9L |
| 3: VPS from day 1 | ₹13.9L | ₹4.6L | ₹18.5L | ₹37.0L | ₹11.0L | ₹47.9L |
| 4: v2 recommended | ₹16.4L | ₹1.6L | ₹18.0L | ₹44.1L | ₹4.1L | ₹48.2L |

- Credits came off Year 1 for options 1, 2 and 4: about ₹2.0L ($2,300). Option 4 netted to about ₹16.0L; Option 3 got none.
- If the LiveKit Startup Program accepted Dilki, up to about ₹5L more came off Option 4's Year 1.
- Option 1's Year 2 was about ₹51L higher than the others, almost entirely LiveKit Cloud per-GB pricing at 1.5 Mbps with no self-hosting.
- v2 concluded that moving the core between GCP and a VPS changed the total by under ₹1L once the time was counted. At High engagement the VPS core won Year 2 by about ₹8L (₹55.3L vs ₹63.4L). At Low engagement Option 4 was cheapest in both years (₹14.8L, ₹41.5L).

### A.4 v2 where the money goes (Option 4, Base case)

| Line | Launch | Month 6 |
|---|---|---|
| Cloud Run API (and worker from month 6) | ₹4.6K | ₹13.6K |
| Moderation service | ₹0.6K | ₹7.9K |
| Cloud SQL (launch: 1 vCPU, no HA; month 6: 2 vCPU, HA, 100 GB) | ₹5.9K | ₹26.1K |
| Storage (GCS + R2), secrets/KMS, egress, Vision | ₹1.6K | ₹5.2K |
| Load balancer, static IP | ₹5.9K | ₹6.2K |
| Staging | ₹2.6K | ₹3.5K |
| GCP subtotal (credit-eligible) | ₹21.4K | ₹62.5K |
| Upstash, Cloudflare Pro, Sentry, tools | ₹4.4K | ₹8.4K |
| LiveKit Cloud | ₹6.3K (Ship) | ₹65.3K (Scale) |
| SMS and host payouts | ₹1.6K | ₹10.3K |
| Total | ₹33.7K | ₹1.47L |

### A.5 v2 credit burn (Cloud Run design, Base, GCP-billable only)

| Month | GCP spend | Trial credit left | Start credit left | Cash |
|---|---|---|---|---|
| Nov 23 to 30 | $15 | $285 | $2,000 | $0 |
| Dec (prod from the 7th) | $150 | $135 | $2,000 | $0 |
| Jan 2027 | $243 | $0 | $1,892 | $0 |
| Feb | $306 | $0 | $1,586 | $0 |
| Mar | $369 | $0 | $1,217 | $0 |
| Apr | $483 | $0 | $734 | $0 |
| May | $597 | $0 | $137 | $0 |
| Jun | $711 | $0 | $0 | $573 (₹50K) |
| Dec 2027 | $1,710 | $0 | $0 | $1,710 (₹1.5L) |

v2: if the Start tier is not approved, plan for GCP cash of about ₹21K in late January rising to ₹63K by June. Approval after about Jan 20 meant the gap was paid in cash, roughly ₹20K to 30K per month of delay.

### A.6 Why v3 differs from v2

Launch month, v2 Option 4 ₹33.7K against v3 stack A ₹23.1K, a difference of about ₹10.6K (v2 lines are rounded, so the split is approximate):
- GCP lines about -₹5.5K: load balancer and NAT ₹5.9K to ₹2.4K, staging ₹2.6K to ₹0.9K, Cloud SQL ₹5.9K to ₹5.7K.
- Upstash, Cloudflare Pro, Sentry and tools about -₹3.1K: Cloudflare Pro dropped, Sentry free at launch.
- LiveKit -₹1.9K: the 540p / 800 kbps cap.

Month 6, ₹1.47L to ₹1.15L: LiveKit about -₹20.8K from the cap, GCP lines about -₹5K, tools about -₹3K, the rest rounding.

Month 12, v2 Option 4 ₹2.19L against v3 stack A ₹3.03L (₹3.35L on-demand in v3.1): v2 assumed own media nodes from month 12; v3 switches only when the trigger fires (month 15 in Base), so month 12 still carries the LiveKit Cloud bill.

Other changes: v2 priced engineering time and v3 reports break-even hours (section 2.4); the Cloud SQL uplift went from 25% to 20%; the DigitalOcean reference sizing went from $104 to $72; the credit burn was recomputed with Vision counted as GCP spend and the day-90 expiry; the recommendation changed from stack A to stack B (v3.1 then moved the database from the VM to Cloud SQL, stack B2). Section 3.2 lists each correction.

---

## Appendix B. Price book

Every price the model uses, with its status. "Verified" means read on the vendor's own page on 2026-10-14; "Third-party" means a price mirror; "Est." means estimated or from a vendor blog.

| Vendor | Item | Value | Status | Source |
|---|---|---|---|---|
| Google Cloud | Free trial | $300, 90 days; unspent credit kept on upgrade; expires at day 90 | Verified | [FAQ](https://cloud.google.com/signup-faqs) |
| Google Cloud | Start tier | $2,000, 12 months; Workspace Business Plus 12 months | Verified | [Start tier](https://cloud.google.com/startup/pre-funded) |
| Google Cloud | Cloud Run | Mumbai is Tier 1. Instance billing for 1 vCPU / 1 GiB always on: $52.56 a month. Request billing about 33% more per vCPU-second. Free quota 240K vCPU-seconds (instance billing) or 2M requests | Verified | [pricing](https://cloud.google.com/run/pricing) |
| Google Cloud | Cloud Run WebSockets | Subject to the request timeout, at most 60 minutes | Verified | [docs](https://cloud.google.com/run/docs/triggering/websockets) |
| Google Cloud | Cloud Run domain mapping | Preview, not for production. Supported regions: asia-east1, asia-northeast1, asia-southeast1, europe-north1, europe-west1, europe-west4, us-central1, us-east1, us-east4, us-west1. asia-south1 is not listed | Verified | [docs](https://docs.cloud.google.com/run/docs/mapping-custom-domains) |
| Google Cloud | Cloud Run static outbound IP | Direct VPC egress or a connector, `--vpc-egress=all-traffic`, Cloud NAT with a reserved address | Verified | [docs](https://cloud.google.com/run/docs/configuring/static-outbound-ip) |
| Google Cloud | Cloud SQL | db-g1-small $0.035 an hour, db-f1-micro $0.0105 an hour; vCPU $0.0413 an hour; memory $0.007 per GiB-hour; HA doubles compute; SSD $0.17 per GB-month (HA $0.34); backups $0.08 per GB-month. Default-region list | Verified | [pricing](https://cloud.google.com/sql/pricing) |
| Google Cloud | Cloud SQL Mumbai uplift | About +19.8% against the default-region list | Third-party | [cloudprice.net](https://cloudprice.net/) |
| Google Cloud | Cloud SQL sizes used | 1 vCPU / 3.75 GB / 20 GB non-HA $64.9; 2 vCPU / 7.5 GB / 50 GB non-HA $132.5; 2 vCPU / 7.5 GB / 100 GB non-HA $146.7 and HA $285.5; HA premium $63.3, $128.5 and $138.7; db-g1-small with 20 GB $36.3 | Est. (list rates with the 20% Mumbai uplift) | Computed from the Cloud SQL rows above |
| Google Cloud | Budget spend caps | Available only for the Gemini API, Vertex AI (Agent Platform), Cloud Run and Cloud Run functions. They do not pause fixed usage such as compute and storage. Alert-only budgets notify at set thresholds | Verified | [docs](https://docs.cloud.google.com/billing/docs/how-to/budgets-spend-caps) |
| Google Cloud | Cloud SQL SLA | HA only (Enterprise 99.95% or better, Plus 99.99% or better); shared-core and single-zone instances excluded | Verified | [SLA](https://cloud.google.com/sql/sla) |
| Google Cloud | Application Load Balancer | $0.025 an hour for up to 5 forwarding rules ($18.25 a month), US pricing, plus data processing | Verified (US list) | [network pricing](https://cloud.google.com/vpc/network-pricing) |
| Google Cloud | Cloud NAT | $0.0014 per VM-hour (up to 32 VMs), $0.045 per GiB processed, $0.005 per IP-hour | Verified | [network pricing](https://cloud.google.com/vpc/network-pricing) |
| Google Cloud | Compute Engine, Mumbai on-demand | e2-standard-2 $58.75 (1-year commitment $37.01), e2-medium $29.38, e2-small $14.69. e2-standard-4 and e2-standard-8 modelled as 2x and 4x | Third-party | [gcloud-compute.com](https://gcloud-compute.com/) |
| Google Cloud | Compute Engine SLA | Single instance (non-memory-optimized) at least 99.9%; instances in multiple zones at least 99.99%; load balancing at least 99.99%. Downtime is loss of external connectivity or persistent disk access | Verified | [SLA](https://cloud.google.com/compute/sla) |
| Google Cloud | Disk, snapshots, static IP | $0.12 per GB-month, $0.031 per GB-month, $3.65 a month | Est. (model inputs) | Check the calculator |
| Oracle | Always Free Arm compute | 1,500 OCPU-hours and 9,000 GB-hours a month (2 OCPU / 12 GB); 200 GB block volume storage; instances must be created in the home region | Verified | [Oracle](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm) |
| Oracle | Idle reclaim | Idle if over 7 days p95 CPU, network and (Arm) memory are all under 20%. The page states no exemption for Pay As You Go accounts | Verified | Same page |
| Oracle | Capacity | "Out of host capacity" errors are documented; upgrading to Pay As You Go gives access to more shapes and Always Free resources stay free | Verified | Same page |
| Oracle | Support and SLA | No SLAs; no Oracle Support for Always Free-only accounts; one account per person; accounts idle for 30 days may be suspended or terminated | Verified | [FAQ](https://www.oracle.com/apac/cloud/free/faq/) |
| Oracle | Outbound data | First 10,240 GB a month free, then $0.025 per GB (APAC) | Verified earlier the same day | Oracle price list |
| Oracle | Volume backups | Up to 5 | Older source (2019 post) | Confirm in the console |
| DigitalOcean | Basic droplets | $24: 2 vCPU / 4 GB / 4 TB; $48: 4 vCPU / 8 GB / 5 TB | Verified | [pricing](https://www.digitalocean.com/pricing/droplets) |
| DigitalOcean | CPU-optimized droplets | $42, $84, $168 ($168: 8 vCPU / 16 GB, 6 TB included) | Verified | Same page |
| DigitalOcean | Transfer, billing | Overage $0.01 per GiB; allowance pooled at team level; BLR1 has droplets and Spaces. Bundled plans bill per second up to a 672-hour monthly cap. Per-resource v5 plans bill hourly with no cap (vCPU $0.0158219 an hour, memory $0.0040411 per GiB-hour, disk $0.000137 per GiB-hour). The $48 plan (4 vCPU / 8 GiB / 160 GiB / 5,000 GiB) is $0.07143 an hour | Verified | [billing](https://docs.digitalocean.com/products/droplets/details/pricing/), [pricing](https://www.digitalocean.com/pricing/droplets) |
| DigitalOcean | Managed Postgres | Single node from $15 (1 GiB); HA from $30 primary + $30 standby; 7-day PITR | Verified | [docs](https://docs.digitalocean.com/products/databases/postgresql/details/pricing/) |
| DigitalOcean | Managed Postgres change | From Oct 15, 2026 (accounts that never created a cluster) and Nov 30, 2026 (all accounts): Standard Edition no longer offers plans above 4 GiB or standby and read-only nodes. Advanced Edition starts at $130 | Verified | Same page |
| AWS | Lightsail | IPv4 bundles $24 (2 vCPU / 4 GB / 80 GB / 4 TB), $44 (8 GB / 5 TB), $84 (16 GB). Mumbai gets half the transfer allowance; overage from $0.09 per GB | Verified | [pricing](https://aws.amazon.com/lightsail/pricing/) |
| AWS | Lightsail managed databases | Exist, with 7-day PITR | Price not verified | n/a |
| AWS | RDS for PostgreSQL, Mumbai | Single-AZ per month: t4g.micro $15.33, t4g.small $30.66, t4g.medium $61.32, t4g.large $121.91. Multi-AZ doubles it. gp3 $0.131 per GB-month (single-AZ); backup storage $0.095 per GB | Verified (AWS price list) | [RDS](https://aws.amazon.com/rds/postgresql/pricing/) |
| AWS | Credits | New-account Free Tier $100 + $100 over 6 months; Activate Founders $1,000 | Verified | [Activate](https://aws.amazon.com/startups/credits) |
| Azure | Central India | B1MS $0.0245 an hour, B2S $0.098 an hour; storage $0.131 per GB | Verified (retail prices API) | [API](https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices) |
| Azure | Free account PostgreSQL | B1ms for 12 months | Microsoft Learn page of about 2024; confirm | n/a |
| Azure | Azure for Startups | Up to $5,000 | Verified | [Microsoft](https://learn.microsoft.com/en-in/startups/microsoft-for-startups/overview) |
| Supabase | Free plan | Pauses after about a week of inactivity; paid plans do not pause | Verified | [pricing](https://supabase.com/pricing) |
| LiveKit | Plans | Build $0 (5,000 min, 50 GB, 100 connections); Ship $50 (150,000 min, 250 GB, 1,000 connections); Scale $500 (1.5M min, 3 TB, 5,000 connections, region pinning, metrics export) | Verified | [pricing](https://livekit.com/pricing.md) |
| LiveKit | Overage | Ship $0.0005 per participant-minute and $0.12 per GB; Scale $0.0004 and $0.10 | Verified | Same page |
| LiveKit | Quotas | When a quota is reached, new operations of that kind fail. Build is a hard cap and paid plans bill overage. Server API limit 1,000 requests a minute. No spend cap found. The pricing page lists 99.99% uptime on all plans | Verified | [quotas](https://docs.livekit.io/home/cloud/quotas-and-limits/), [pricing](https://livekit.com/pricing.md) |
| LiveKit | Self-hosting benchmark | On a c2-standard-16: 150 publishers to 150 subscribers at 720p, 85% CPU, 51,068 packets a second in and 762,749 out. Load-test traffic on LiveKit Cloud counts toward allowances | Verified | [benchmark](https://docs.livekit.io/home/self-hosting/benchmark/) |
| LiveKit | 540p preset, regions | 960x540 at 30 fps, 800 kbps. An India region group exists | Verified | LiveKit docs |
| LiveKit | Startup Program | Scale fee waived 1 year and $10K credits. Eligibility not published | Verified (post) | [LiveKit](https://community.livekit.io/t/introducing-the-livekit-startup-program-your-whole-stack-on-us/2074/1) |
| Cloudflare | Startups, R2 | $10K for bootstrapped companies; R2 $0.015 per GB-month with free egress | Verified | [startups](https://www.cloudflare.com/forstartups/), [R2](https://developers.cloudflare.com/r2/pricing/) |
| Cloudflare | Realtime SFU and TURN | $0.05 per GB egress for both; the first 1,000 GB a month is free and shared; publish traffic is free; the WebSocket adapter bills at the same rate | Verified | [pricing](https://developers.cloudflare.com/realtime/sfu/pricing/) |
| Cloudflare | Realtime SFU limits | 50 API requests per second per session; tracks time out after 30 seconds without media; codecs H.264, H.265, VP8, VP9, AV1 and Opus, G.711; adapters output PCM audio and JPEG video | Verified | [limits](https://developers.cloudflare.com/realtime/sfu/limits/) |
| Cloudflare | RealtimeKit Flutter SDKs | Discontinued | Verified | [release notes](https://developers.cloudflare.com/realtime/realtimekit/release-notes/flutter-core/) |
| Cloudflare | WebSockets | Supported on all plans. Idle connections are closed, so a heartbeat is needed. Releases can restart servers and drop sockets. The WAF inspects only the upgrade request. Session affinity is needed behind a Cloudflare load balancer | Verified | [docs](https://developers.cloudflare.com/network/websockets/) |
| Cloudflare | Free rate limiting | 1 rule, IP only, 10-second period and block (Pro 2 rules, Business 5) | Verified | [docs](https://developers.cloudflare.com/waf/rate-limiting-rules/) |
| Cloudflare | Tunnel | Full WebSocket support; connections are outbound-only. The Tunnel price is not verified, and neither is the Load Balancing price (an older article says $5 a month for 2 origins) | Verified (WebSockets only) | [FAQ](https://developers.cloudflare.com/cloudflare-one/faq/cloudflare-tunnels-faq/) |
| Upstash | Redis | Fixed 250 MB $10, 1 GB $20, Prod Pack +$200; pay-as-you-go $0.20 per 100K commands | Verified | [Upstash](https://upstash.com/pricing/redis) |
| Razorpay | Gateway | 2% + 18% GST (2.36%) on UPI and cards; 0% for 90 days or ₹5L for accounts activated from Jul 1, 2026, plus a ₹199 KYC fee; UPI above ₹2,000 carries 0.4% network MDR from Oct 15, 2026 | Verified | [Razorpay](https://razorpay.com/blog/razorpay-payment-gateway-pricing-explained/) |
| Razorpay | RazorpayX | ₹5 + ₹0.90 GST on a ₹10,000 payout (example); Lite closed to new merchants | Verified | [billing](https://razorpay.com/docs/x/manage-teams/billing/) |
| Stores | Play and Apple | Play India 15% on the first $1M a year, then 30%; Apple Small Business Program 15% | Verified | [Play](https://support.google.com/googleplay/android-developer/answer/112622), [Apple](https://developer.apple.com/app-store/small-business-program/) |
| Android | Play Integrity quota | Default 10,000 requests a day | Verified | [docs](https://developer.android.com/google/play/integrity/setup) |
| SMS | DLT | ₹5,900 + GST a year (Jio, Airtel, Vi); BSNL ₹4,000 + GST | Est. (vendor guide) | [SMSLocal](https://www.smslocal.in/blog/dlt-registration-guide/) |
| SMS | 2factor.in and market | 2factor.in Est. ₹0.15 to 0.25 per SMS; market ₹0.10 to 0.18 for specialist OTP routes, up to ₹0.45 | Est. (2factor.in page blocked) | [MessageCentral](https://messagecentral.com/blog/sms-otp-pricing-india) |
| Firebase | Phone Auth in India | $0.07 per SMS | From `architecture.md` §9.1 | n/a |
| Google Cloud | Vision SafeSearch | First 1,000 a month free, then about $1.5 per 1,000 | `architecture.md` §17.3; verify | n/a |
| Chat vendors | Sendbird, Stream | About $399 and $499 a month for 5,000 monthly users | Est. | [Sendbird](https://sendbird.com/pricing/chat) |
| Agora | RTC rates | Audio $0.99, Video HD $3.99, Full HD $8.99, 2K $15.99 per 1,000 participant-minutes; 10,000 free minutes a month. The audience-only low-latency tier is $0.59 for audio and $1.99 for HD video | Verified | [Agora](https://www.agora.io/en/pricing/agora-rtc/) |
| Hetzner | Singapore | CPX11 about €8 to 9; overage $8.49 per TB | Verified | [Hetzner](https://www.hetzner.com/cloud-singapore/) |
| pg-boss | Features and requirements | `SKIP LOCKED` job claims, retries, dead-letter queues, scheduling and singleton jobs; PostgreSQL 13 or later and Node 22.12 or later; maintained by one person | Verified | [GitHub](https://github.com/timgit/pg-boss) |
| WAL-G | Encryption | libsodium or PGP encryption through environment variables; off by default | Verified | [docs](https://github.com/wal-g/wal-g/blob/master/docs/PostgreSQL.md) |

Not verified: 2factor.in rates, KYC, PAN and penny-drop fees, the Lightsail managed database price, Sentry and Workspace prices, Vultr and DigitalOcean managed details beyond the above, Start tier and LiveKit program eligibility, whether Azure's free PostgreSQL offer is still current, the Cloudflare Tunnel and Load Balancing prices, the default WebSocket timeout of Google's load balancers, and the date of the RealtimeKit Flutter discontinuation.
