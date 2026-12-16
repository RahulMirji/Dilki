# Dilki public landing page plan

| Field | Value |
|---|---|
| Status | Implemented locally, 16 December 2026. Original planning detail below; no production publication. |
| Purpose | Explain Dilki clearly and give visitors stable public links for policies, support and contact. |
| Owner decision | Build a simple landing page explaining the app, with Terms and Conditions, Privacy Policy, Support and Contact routes. |
| Related | [Product](../product/PRD.md), [visual system](../product/design.md), [API guidelines](../engineering/api-guidelines.md), [branch context](../engineering/branch-context.md) |

## Approved implementation changes

The owner approved the generated visual direction and requested a shorter phone preview aligned with the hero copy, removal of the red hero badge, and buttons labelled Download app. Clicking a download button opens a Coming soon dialog. The website includes the five core routes plus the proposed account-deletion guide, with responsive desktop/tablet/phone layouts and `support@dilki.in` as the confirmed contact.

The owner subsequently authorized original draft Terms and Privacy text, informed by comparable services and intended for later review by their legal team. These drafts visibly remain pending legal review, are not effective policies, and are not published to the mobile backend. The [legal review notes](website-legal-review.md) document the sources and publication boundary. The later deployment instruction requires a static-only website on the existing Cloudflare `dilki` Worker at `dilki.in`, with only website changes moved to `main`. This supersedes the runtime API approach proposed below: policies are bundled into HTML and updated by rebuilding the site.

## 1. First version

A short homepage plus four supporting pages. Visitors should understand what Dilki does, how paid conversations work, and where to get help. The primary action opens the verified app download destination when available.

Use English for the first website version. Keep copy structured so additional languages can be added later. This is a proposal, not a change to the mobile app's supported languages.

| Route | Content |
|---|---|
| `/` | Product introduction, app preview, features, how it works, safety and download action. |
| `/terms` | Approved Terms and Conditions, with document version and effective date. |
| `/privacy` | Approved Privacy Policy, with document version and effective date. |
| `/support` | Short FAQs about account access, calls, diamonds/payments, reporting and account deletion; verified support contact. |
| `/contact` | Approved operator identity and working support/grievance contacts. Use email links for the first version. |

Recommended small addition: `/delete-account`, linked from Support and the footer. Explain the existing in-app deletion steps and how to contact support if account access fails. State retention and timing only after checking the current implementation and approved policy. This page does not introduce a public deletion endpoint.

The existing backend also supports Community Guidelines and Host Terms. Give them public pages if needed for launch. Add a separate Refund Policy page only when its content and publication source are approved; the current legal API does not expose a refund document type.

## 2. Homepage, top to bottom

1. **Header:** Dilki logo, How it works anchor, Support, Contact and one download action. Footer carries the policy links.
2. **Hero:** “Talk to someone who gets you.” Supporting copy: “Discover verified hosts for one-to-one voice calls, video calls and chat.” Show one authentic app screenshot in a phone frame.
3. **Three features:** Voice calls, video calls and chat. Explain choosing a host and language in plain language. Keep prices out of marketing copy until live pricing is confirmed.
4. **How it works:** Create your account; choose an available host; add diamonds and connect. Explain that calls are paid and chat may incur charges, using approved current billing wording.
5. **Trust and final action:** Adults 18+ only, host verification, report/block tools and a link to Support. Repeat the download action.
6. **Footer:** Terms, Privacy, Support, Contact, deletion guidance and approved operator details. Add other approved policy pages when ready.

The approved implementation labels the action “Download app” and shows “Coming soon” only after a click, until a public download is available. Do not point the public website at the local QA APK. Do not add a waitlist form for this version.

## 3. Visual direction

- Reuse the actual Dilki logo, Plus Jakarta Sans, cream background, navy text and blue primary buttons from the app's brand system.
- Use generous spacing, rounded surfaces and restrained coral accents. Keep legal pages quiet and readable.
- Show real, approved screenshots with private account details removed. Avoid invented ratings, testimonials, user counts or earning promises.
- Design for phone screens first, then desktop. Use subtle transitions and respect reduced-motion preferences.

## 4. Content and implementation

Proposed location: a separate public web app at `apps/web`, using the repository's existing Next.js approach. Keep its routing and deployment separate from the protected admin workspace. Render marketing and policy text as readable HTML, with minimal browser JavaScript.

Use the same published legal documents as the mobile app through `GET /v1/legal/{type}?lang=en`. Preserve headings, paragraphs, lists, version and effective date. Do not rewrite legal clauses in the website. The checked-in mobile legal fixtures are test data, not launch-ready policies. Verify the actual published documents before using them publicly.

Fetch legal content on the server and define a refresh strategy so policy updates reach the website. Show a clear unavailable state if no published document exists; do not substitute fixture text. Configure the API origin and public domain through environment settings.

Reuse approved operator/support information from the existing app-info source where suitable. Verify each contact destination works before displaying it. Keep FAQs consistent with live product behavior; do not promise response times or refunds without an approved policy.

First version includes page titles/descriptions, social preview metadata, favicon, canonical URLs, sitemap, a useful 404 page, keyboard access and readable contrast. Email links keep Contact simple. Forms, web login, payments, blogs and analytics are outside this first version.

## 5. Delivery sequence and acceptance

1. Prepare the homepage layout and five core routes with shared header/footer.
2. Add approved screenshots, legal documents, FAQs, contacts and the correct download/coming-soon state.
3. Check narrow and wide layouts, navigation, keyboard use, policy rendering and every external destination.
4. Run the website build and appropriate repository checks. Prepare a preview for review before publication.

The first version is complete when every route loads directly without login, the app description and paid-use wording match the product, policy pages use the correct published versions, contact links work, and the primary action matches actual app availability.

Before publication, resolve these content inputs: approved operator details, working support/grievance contacts, final policy documents, approved screenshots and the public app destination. These inputs do not block preparing the layout and routes.

## 6. Planning verification

Reviewed repository rules, branch context, product/brand documents, the existing admin web configuration, legal API implementation, app-info configuration and account-deletion documentation. No remote branch action, app build, installation, service change or website publication was performed. Live backend content, mailboxes and store availability were not verified during planning.
