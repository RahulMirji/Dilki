# API endpoint file index

| Field | Value |
|---|---|
| Status | Mixed implementation and proposed skeleton index. Non-payout completion routes updated 8 December 2026 |
| Purpose | Locate the primary file for each HTTP operation and WebSocket message |
| Related | [API guidelines](./api-guidelines.md), [backend layout](./repo-structure.md), [non-payout completion runbook](./non-payout-api-completion.md) |

Paths in the file column start at `apps/backend/src/`. The catalogue specifies the caller, phase, implementation status and response for each operation. Proposed entries may reserve only an empty skeleton file; they do not prove a registered route. The fourteen implemented non-payout operations below point to their actual controllers or services. Their contracts and activation boundaries are in the non-payout runbook. In particular, the Firebase exchange remains an unplanned development entry.

## 2.1 Auth

| Method and path | Primary file |
|---|---|
| `POST /v1/auth/otp/send` | `modules/auth/application/send-otp.use-case.ts` |
| `POST /v1/auth/otp/verify` | `modules/auth/application/verify-otp.use-case.ts` |
| `POST /v1/auth/refresh` | `modules/auth/application/refresh-session.use-case.ts` |
| `POST /v1/auth/logout` | `modules/auth/application/logout.use-case.ts` |
| `GET /v1/auth/session` | `modules/auth/application/get-session.use-case.ts` |
| `POST /v1/auth/step-up/send` | `modules/auth/application/send-step-up-otp.use-case.ts` |
| `POST /v1/auth/step-up/verify` | `modules/auth/application/verify-step-up-otp.use-case.ts` |
| `POST /v1/auth/phone/exchange` | `modules/auth/application/exchange-phone-token.use-case.ts` |

## 2.2 Platform and system

| Method and path | Primary file |
|---|---|
| `GET /v1/health/live` | `platform/health/application/get-liveness.use-case.ts` |
| `GET /v1/health/ready` | `platform/health/application/get-readiness.use-case.ts` |
| `GET /v1/config` | `modules/config/application/get-public-config.use-case.ts` |
| `GET /v1/legal/{type}` | `modules/legal/application/get-legal-document.use-case.ts` |
| `POST /v1/legal/accept` | `modules/legal/application/accept-legal-documents.use-case.ts` |
| `GET /v1/help/articles` | `modules/help/api/help.controller.ts` |
| `POST /v1/help/articles/{id}/feedback` | `modules/help/api/help.controller.ts` |
| `GET /v1/safety` | `modules/help/api/help.controller.ts` |
| `GET /v1/app-info` | `modules/help/api/help.controller.ts` |
| `GET /v1/content/{key}` | `modules/content/application/get-content.use-case.ts` |

## 2.3 Account and profile

| Method and path | Primary file |
|---|---|
| `POST /v1/users/gender` | `modules/users/application/set-gender.use-case.ts` |
| `GET /v1/profile/options` | `modules/users/application/get-profile-options.use-case.ts` |
| `POST /v1/users/profile` | `modules/users/application/create-profile.use-case.ts` |
| `GET /v1/users/me` | `modules/users/application/get-my-profile.use-case.ts` |
| `PATCH /v1/users/me` | `modules/users/application/update-my-profile.use-case.ts` |
| `POST /v1/account/delete` | `modules/account/application/delete-account.use-case.ts` |
| `POST /v1/account/restore` | `modules/account/application/restore-account.use-case.ts` |
| `GET /v1/blocks` | `modules/blocks/application/list-blocks.use-case.ts` |
| `POST /v1/blocks` | `modules/blocks/application/block-user.use-case.ts` |
| `DELETE /v1/blocks/{user_id}` | `modules/blocks/application/unblock-user.use-case.ts` |
| `GET /v1/sessions` | `modules/auth/application/list-sessions.use-case.ts` |
| `DELETE /v1/sessions/{id}` | `modules/auth/application/revoke-session.use-case.ts` |
| `POST /v1/sessions/revoke-others` | `modules/auth/application/revoke-other-sessions.use-case.ts` |
| `POST /v1/account/phone/change/start` | `modules/account/application/start-phone-change.use-case.ts` |
| `POST /v1/account/phone/change/verify` | `modules/account/application/verify-phone-change.use-case.ts` |
| `POST /v1/account/data-export` | `modules/account/application/request-data-export.use-case.ts` |
| `PUT /v1/users/me/privacy` | `modules/users/application/replace-privacy-settings.use-case.ts` |

## 2.4 Devices

| Method and path | Primary file |
|---|---|
| `POST /v1/devices` | `modules/devices/application/upsert-device.use-case.ts` |
| `DELETE /v1/devices/{id}` | `modules/devices/application/delete-device.use-case.ts` |

## 2.5 Uploads

| Method and path | Primary file |
|---|---|
| `POST /v1/uploads/sign` | `modules/uploads/application/sign-upload.use-case.ts` |
| `POST /v1/uploads/{id}/complete` | `modules/uploads/application/complete-upload.use-case.ts` |
| `GET /v1/uploads/{id}` | `modules/uploads/application/get-upload.use-case.ts` |

## 2.6 Host onboarding

| Method and path | Primary file |
|---|---|
| `POST /v1/host/verification` | `modules/verification/application/verification.service.ts` |
| `GET /v1/host/verification/status` | `modules/verification/application/verification.service.ts` |
| `GET /v1/host/languages` | `modules/hosts/application/host-onboarding.service.ts` |
| `POST /v1/host/languages` | `modules/hosts/application/host-onboarding.service.ts` |
| `GET /v1/host/tutorial` | `modules/hosts/application/host-onboarding.service.ts` |
| `POST /v1/host/terms/accept` | `modules/hosts/application/host-onboarding.service.ts` |
| `GET /v1/verification/script-languages` | `modules/verification/api/verification.controller.ts` |
| `GET /v1/verification/challenge` | `modules/verification/application/verification.service.ts` |
| `GET /v1/host/eligibility` | `modules/verification/application/get-male-host-eligibility.use-case.ts` |
| `POST /v1/host/apply-male` | `modules/verification/application/apply-for-male-host.use-case.ts` |
| `POST /v1/host/revert` | `modules/hosts/application/revert-host-role.use-case.ts` |

## 2.7 Host operations

| Method and path | Primary file |
|---|---|
| `GET /v1/host/profile` | `modules/hosts/application/get-host-profile.use-case.ts` |
| `PUT /v1/host/profile` | `modules/hosts/application/replace-host-profile.use-case.ts` |
| `GET /v1/host/availability` | `modules/hosts/application/host-onboarding.service.ts` |
| `POST /v1/host/availability` | `modules/hosts/application/host-onboarding.service.ts` |
| `GET /v1/host/stats` | `modules/hosts/application/host-onboarding.service.ts` |
| `GET /v1/host/calls` | `modules/calls/application/list-host-calls.use-case.ts` |
| `GET /v1/host/calls/{id}` | `modules/calls/application/get-host-call.use-case.ts` |
| `GET /v1/host/reviews` | `modules/reviews/application/list-received-reviews.use-case.ts` |
| `POST /v1/host/reviews/{id}/report` | `modules/reviews/application/report-host-review.use-case.ts` |
| `GET /v1/host/leaderboard` | `modules/leaderboard/application/get-host-leaderboard.use-case.ts` |
| `GET /v1/host/level` | `modules/hosts/application/get-host-level.use-case.ts` |
| `GET /v1/host/followers` | `modules/hosts/application/list-host-followers.use-case.ts` |
| `GET /v1/host/schedule` | `modules/hosts/application/get-host-schedule.use-case.ts` |
| `PUT /v1/host/schedule` | `modules/hosts/application/replace-host-schedule.use-case.ts` |
| `POST /v1/host/dnd` | `modules/hosts/application/start-host-dnd.use-case.ts` |
| `GET /v1/host/analytics` | `modules/analytics/application/get-host-analytics.use-case.ts` |
| `POST /v1/host/analytics/export` | `modules/analytics/application/export-host-analytics.use-case.ts` |
| `GET /v1/host/gifts` | `modules/gifts/application/list-host-gifts.use-case.ts` |

## 2.8 Discovery

| Method and path | Primary file |
|---|---|
| `GET /v1/hosts` | `modules/discovery/application/list-hosts.use-case.ts` |
| `GET /v1/hosts/{id}` | `modules/discovery/application/list-hosts.use-case.ts` |
| `GET /v1/hosts/{id}/reviews` | `modules/reviews/application/list-host-reviews.use-case.ts` |
| `PUT /v1/hosts/{id}/favorite` | `modules/relationships/application/relationships.service.ts` |
| `DELETE /v1/hosts/{id}/favorite` | `modules/relationships/application/relationships.service.ts` |
| `POST /v1/hosts/{id}/friend` | `modules/relationships/application/add-host-friend.use-case.ts` |
| `DELETE /v1/hosts/{id}/friend` | `modules/relationships/application/remove-host-friend.use-case.ts` |
| `GET /v1/users/me/favorites` | `modules/relationships/application/list-my-favorites.use-case.ts` |
| `GET /v1/users/me/friends` | `modules/relationships/application/list-my-friends.use-case.ts` |
| `PATCH /v1/users/me/favorites/{host_id}` | `modules/relationships/application/update-favorite-preferences.use-case.ts` |

## 2.9 Matching (Quick Match)

| Method and path | Primary file |
|---|---|
| `GET /v1/match/options` | `modules/matching/application/get-match-options.use-case.ts` |
| `POST /v1/match/start` | `modules/matching/application/start-match.use-case.ts` |
| `GET /v1/match/{id}` | `modules/matching/application/get-match.use-case.ts` |
| `POST /v1/match/cancel` | `modules/matching/application/cancel-match.use-case.ts` |

## 2.10 Calls, gifts and disputes

| Method and path | Primary file |
|---|---|
| `POST /v1/calls` | `modules/calls/application/create-call.use-case.ts` |
| `POST /v1/calls/{id}/accept` | `modules/calls/application/accept-call.use-case.ts` |
| `POST /v1/calls/{id}/decline` | `modules/calls/application/decline-call.use-case.ts` |
| `POST /v1/calls/{id}/end` | `modules/calls/application/end-call.use-case.ts` |
| `POST /v1/calls/{id}/rating` | `modules/calls/application/call-ratings.service.ts` |
| `GET /v1/calls/{id}` | `modules/calls/application/get-call.use-case.ts` |
| `POST /v1/calls/{id}/upgrade-video` | `modules/calls/application/request-video-upgrade.use-case.ts` |
| `POST /v1/calls/{id}/upgrade-video/accept` | `modules/calls/application/accept-video-upgrade.use-case.ts` |
| `POST /v1/calls/{id}/upgrade-video/decline` | `modules/calls/application/decline-video-upgrade.use-case.ts` |
| `POST /v1/calls/{id}/upgrade-video/cancel` | `modules/calls/application/cancel-video-upgrade.use-case.ts` |
| `GET /v1/gifts` | `modules/gifts/application/get-gift-catalogue.use-case.ts` |
| `POST /v1/gifts/send` | `modules/gifts/application/send-gift.use-case.ts` |
| `GET /v1/users/me/calls` | `modules/calls/application/list-my-calls.use-case.ts` |
| `GET /v1/users/me/calls/{id}` | `modules/calls/application/get-my-call.use-case.ts` |
| `POST /v1/calls/{id}/dispute` | `modules/disputes/application/create-call-dispute.use-case.ts` |
| `GET /v1/disputes/{id}` | `modules/disputes/application/get-call-dispute.use-case.ts` |

## 2.11 Wallet

| Method and path | Primary file |
|---|---|
| `GET /v1/wallet` | `modules/wallet/application/get-spending-wallet.use-case.ts` |
| `GET /v1/wallet/ledger` | `modules/wallet/application/list-wallet-ledger.use-case.ts` |
| `GET /v1/wallet/bundles` | `modules/wallet/application/get-diamond-bundles.use-case.ts` |
| `POST /v1/wallet/purchase/verify` | `modules/wallet/application/verify-purchase.use-case.ts` |
| `GET /v1/wallet/orders/{id}` | `modules/wallet/application/get-purchase-order.use-case.ts` |
| `POST /v1/wallet/ledger/export` | `modules/wallet/application/export-wallet-ledger.use-case.ts` |
| `POST /v1/wallet/receipts/email-challenges` | `modules/wallet/application/receipt-exports.service.ts` |
| `POST /v1/wallet/receipts/email-challenges/{id}/verify` | `modules/wallet/application/receipt-exports.service.ts` |
| `POST /v1/wallet/receipts/export` | `modules/wallet/application/receipt-exports.service.ts` |
| `GET /v1/wallet/receipts/exports/{id}` | `modules/wallet/application/receipt-exports.service.ts` |
| `GET /v1/wallet/orders` | `modules/wallet/application/list-purchase-orders.use-case.ts` |
| `GET /v1/wallet/orders/{id}/receipt` | `modules/wallet/application/get-order-receipt.use-case.ts` |
| `POST /v1/wallet/promo/validate` | `modules/wallet/application/validate-promo-code.use-case.ts` |

## 2.12 Host payouts

| Method and path | Primary file |
|---|---|
| `GET /v1/host/wallet` | `modules/payouts/application/get-host-wallet.use-case.ts` |
| `GET /v1/host/payout-method` | `modules/payouts/application/get-payout-method.use-case.ts` |
| `POST /v1/host/payout-method` | `modules/payouts/application/set-payout-method.use-case.ts` |
| `GET /v1/host/kyc` | `modules/payouts/application/get-kyc-status.use-case.ts` |
| `POST /v1/host/kyc` | `modules/payouts/application/submit-kyc.use-case.ts` |
| `GET /v1/host/withdrawals/quote` | `modules/payouts/application/get-withdrawal-quote.use-case.ts` |
| `POST /v1/host/withdrawals` | `modules/payouts/application/request-withdrawal.use-case.ts` |
| `GET /v1/host/withdrawals` | `modules/payouts/application/list-withdrawals.use-case.ts` |
| `GET /v1/host/documents` | `modules/payouts/application/list-host-documents.use-case.ts` |

## 2.13 Chat

| Method and path | Primary file |
|---|---|
| `GET /v1/chats` | `modules/chat/application/list-chats.use-case.ts` |
| `POST /v1/chats` | `modules/chat/application/open-chat.use-case.ts` |
| `GET /v1/chats/{id}/messages` | `modules/chat/application/list-chat-messages.use-case.ts` |
| `POST /v1/chats/{id}/messages` | `modules/chat/application/send-chat-message.use-case.ts` |
| `PATCH /v1/chats/{id}` | `modules/chat/application/update-chat.use-case.ts` |
| `DELETE /v1/chats/{id}` | `modules/chat/application/delete-chat.use-case.ts` |
| `POST /v1/chats/{id}/read` | `modules/chat/application/mark-chat-read.use-case.ts` |
| `GET /v1/host/chat-requests` | `modules/chat/application/list-chat-requests.use-case.ts` |
| `POST /v1/host/chat-requests/{id}/accept` | `modules/chat/application/accept-chat-request.use-case.ts` |
| `POST /v1/host/chat-requests/{id}/decline` | `modules/chat/application/decline-chat-request.use-case.ts` |
| `POST /v1/chats/{id}/media` | `modules/chat/application/send-chat-media.use-case.ts` |
| `POST /v1/chats/{id}/voice-note` | `modules/chat/application/send-voice-note.use-case.ts` |

## 2.14 Safety

| Method and path | Primary file |
|---|---|
| `POST /v1/reports` | `modules/safety/application/create-report.use-case.ts` |
| `GET /v1/strikes/pending` | `modules/safety/application/strikes.service.ts` |
| `POST /v1/strikes/{id}/ack` | `modules/safety/application/strikes.service.ts` |
| `GET /v1/reports/mine` | `modules/safety/application/list-my-reports.use-case.ts` |
| `GET /v1/reports/{id}` | `modules/safety/application/get-report.use-case.ts` |
| `POST /v1/reports/{id}/info` | `modules/safety/application/submit-report-info.use-case.ts` |
| `POST /v1/appeals` | `modules/safety/application/create-appeal.use-case.ts` |
| `GET /v1/appeals/{id}` | `modules/safety/application/get-appeal.use-case.ts` |

## 2.15 Notifications

| Method and path | Primary file |
|---|---|
| `GET /v1/notices` | `modules/notifications/api/notices.controller.ts` |
| `GET /v1/notification-preferences` | `modules/notifications/application/get-notification-preferences.use-case.ts` |
| `PUT /v1/notification-preferences` | `modules/notifications/application/replace-notification-preferences.use-case.ts` |
| `GET /v1/notifications` | `modules/notifications/application/list-notifications.use-case.ts` |
| `POST /v1/notifications/read` | `modules/notifications/application/mark-notifications-read.use-case.ts` |
| `DELETE /v1/notifications/{id}` | `modules/notifications/application/dismiss-notification.use-case.ts` |

## 2.16 Support

| Method and path | Primary file |
|---|---|
| `POST /v1/tickets` | `modules/support/application/create-ticket.use-case.ts` |
| `GET /v1/tickets` | `modules/support/application/list-tickets.use-case.ts` |
| `GET /v1/tickets/{id}` | `modules/support/application/get-ticket.use-case.ts` |
| `POST /v1/tickets/{id}/messages` | `modules/support/application/reply-to-ticket.use-case.ts` |
| `POST /v1/tickets/{id}/csat` | `modules/support/application/rate-ticket.use-case.ts` |
| `POST /v1/tickets/{id}/reopen` | `modules/support/application/reopen-ticket.use-case.ts` |

## 2.17 Growth

| Method and path | Primary file |
|---|---|
| `GET /v1/banners` | `modules/growth/application/list-banners.use-case.ts` |
| `GET /v1/banners/{id}` | `modules/growth/application/get-banner.use-case.ts` |
| `GET /v1/referrals/me` | `modules/growth/application/get-my-referrals.use-case.ts` |
| `GET /v1/referrals/validate` | `modules/growth/application/validate-referral-code.use-case.ts` |

## 2.18 Webhooks and service routes

| Method and path | Primary file |
|---|---|
| `POST /v1/webhooks/livekit` | `modules/calls/application/handle-livekit-webhook.use-case.ts` |
| `POST /v1/webhooks/apple` | `modules/wallet/application/handle-apple-webhook.use-case.ts` |
| `POST /v1/webhooks/google-play` | `modules/wallet/application/handle-google-play-webhook.use-case.ts` |
| `POST /v1/webhooks/sms` | `modules/auth/application/handle-sms-webhook.use-case.ts` |
| `POST /v1/webhooks/gateway` | `modules/wallet/application/handle-gateway-webhook.use-case.ts` |
| `POST /v1/webhooks/kyc` | `modules/payouts/application/handle-kyc-webhook.use-case.ts` |
| `POST /v1/webhooks/payout` | `modules/payouts/application/handle-payout-webhook.use-case.ts` |
| `POST /internal/moderation/events` | `modules/safety/application/handle-moderation-event.use-case.ts` |

## 2.19 Admin API

| Method and path | Primary file |
|---|---|
| `POST /admin/v1/auth/sso` | `modules/admin-access/application/sign-in-with-google.use-case.ts` |
| `POST /admin/v1/auth/totp` | `modules/admin-access/application/verify-totp.use-case.ts` |
| `POST /admin/v1/auth/refresh` | `modules/admin-access/application/refresh-admin-session.use-case.ts` |
| `POST /admin/v1/auth/logout` | `modules/admin-access/application/logout-admin.use-case.ts` |
| `GET /admin/v1/me` | `modules/admin-access/application/get-admin-profile.use-case.ts` |
| `GET /admin/v1/admins` | `modules/admin-access/application/list-admins.use-case.ts` |
| `POST /admin/v1/admins` | `modules/admin-access/application/invite-admin.use-case.ts` |
| `PATCH /admin/v1/admins/{id}` | `modules/admin-access/application/update-admin.use-case.ts` |
| `GET /admin/v1/dashboard` | `modules/analytics/application/admin/get-dashboard.use-case.ts` |
| `GET /admin/v1/verifications` | `modules/verification/application/admin/list-verifications.use-case.ts` |
| `GET /admin/v1/verifications/{id}` | `modules/verification/application/admin/get-verification.use-case.ts` |
| `POST /admin/v1/verifications/{id}/decision` | `modules/verification/application/admin/decide-verification.use-case.ts` |
| `GET /admin/v1/users` | `modules/users/application/admin/list-users.use-case.ts` |
| `GET /admin/v1/users/{id}` | `modules/users/application/admin/get-user.use-case.ts` |
| `POST /admin/v1/users/{id}/force-logout` | `modules/auth/application/admin/force-logout-user.use-case.ts` |
| `POST /admin/v1/users/{id}/gender-override` | `modules/users/application/admin/request-gender-override.use-case.ts` |
| `POST /admin/v1/users/{id}/actions` | `modules/account/application/admin/apply-account-action.use-case.ts` |
| `GET /admin/v1/users/{id}/strikes` | `modules/safety/application/admin/list-user-strikes.use-case.ts` |
| `GET /admin/v1/reports` | `modules/safety/application/admin/list-reports.use-case.ts` |
| `GET /admin/v1/reports/{id}` | `modules/safety/application/admin/get-report.use-case.ts` |
| `POST /admin/v1/reports/{id}/resolve` | `modules/safety/application/admin/resolve-report.use-case.ts` |
| `POST /admin/v1/wallet-adjustments` | `modules/ledger/application/admin/request-wallet-adjustment.use-case.ts` |
| `GET /admin/v1/approvals` | `modules/approvals/application/admin/list-approvals.use-case.ts` |
| `POST /admin/v1/approvals/{id}/approve` | `modules/approvals/application/admin/approve-action.use-case.ts` |
| `POST /admin/v1/approvals/{id}/reject` | `modules/approvals/application/admin/reject-action.use-case.ts` |
| `GET /admin/v1/withdrawals` | `modules/payouts/application/admin/list-withdrawals.use-case.ts` |
| `GET /admin/v1/withdrawals/{id}` | `modules/payouts/application/admin/get-withdrawal.use-case.ts` |
| `POST /admin/v1/withdrawals/{id}/approve` | `modules/payouts/application/admin/approve-withdrawal.use-case.ts` |
| `POST /admin/v1/withdrawals/{id}/reject` | `modules/payouts/application/admin/reject-withdrawal.use-case.ts` |
| `POST /admin/v1/withdrawals/export` | `modules/payouts/application/admin/export-withdrawals.use-case.ts` |
| `POST /admin/v1/withdrawals/{id}/complete` | `modules/payouts/application/admin/complete-withdrawal.use-case.ts` |
| `POST /admin/v1/withdrawals/{id}/fail` | `modules/payouts/application/admin/fail-withdrawal.use-case.ts` |
| `GET /admin/v1/kyc` | `modules/payouts/application/admin/list-kyc-submissions.use-case.ts` |
| `GET /admin/v1/kyc/{id}` | `modules/payouts/application/admin/get-kyc-submission.use-case.ts` |
| `POST /admin/v1/kyc/{id}/decision` | `modules/payouts/application/admin/decide-kyc.use-case.ts` |
| `GET /admin/v1/config` | `modules/config/application/admin/get-config.use-case.ts` |
| `PUT /admin/v1/config/{key}` | `modules/config/application/admin/set-config-value.use-case.ts` |
| `GET /admin/v1/bundles` | `modules/wallet/application/admin/list-bundles.use-case.ts` |
| `POST /admin/v1/bundles` | `modules/wallet/application/admin/create-bundle.use-case.ts` |
| `PATCH /admin/v1/bundles/{id}` | `modules/wallet/application/admin/update-bundle.use-case.ts` |
| `GET /admin/v1/flags` | `modules/config/application/admin/list-feature-flags.use-case.ts` |
| `PUT /admin/v1/flags/{key}` | `modules/config/application/admin/set-feature-flag.use-case.ts` |
| `GET /admin/v1/audit-log` | `modules/audit/application/admin/list-audit-log.use-case.ts` |
| `GET /admin/v1/legal-documents` | `modules/legal/application/admin/list-legal-documents.use-case.ts` |
| `POST /admin/v1/legal-documents` | `modules/legal/application/admin/create-legal-document.use-case.ts` |
| `POST /admin/v1/legal-documents/{id}/publish` | `modules/legal/application/admin/publish-legal-document.use-case.ts` |

## 2.20 WebSocket

| Direction and message on `/ws` | Primary file |
|---|---|
| Server to client `auth.ok` | `modules/auth/api/ws/auth-ok.event.ts` |
| Server to client `resync` | `platform/realtime/resync.event.ts` |
| Server to client `presence.update` | `modules/hosts/api/ws/presence-update.event.ts` |
| Server to client `call.incoming` | `modules/calls/api/ws/call-incoming.event.ts` |
| Server to client `call.accepted` | `modules/calls/api/ws/call-accepted.event.ts` |
| Server to client `call.ended` | `modules/calls/api/ws/call-ended.event.ts` |
| Server to client `billing.tick` | `modules/calls/api/ws/billing-tick.event.ts` |
| Server to client `balance.update` | `modules/wallet/api/ws/balance-update.event.ts` |
| Server to client `balance.low` | `modules/wallet/api/ws/balance-low.event.ts` |
| Server to client `message.new` | `modules/chat/api/ws/message-new.event.ts` |
| Server to client `message.delivered` | `modules/chat/api/ws/message-delivered.event.ts` |
| Server to client `message.read` | `modules/chat/api/ws/message-read.event.ts` |
| Server to client `chat.typing` | `modules/chat/api/ws/chat-typing.event.ts` |
| Server to client `verification.result` | `modules/verification/api/ws/verification-result.event.ts` |
| Server to client `moderation.warning` | `modules/safety/api/ws/moderation-warning.event.ts` |
| Server to client `match.found` | `modules/matching/api/ws/match-found.event.ts` |
| Server to client `match.failed` | `modules/matching/api/ws/match-failed.event.ts` |
| Server to client `media.status` | `modules/uploads/api/ws/media-status.event.ts` |
| Server to client `account.restricted` | `modules/account/api/ws/account-restricted.event.ts` |
| Server to client `call.upgrade_request` | `modules/calls/api/ws/call-upgrade-request.event.ts` |
| Server to client `call.upgrade_result` | `modules/calls/api/ws/call-upgrade-result.event.ts` |
| Server to client `gift.received` | `modules/gifts/api/ws/gift-received.event.ts` |
| Server to client `notification.unread` | `modules/notifications/api/ws/notification-unread.event.ts` |
| Client to server `auth` | `modules/auth/api/ws/auth.handler.ts` |
| Client to server `ping` | `platform/realtime/ping.handler.ts` |
| Client to server `host.presence.set` | `modules/hosts/api/ws/host-presence-set.handler.ts` |
| Client to server `feed.subscribe` | `modules/discovery/api/ws/feed-subscribe.handler.ts` |
| Client to server `chat.send` | `modules/chat/api/ws/chat-send.handler.ts` |
| Client to server `chat.typing` | `modules/chat/api/ws/chat-typing.handler.ts` |
| Client to server `message.ack` | `modules/chat/api/ws/message-ack.handler.ts` |
