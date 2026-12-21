# Dilki public website

Responsive public landing page, Terms, Privacy, Support, Contact and account-deletion guidance. The Download app buttons open an accessible Coming soon dialog. The hero uses a compact illustrative app preview, the existing Dilki mark, bundled fonts and fictional avatar assets. The public website is independent of the protected admin application.

## Run

Use the repository's pinned Node and pnpm versions. From the repository root:

```sh
pnpm install --frozen-lockfile --ignore-scripts
cp apps/web/.env.example apps/web/.env.local
pnpm web:dev
```

Open `http://127.0.0.1:3105`. Set `WEB_SITE_URL` at build time to the public origin for canonical URLs and the sitemap. The app does not need database credentials, a mobile session or an admin session. The confirmed support address is `support@dilki.in`; change it through `DILKI_SUPPORT_EMAIL`. Supply only verified operator/grievance details in the optional fields.

## Policies

The bundled text in `lib/legal-drafts.ts` is original draft copy for the owner's legal review. It is labelled as a draft, has no effective date, and is excluded from indexing and the sitemap. It is not published to the backend and does not replace any mobile consent record.

The production website is a static export. Policies are bundled into HTML at build time and make no backend requests. After legal review, update the bundled documents, their status/version and effective date, rebuild and deploy. Website text does not change the app's separate legal documents or existing consent records.

Legal review must confirm operator identity, production providers and processing locations, call recording/moderation practices, retention, commercial/refund terms, grievance details and applicable dispute provisions. Refer to [the review notes](../../docs/planning/website-legal-review.md). The site has no waitlist form, tracking scripts, analytics cookies, payment flow or web login.

## Validate

```sh
pnpm web:build
pnpm --filter @dilki/web typecheck
pnpm --filter @dilki/web exec playwright install chromium
pnpm web:test
```

The browser tests serve the exported files through Wrangler's local static-assets server on port 3105 unless `WEB_BROWSER_URL` points to an already running instance. They cover direct routes, narrow/mobile/tablet layouts, local images, compact phone sizing, dialog dismissal and focus restoration, keyboard FAQ use, navigation, support/deletion links, draft policy metadata and 404 responses. The tests use only website content and fictional assets, without real app accounts, messages, calls or payments. CI builds and runs the same browser tests. Screenshots and failure traces are stored in ignored `test-results/`.

## Deployment

The root `wrangler.jsonc` targets the existing Cloudflare Worker named `dilki` and its `dilki.in` custom domain. It has no Worker entrypoint or runtime bindings. Its custom build creates a fresh static export with the production origin before deployment. Only `apps/web/out` is uploaded; mobile, backend, admin, credentials and local files are excluded.

```sh
WEB_SITE_URL=https://dilki.in pnpm web:build
pnpm --filter @dilki/web run deploy
```

The build generates static HTML for every route, including policies, 404, sitemap, robots and the social preview image. Cloudflare serves the HTML, CSS, JavaScript, images and fonts. The exported `_headers` file applies the public security/cache headers. `pnpm --filter @dilki/web start` previews those files locally without deploying.

For the existing GitHub-connected Worker, use repository root `/`, production branch `main`, build command `WEB_SITE_URL=https://dilki.in pnpm web:build`, and deploy command `pnpm --filter @dilki/web run deploy`. A future change requires a new build/deployment. Do not deploy the repository root as an asset directory.

## Search Console verification

Keep `public/googlecb41c5b30b20c832.html` in every production export. Its contents are the unchanged Google ownership-verification file. The exact public URL is <https://dilki.in/googlecb41c5b30b20c832.html>.

The matching `public/_redirects` entry uses an internal 200 rewrite so Cloudflare does not redirect Google's `.html` request to an extensionless URL. Keep the file and rewrite after verification to retain ownership.
