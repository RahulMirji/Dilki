# Website legal draft review

| Field | Value |
|---|---|
| Status | Draft for legal review, 16 December 2026. Not approved policy text. |
| Purpose | Record the source of the public website drafts and the decisions needed before they become effective. |
| Owner decision | Prepare original Terms and Privacy drafts based on Dilki and comparable websites; the owner's legal team will review and change them. Use support@dilki.in. |
| Related | [Product](../product/PRD.md), [account deletion](../engineering/account-deletion.md), [web app](../../apps/web/README.md) |

## Basis

The drafts describe Dilki's adult-only, paid one-to-one voice/video/chat product and the repository's account, profile, host verification, billing, reporting and deletion flows. They do not copy another service's clauses or adopt another service's commercial policy.

The research checked the policy structure of [FRND Terms of Use](https://frnd.app/terms-of-use) and [FRND Privacy Policy](https://frnd.app/privacy), and Google's requirements for accurate disclosure, public policy access and deletion in [Play User Data](https://support.google.com/googleplay/android-developer/answer/10144311). Research occurred on 16 December 2026. FRND's recording, AI-training, data monetization, virtual-credit expiry and blanket purchase-refund clauses were not adopted. Google's policy is a platform requirement, not a legal opinion about Dilki.

## Review inputs

- Legal operator name, address, contact details and any required named grievance officer.
- Actual launch features, countries, service providers, subprocessors, storage locations and cross-border handling.
- Precise call media handling, recording, moderation, automated analysis and any separate notices or consent.
- The production retention schedule for profiles, messages, verification media, identity documents, financial evidence, safety reports, logs and backups.
- Commercial rates, billing, cancellation, balance treatment, refund rules and host terms. Live payments and payouts are not activated by the website.
- Account-deletion/restoration timing, exceptions, financial claims and the ownership-verified support deletion procedure.
- Applicable statutory rights, governing law, dispute handling, mandatory time limits and final effective dates.
- Agreement between the website, mobile policy viewer, consent versions, store listing and Data safety declarations.

## Publication boundary

Bundled draft pages visibly say they are pending legal review and carry `noindex`. They do not show an effective date. They remain accessible in the local preview for review. No acceptance of the website draft is recorded in the mobile account database.

The owner subsequently requested static-only Cloudflare deployment. Website policies are therefore bundled into exported HTML, with no runtime API dependency. After legal approval, update the bundled documents, version, effective date and status, then rebuild and deploy. Update the app's own legal-document source separately through its existing workflow; the website does not alter mobile consent. Do not mark sample or unreviewed text as approved.

## Local verification

On 16 December 2026 the website production build and TypeScript check passed. The browser suite passed 24 desktop/mobile workflows, with two device-specific cases deliberately skipped in the other device project. Layout checks covered every public route at 320, 390, 768, 1024 and 1440 CSS pixels. Download dialogs, keyboard focus restoration, FAQ interaction, mobile navigation, support mail links, draft metadata and 404 behavior passed.

A separate disposable HTTP-source check originally verified the optional backend policy adapter. The static deployment supersedes that adapter and removes all runtime policy requests. Repository documentation/vocabulary/workflow checks and the production dependency audit also passed. No real backend acceptance or legal approval is claimed.
