# Online-first host discovery

Home discovery lists available online hosts first, ordered by their most recent offline-to-online transition, then UUID descending for equal timestamps. Busy hosts follow in the same recency order. Offline hosts retain activation-date/UUID order. Existing filters, legal consent, verification, account restrictions, blocks and call-admission checks remain authoritative.

## Online timestamps and rollout

Apply `202612030001_discovery_online_recency` before deploying the API. It adds nullable `host_profiles.went_online_at`, a trigger and one ordering index. The trigger records the database time when the existing presence generation changes into an online lease. Heartbeats, channel edits, foreground resumption within a valid background lease and repeated Online requests do not move a host upward. Offline/logout does not erase the last transition time.

The trigger also covers the existing API writer during rollout. Historical start times were not recorded, so existing hosts fall back to activation order until their next genuine Online transition. The migration does not manufacture historical timestamps or reset availability, accounts or sessions.

New cursors contain presence group, sort time, UUID and filter signature. Incoming legacy activation cursors remain readable and continue their old ordering until refresh. Drain old API instances before routing new pagination requests across versions; old readers cannot interpret new cursors. Updated mobile code refreshes after `HOST_CURSOR_INVALID` rather than retrying an unusable cursor forever.

Application rollback can retain the additive column, trigger and index. Keep stored timestamps and all account/session/call data. No destructive database rollback is necessary.

## Query and client cost

The API reads 20 hosts plus one lookahead row. It fills the online group before consulting busy or offline groups. Ordered `host_profiles` scans use the new B-tree expression index on `(COALESCE(went_online_at, activated_at) DESC, user_id DESC)`; offline/legacy pages reuse the activation index. A lateral eligibility lookup preserves the existing discovery view without sorting the whole catalog by a volatile computed Online flag. A cheap raw-lease check eliminates expired candidates before expensive eligibility checks in the online group.

Only actual Online transitions change the new index keys. There is no additional expiry index to force an index update on every heartbeat. Selective filters or sparse availability can still require scanning many profile candidates; this is not a universal `O(log N + page size)` guarantee.

On 3 December 2026, a disposable PostgreSQL 18 database with 100,000 synthetic approved hosts, real session/device/consent rows and the actual discovery query produced these local query timings:

| Scenario | First run | Subsequent runs |
|---|---:|---:|
| 10,000 online, recent hosts available | 2.322 ms | 0.418–0.444 ms |
| Only 10 online, at the old end of the index | 27.933 ms | 20.421–20.567 ms |
| All hosts offline, online-group lookup | 34.660 ms | 22.582–23.291 ms |

The plans used the ordering index and had no catalog-wide sort. Existing consent/review subqueries retain their small eligibility sorts. These numbers measure the online selection query, not full HTTP latency, concurrent throughput, production capacity or call media. The disposable database was deleted; the local development database was not used for benchmark fixtures.

Mobile deduplicates loaded hosts with a set, then sorts only those loaded cards by presence and server timestamp. Existing 15-second presence checks carry timestamps in the same response, so loaded hosts reorder without another timer or request. Hosts outside loaded pages are also checked through a bounded recent-online snapshot while the viewer is past the first three cards. This reuses the presence cadence rather than adding a timer or a real-time subscription.

At high concurrency, active viewers and polling frequency matter more than registered-account count. Measure the existing presence traffic and eligibility checks before adding caching or event delivery. A shared cache must preserve per-viewer blocks and live eligibility. Do not advertise a production capacity target from the local single-query benchmark.

## Verification

Backend coverage includes real availability transitions, unchanged heartbeat/channel timestamps, deterministic ties, online/busy/offline page boundaries, legacy cursors, filters and existing Safety enforcement. Mobile coverage checks timestamp ordering, live transitions, heartbeat stability, offline placement, old payload compatibility and cursor recovery. No Android APK build is required for these backend and Flutter tests.

## New-online notification

First-page responses include `observed_at`, recorded by PostgreSQL before reading the page. While the first three host cards are outside the content viewport, mobile immediately checks `GET /hosts?recent_since=<observed_at>` and repeats on the existing 15-second presence cadence. The query reuses the online-recency B-tree ordering, returns at most five available online hosts, and preserves language/mode filters, eligibility and blocks. It does not replace the cached full feed.

The mobile queue rejects initial-snapshot replays, duplicates, obsolete refresh/filter responses and historical starts. A monotonic timestamp/UUID floor prevents a displaced older arrival from returning just because a newer host went offline. Hosts who genuinely go online again can rejoin with their new timestamp. Successful feed refreshes clear the notification; failed refreshes do not mark it read. App backgrounding and covered pages use the existing polling pause.

Presence polling is guarded per feed generation. An outstanding request from an older filter selection cannot delay a poll for refreshed results, and completing that old request cannot release the current generation's poll guard.

The pill appears only beyond the third actual card boundary, accounting for banner/notice height and responsive card sizing. It shows at most five borderless circular portraits. `avatar_preset_id` resolves through the bundled reviewed avatar catalogue; uploaded/unknown photos retain the authenticated photo cache fallback. Older APIs without `observed_at` keep normal feed behavior without fabricating notifications.

## Filters and UI previews

The filter sheet gets language codes and localized labels from `GET /hosts/filters`, using the same supported-language catalogue as host onboarding. Apply sends the selected codes and optional `VOICE` or `VIDEO` mode to `GET /hosts`. A host must support the chosen call channel and speak at least one selected language. All modes and an empty language selection omit those query parameters. The server filters PostgreSQL records before pagination and preserves eligibility and block checks. Age groups remain hidden while the API returns `age_groups: null`.

Apply reads the controller's latest draft, including rapid selections before a UI repaint. Closing the sheet discards unapplied changes. Reset clears the draft; Apply then reloads the unfiltered first page. Changing filters clears old cards and cursors while loading. Failed filtered requests cannot substitute the unfiltered offline cache; a failed refresh of the same selection can retain its last verified results with presence marked uncertain.

Loading placeholders start at the same position as the loaded cards, without a search placeholder. The top fade tracks both scroll activity and content-metric changes, including shorter filtered results and controller replacement. All five host tabs use the same navigation inset, so changing tabs does not move the capsule horizontally.

These Flutter-rendered previews use test fixtures and bundled avatar artwork, without live account data: [Home and navigation](images/discovery-home-native.png), [filter sheet](images/discovery-filters-native.png). Quick Match swaps voice/video icons every two seconds with a visual shake only, pauses when scrolling or covered/backgrounded, and respects reduced motion. The user navigation capsule is narrower than the five-tab host capsule while retaining comparable item spacing.
