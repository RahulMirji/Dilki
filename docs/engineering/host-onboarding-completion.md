# Host onboarding completion

After a video is submitted, the server derives the host's next step from verification, language confirmation, and current Host Terms evidence.

## Host dashboard and discovery

The dashboard uses the account photo/name from the shell summary and confirmed host languages from availability in the readiness checklist. The [approved dashboard redesign](host-dashboard-design.md) supplies the blue availability card, Voice/Video preferences, Today grid, and scoped floating navigation. Personal photos are read through the refreshing API client, including when the server advertises a different loopback/LAN origin. The dashboard does not depend on the reserved host-profile editor API.

Availability remains HTTP-based. Apply additive migration `202611280004_host_presence_ownership` before deploying the updated backend. It adds `host_profiles.presence_version` without changing channel preferences, account data, or consent evidence. The application can roll back while retaining the column. New clients send the returned `lease_id` on writes; existing explicit availability requests remain compatible. Heartbeats set `renew: true`, require a matching live lease, and cannot acquire presence after expiry. Acquiring presence or explicitly going Offline changes the generation; late writes from an older generation fail with `HOST_AVAILABILITY_CHANGED`. A live lease belongs to one device, including Offline and channel changes; another device receives `HOST_ONLINE_ON_ANOTHER_DEVICE` and must wait or go offline on the owning device. No automatic takeover is provided.

Responses include `owned_by_this_device`, `lease_id`, `expires_at`, `server_time`, and readiness evidence (`languages_confirmed`, `terms_accepted`, and `missing`). The dashboard and discovery read the same database eligibility view. Voice/Video preferences persist independently; stored Chat preferences remain untouched by the redesigned screen; changing preferences never renews a lease. Disabling the last Voice/Video channel while online is rejected with the existing missing-channel requirement. Calls and chat remain unavailable in this slice.

The owning foreground app renews every 15 seconds, across dashboard navigation. Backgrounding stops renewal; the server lease expires 45 seconds after the last accepted heartbeat. Resume/reconnect reads current availability first and immediately renews only an owned live lease. An expired lease requires an explicit Online action. A conservative local deadline prevents a disconnected dashboard from displaying Online indefinitely. Failed or ambiguous writes are reconciled by a read; unavailable confirmation is shown as connection uncertainty. Signing out or losing host eligibility invalidates pending responses and stops renewal. Device permission synchronization applies the server's returned session and can clear presence.

Connected viewer feeds and open profiles poll presence every 15 seconds, refresh on foreground/reconnect, and label failed checks as unconfirmed. Explicit Offline is visible on the next successful poll; heartbeat loss is visible within 45 seconds plus one poll interval. Offline hosts retain their discoverable profile. Unsupported activity and earnings are explicitly unavailable: `GET /host/stats` returns `available: false`, and shell earnings are null. The dashboard never interprets the placeholder zeroes as measured activity. The Connection health panel and Call history, Earnings, and Preview shortcut cards are removed from the dashboard.

Focused regression coverage lives in `apps/backend/test/users.test.ts`, `apps/mobile/test/unit/host_ops_dash_test.dart`, `host_dashboard_layout_test.dart`, `host_discovery_test.dart`, and `host_photo_test.dart`. It covers the real database host/viewer/device loop, stale renewals, expired leases, committed requests with lost responses, stale refreshes, background/resume, sign-out races, readiness, authenticated photos, unavailable metrics, and all five locales at small sizes with enlarged text. The full dashboard redesign and readiness layout supersede every original screen 24 SVG frame; the old SVGs remain historical references.

## Journey

1. Confirm host languages when required.
2. Keep pending applications on the centered review screen, with no guest exit. A confirmed Log Out action lets the applicant switch accounts.
3. Read approval or rejection from the existing authenticated status endpoint. Poll every 30 seconds while pending, pause while backgrounded, and refresh on resume.
4. Show the approved illustration and supplied success animation. Continue setup uses the current session; a tutorial flag alone cannot grant dashboard access.
5. Load current guidelines and Host Terms, record acceptance, and apply the returned session.
6. Open Host Dashboard only for an active host. The existing shell summary refreshes when the session's role or host stage changes. New hosts start offline.

Reopening the application follows its durable server stage. Completed hosts open their dashboard directly. Failed requests retain the last confirmed status or show a retryable setup error.

## Existing APIs

| Action | Endpoint |
|---|---|
| Admin decision | `POST /admin/v1/verifications/:id/decision` |
| Review status and session | `GET /v1/host/verification/status` |
| Confirm languages | `GET /v1/host/languages`, `POST /v1/host/languages` |
| Guidelines and terms version | `GET /v1/host/tutorial` |
| Accept terms and activate | `POST /v1/host/terms/accept` |
| Account summary | `GET /v1/shell/summary` |
| Availability | `GET /v1/host/availability`, `POST /v1/host/availability` |
| Initial activity | `GET /v1/host/stats` |

This change reuses these APIs and the generated transport. It adds no endpoint or schema migration. Instant background notifications, call processing, and earnings calculations are outside this slice. The existing activity endpoint returns zero activity for newly activated hosts.

## Assets

- `docs/engineering/verification_success_reference.gif`: byte-identical copy of the user-supplied GIF, retained outside the app bundle as a reference asset. Original size 480 × 480, 13 frames, 1.3 seconds. The current screen uses a native check overlay so its outer edges stay transparent without a white circle or backing.
- `apps/mobile/assets/verification/host_verification_success.webp`: generated with the built-in `image_gen` tool on 28 November 2026. Transparent background, resized to 768 × 702 and encoded as WebP for the app. This is illustration artwork, not a replacement for Dilki's logo.

Generation prompt, verbatim:

> Use case: illustration-story. Asset type: transparent hero illustration for Dilki mobile host-verification success screen, displayed about 210 pixels wide. Primary request: a polished, warm, minimal flat illustration of a young adult Indian woman host after successful identity verification. She has medium warm brown skin, dark softly shaped hair, a coral top, and a relaxed joyful closed-eye smile, holding a small blue smartphone near her shoulder. A restrained blue verification badge accompanies her. Style: clean flat editorial vector-like shapes, gently rounded geometry, consistent with a friendly mobile app, refined and simple enough to read at small sizes. Composition: centered waist-up or shoulders-up portrait in a soft pale peach circular halo, with only three tiny coral and blue celebratory accents, ample transparent margin, no full background rectangle. Color palette: periwinkle blue #5875FF, coral #FF5366, dark navy #102443, warm skin and pale peach. Text: none. Constraints: true transparent background; one adult subject; no typography, logos, watermark, green tick, 3D effects, glossy gradients, busy confetti, stock-art scenery, or UI mockup. Deliver one compact, cohesive standalone illustration.

## Verification

The native animation shares the illustration's existing bounds. A blue verification ring and video icon appear over the artwork for 1.5 seconds. A solid green circle with a white tick then replaces the artwork for 1.5 seconds; the app background remains visible outside the circle, with no illustration showing through it or white outer container. When this stage completes, the badge disappears and the illustration returns immediately, without a crossfade or extra delay. The artwork stays mounted during the badge so the reveal reuses the decoded image. The heading and action stay in place. It plays once per screen mount; reduced motion reveals the artwork immediately.

`test/unit/host_completion_test.dart` checks centered pending content, the removed guest action, all five languages on small screens with large text, overlay timing and layout stability, and the complete approval/setup/dashboard path through the production repositories with a test HTTP transport. The journey also checks that failed terms acceptance cannot activate the host.

Existing backend integration tests cover durable decisions, language and terms gates, activation, and initial offline state. Changed pending/result screens replace their obsolete design-frame comparisons with responsive layout and behavior checks; banner parity remains covered.

## Rejection result

Rejection uses the same centered, scrollable safe-area layout as approval, with a 200-pixel illustration and the action directly below the reason card. The card displays a localized title for the exact admin-selected reason plus recording guidance. Liveness guidance refers to a fresh recording and its script, not gestures. Permanent results retain the selected reason, omit recording guidance, and offer the configured support link instead of recording.

Waiting, overdue, offline, approved, rejected, cooldown and permanent status content uses the standard 24-pixel side margins, matching the method screen. Cards and actions fill the available width; headings retain a 342-pixel cap for balanced line breaks. Video review, upload and retry use the same full available width for the preview and Submit button. The preview preserves its 9:16 ratio; shorter viewports scroll instead of narrowing or cropping it.

The retry subtitle has been removed as requested. The heading leads directly into the reason card.

The existing status endpoint supplies `reason`, `permanent`, `can_reapply`, and `retry_after`. Mobile retains permanent reasons and converts the relative retry delay to a displayed local date/time. Recording remains disabled while the server disallows it; the controller refreshes at the supplied deadline and on app resume. There is no new endpoint or change to the backend decision policy. Reapply still enters route 07, which starts the existing verification process with a fresh challenge.

`test/unit/host_rejection_test.dart` covers all six API reasons, permanent decisions, retry timing, pending-to-rejected navigation through the production HTTP repository, the recording action, and all five languages at large text sizes on a small screen. `test/unit/auth_flow_test.dart` covers fetching a durable rejected session after the previous app container has been destroyed.

Retry artwork: `apps/mobile/assets/verification/host_verification_retry.webp`, generated with the built-in `image_gen` tool on 28 November 2026 using the success illustration as the character/style reference. The artwork is resized to 768 × 702 and encoded as WebP with transparent alpha preserved. Together, the two bundled status illustrations use about 81 KB.

Generation prompt, verbatim:

> Use case: illustration-story. Asset type: transparent hero artwork for the Dilki mobile verification retry screen, displayed 200 logical pixels tall. Input image: style and character reference, the existing Dilki verification-success illustration. Create a sibling retry illustration matching the SAME adult Indian woman, warm brown skin, long softly shaped navy hair, small bindi, gold earrings, coral top, blue smartphone, flat rounded editorial drawing style, palette and pale peach circular halo. Change her expression to calm, reassuring, open-eyed with a small hopeful smile, looking at the phone ready to record again. Replace the blue check badge with a restrained blue circular retry-arrow badge. Retain the same close shoulders-up composition, relative character size, circular crop, and two tiny coral/blue accents. Keep this friendly and professional, no sadness or alarm. Palette: blue #5B7CFA, coral #E94B4B, dark navy #10233F, warm skin, pale peach halo. True transparent alpha outside the halo, no rectangular background, no white container or border. Text: none. No checkmark, red cross, exclamation mark, gradients beyond subtle reference shading, extra props, typography, logo, watermark, or UI mockup. One cohesive compact standalone illustration.

## Recording preview and submission

Stopping the camera returns the original recording for local review without running the encoder. On Android, a lightweight inspection checks both finalized tracks and actual sample timestamps first. A stalled camera can report successful finalization while producing only a short video track beside full-length audio; that incomplete take must be recorded again, rather than entering Review and failing later on Submit. The camera preview listens to its availability and detaches before native disposal; the finishing state also removes the live preview. This prevents the disposed-controller error that previously painted a red error box.

Only Submit starts native preparation. The submitting screen retains the same local preview and displays Preparing video before showing upload progress. Preparation keeps the existing metadata removal, audio/timing checks and 2 MB limit. Only the prepared bytes reach the upload repository. A failed upload reuses the prepared result, while a preparation failure keeps the original clip available for retry. Both failures offer Retake so an invalid recording cannot trap the applicant. Preparation failures show recording guidance rather than a network error. The preparer owns private temporary input/output files and cleans both on completion or cancellation.

Preparation keeps the Submit button below the portrait in a gray disabled state, with Preparing video and a spinner inside the button. Once upload starts, that same button fills from left to right with Dilki blue and displays the actual upload percentage. Fill updates ease over 250 ms, or immediately with reduced motion. The label stays readable across the blue fill and gray remainder. No separate progress bar appears above the video. Every review/upload state reserves the same feedback space, so adding the Retry, Retake and error message cannot shrink the portrait or move the primary button. At 100%, the button shows Finishing with a spinner while server validation and submission complete. Retry restores the existing review controls. Loading and progress labels retain the Submit baseline, truncate safely on narrow screens, and announce the percentage only once.

Reopening the camera waits for the previous recording session to finish native disposal. The controller reuses raw Uint8List data instead of cloning it and drops the prepared cache on Retake, startup retry, or a fresh challenge. The existing byte-based playback and preparation interfaces still create their own private temporary files. System Back is blocked during countdown, recording, local finishing, preparation, and upload.

Focused camera, preparer, controller, playback and layout tests cover immediate review, mounted-preview disposal, delayed camera teardown, no preparation or upload before Submit, duplicate-submit protection, recovery from preparation failure, cache replacement, Back handling, accessible progress feedback, and reuse after upload failure. Native encoding still takes device-dependent time after Submit; this change moves that work out of preview loading.
