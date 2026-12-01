# Android calling: PR #39 review follow-up

The supplied review examined PR #39 at `7481478`. Its observations were checked against the implementation and exercised with focused regression tests. Ten defects were fixed. One observed behavior is retained deliberately: notification Decline opens the app for authenticated rejection. That is a valid UX improvement request, rather than an incorrect observation, but a receiver alone cannot safely perform authenticated rejection when the app engine is absent.

## Finding decisions

| # | Observation | Decision and evidence |
|---|---|---|
| 1 | In-call bottom sheets stop the camera. | **Fixed.** Flutter keeps the underlying route's TickerMode enabled beneath a translucent sheet and disables it under an opaque page. Camera visibility follows that rendered visibility; PiP eligibility is separate and stays disabled while a sheet owns the controls. Widget tests exercise Chat, opaque navigation, and return without automatic camera restart. |
| 2 | Notification Decline opens MainActivity. | **Retained intentionally.** The current boundary requires visible, authenticated API validation. Native preferences contain no bearer/refresh credentials. Background rejection needs a separately designed, authenticated worker/capability flow for process death, logout, expiry and retries. This change does not fake a successful decline or start a second media engine. |
| 3 | Notification actions wait behind token/device/permission registration. | **Fixed.** Action dispatch independently reads the persisted native session scope before registration HTTP completes. The authenticated call API still enforces the exact owning session/device. A blocked-registration regression proves the decision can complete first. |
| 4 | A transient GET/Decline failure loses the pending tap. | **Fixed.** Native reads are non-destructive. Dart retries within the remaining invitation lifetime and acknowledges only a handled delivery. A unique delivery ID prevents an older Open acknowledgement from deleting a newer Answer. A fresh user tap can retry a previous permission-blocked Answer. |
| 5 | Device/server clock skew rejects valid incoming hints. | **Fixed.** FCM serialization adds `sent_at_ms`. Native derives a bounded relative lifetime and anchors it to elapsed time; pending actions also check boot identity. Dart receives remaining milliseconds rather than comparing a server UTC deadline with the phone clock. Tests cover clock offsets in either direction, invalid lifetimes, and legacy payload compatibility. |
| 6 | Opening the notification body prevents restoration on re-lock. | **Fixed.** Open and Answer preserve the nonterminal invitation/nonce. The activity intent carries the bounded hint needed to rebuild presentation after a cold start. Decline, cancellation, expiry and leaving the incoming page still retire it. |
| 7 | An ended screen can appear in PiP during slow media teardown. | **Fixed.** A terminal compact call renders an empty surface and defers summary navigation until the activity resumes outside PiP. A delayed-disconnect widget regression checks that the summary never enters the pinned view. |
| 8 | A permission result can arrive before resumed lifecycle state. | **Fixed.** After an actual permission request, acceptance can wait up to two seconds for visible resume. It still refuses invisible acceptance, checks the ring deadline and cancels safely when the controller disappears. Tests deliver the permission result before resume and also omit resume entirely. |
| 9 | A ringing host without notification permission/registration is ended locally on pause. | **Fixed.** Pausing alone is not a rejection of an undisposed host invitation. The backend ring deadline remains authoritative; this neither guarantees notification delivery nor extends the presence lease. An explicit Decline/No Answer decision is still synchronized. |
| 10 | A worker reserves 20 rows and runs five serial groups behind slow provider requests. | **Fixed.** Each worker claims only its four available provider slots. Other replicas can deliver the remaining work while the first four requests wait. A real database concurrency regression holds one worker's sends and proves a second worker can deliver the next invitation. This is not a throughput/load-test certification. |
| 11 | An empty Android package restriction bypasses the default. | **Fixed.** The sender validates its package restriction during construction. Missing configuration keeps the default; an empty or malformed configured value fails clearly before delivery. |

## Lifetime and delivery limits

FCM enforces the transport TTL. The relative native deadline is a bounded presentation hint, not proof that the server reservation is still ringing when a delayed message arrives. Cancellation is best effort. Authenticated GET/Accept/Decline and backend deadlines remain the authority, including when a stale hint is displayed. The legacy payload fallback still assumes a reasonable wall clock; deploy the updated sender and APK together to obtain the skew fix.

Native pending actions survive transient connectivity, not logout, a different session, expired lifetime or reboot. Answer never starts microphone capture headlessly. Decline's foreground launch is explicitly documented in the [Firebase handoff](android-firebase-setup.md).

## Verification

The isolated full mobile gate passes 1,388 tests, with 440 image-parity checks skipped because reference PNGs are absent. All 181 backend tests and 18 native JVM tests pass. Focused calling tests cover each fixed failure path; generated contract output has no drift. APK size, hashes and physical-device limits are recorded in the [floating-call handoff](android-floating-calls.md) and [size budget](mobile-size-budget.md). The original workspace's 12 unrelated edits remain excluded and preserved byte-for-byte. Firebase JSON remains ignored and untracked.

Two-phone screen-lock audio, native notification actions/vibration, PiP transitions and device audio routing still require physical acceptance. The review described static failure paths; unit tests and a compiled APK do not replace those phone checks. iOS runtime and idle background host availability remain deferred.

## Backend CI audit failure

The original GitHub backend run failed at `pnpm audit --prod --audit-level high`, before backend build/tests. Its production dependency tree included `@prisma/client > prisma > @prisma/dev > foreground-child > cross-spawn@7.0.6`. The reviewed [GHSA-ghv9-86vm-4v8m advisory](https://github.com/advisories/GHSA-ghv9-86vm-4v8m) identifies command injection when spawning Windows batch files and patches the affected 7.x range in 7.1.0. This is separate from the calling test results.

A narrowly versioned pnpm override pins vulnerable 7.x consumers to 7.1.0. The lockfile changes only that dependency and its references. The CI audit threshold and workflow are unchanged; no advisory is ignored. Frozen-lockfile installation passes with cross-spawn 7.1.0. The exact CI production audit reports no known vulnerabilities, all 181 backend tests pass again, and generated contracts have no drift with the patched tree.
