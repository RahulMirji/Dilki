# Android releases through GitHub Actions

The [mobile workflow](../../.github/workflows/mobile.yml) runs the existing checks, all four Flutter test shards and Android JVM tests on changes to the app or its generated Dart client. After all jobs pass on a push to a protected release branch, the [Play workflow](../../.github/workflows/android-release.yml) signs and verifies one bundle for that commit. Pull requests run checks without signing or publishing access. Web-only and documentation-only merges do not trigger Android releases.

| Merge target | Android package | Play destination |
| --- | --- | --- |
| `dev` | `in.dilki.mobile.stg` | Staging app, Internal testing, automatic once enabled |
| `main` | `in.dilki.mobile` | Production app, signed candidate first; public submission only after approval |

Merge a release from `dev` into `main` when it is ready. For an urgent fix, branch from `main`, merge the fix back to `main`, then bring it into `dev`. Both paths use the same production gate. A successful API edit submits to Google Play; review and managed publishing still control availability. An approved production submission currently targets the full release. Manage gradual production rollouts in Play Console if needed; the job refuses to replace a draft, halted or in-progress release.

## Turn on staging first

1. In Play Console, create a separate Dilki Staging app. Upload [the first signed staging AAB](04-staging-firebase.md) to its Internal testing track, finish Play App Signing setup and add the testers. Confirm that `in.dilki.mobile.stg` and the upload certificate match before saving. The first artifact fixes the listing's package ID. See [Play internal testing](https://support.google.com/googleplay/android-developer/answer/9845334).
2. Require reviewed pull requests for `dev` and `main`. Protect release workflows, scripts, and signing-related code from unreviewed changes. Disable direct and force pushes for routine releases. The signing job rejects unprotected branches. Keep the existing PR checks required as appropriate; the Android workflow uses path filters, so making its check universally required can block unrelated PRs.
3. In GitHub **Settings → Environments**, create `android-staging-signing` and `android-staging-publish`, both restricted to branch `dev`. Create the equivalent `android-production-signing` and `android-production-publish` environments restricted to branch `main` when production is ready. In **android-production-publish**, require an owner/release reviewer and disable bypass. The publisher checks GitHub's recorded approval for that environment before obtaining a Play token. See [GitHub environment controls](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments).
4. Populate only the matching **signing environment**. Use the upload key registered for that package, and the Firebase client JSON for that same package. Keep protected backups. The [current staging handoff](04-staging-firebase.md) records the local upload key and ignored Firebase config.

| Signing environment setting | Type | Value |
| --- | --- | --- |
| `PLAY_UPLOAD_KEYSTORE_BASE64` | Secret | Base64 of the registered upload JKS, on one line |
| `PLAY_UPLOAD_KEY_ALIAS` | Secret | Upload key alias |
| `PLAY_UPLOAD_STORE_PASSWORD` | Secret | Keystore password |
| `PLAY_UPLOAD_KEY_PASSWORD` | Secret | Upload key password |
| `PLAY_FIREBASE_ANDROID_CONFIG_BASE64` | Secret | Base64 of the flavor's `google-services.json`, on one line |
| `PLAY_FIREBASE_PROJECT` | Variable | `dilki-staging` for staging; separate production project ID for prod |
| `PLAY_UPLOAD_CERT_SHA256` | Variable | Expected upload certificate fingerprint, with or without colons |
| `PLAY_VERSION_CODE_OFFSET` | Optional variable | Defaults to 100000; set above existing manual version codes before enabling CI |

For the two binary inputs, pipe `base64 < path/to/file | tr -d '\\n'` into `gh secret set NAME --env ENVIRONMENT --repo dilki-in/Dilki`. Use the protected local credential file or GitHub's secret entry UI for the passwords; keep values out of terminal arguments and logs. Use **upload**, not Play app-signing, certificate fingerprints. Play signs the device APKs with its own app signing key.

5. Set repository variable `ANDROID_STAGING_BUILD_ENABLED=true` after signing is configured. Merge an Android change or a reviewed change to the release files. Check the Actions summary and the versioned AAB artifact before enabling publishing. Repository artifacts are readable by signed-in users who have read access to the repository; account for that when building a prerelease on a public repository. The bundle includes app code and normal Firebase client config, not server credentials. `release.json` records the commit, identity, bundle checksum and ARM64 size estimate. Keep the symbols for that candidate if it will be released.

## Keyless Play publishing

Use separate publishing service accounts for staging and production. Grant each account rights on its own app in [Play Console Users and permissions](https://play.google.com/console/users-and-permissions). Staging needs release access to testing tracks, while production needs release access for the production app. Neither needs financial, user administration or FCM permissions. See the [Play Developer API setup](https://developers.google.com/android-publisher/getting_started).

In each environment's Google Cloud project, enable the Play Developer API, Security Token Service, IAM and IAM Credentials. Create a Workload Identity pool and a GitHub OIDC provider that trusts only the intended repository, branch and publishing job. Give the federated repository principal `roles/iam.workloadIdentityUser` on the publishing service account only. Grant no project-wide role to the GitHub principal. See [Google's GitHub federation setup](https://github.com/google-github-actions/auth#preferred-direct-workload-identity-federation).

Map `google.subject=assertion.sub` and `attribute.repository_id=assertion.repository_id`. For staging, use this provider attribute condition; confirm the repository's numeric IDs and workflow reference before applying:

~~~text
assertion.repository_owner_id == '371898350' &&
assertion.repository_id == '1401501505' &&
assertion.event_name == 'push' &&
assertion.ref == 'refs/heads/dev' &&
assertion.environment == 'android-staging-publish' &&
assertion.job_workflow_ref == 'dilki-in/Dilki/.github/workflows/android-release.yml@refs/heads/dev'
~~~

For production, use a separate provider with `refs/heads/main` and `android-production-publish`. The publisher requires the service account's short-lived Android Publisher token. No service-account JSON key is used by GitHub. Put these variables on each **publish environment**, not the repository:

- `PLAY_WORKLOAD_IDENTITY_PROVIDER`: provider resource path, `projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/POOL/providers/PROVIDER`.
- `PLAY_PUBLISHER_SERVICE_ACCOUNT`: app-scoped Play publishing service-account email.

After its first manual release and access setup, set `ANDROID_STAGING_PUBLISH_ENABLED=true` at repository level. Verify the first automated release and a real phone's tester opt-in and install. Play test distribution does not authorize API access; the [TEST VPS](03-remote-test-server.md) still needs tester admission for real call, FCM delivery and payment tests.

## Production and recovery

Leave both `ANDROID_PRODUCTION_BUILD_ENABLED` and `ANDROID_PRODUCTION_PUBLISH_ENABLED` unset until the respective steps are ready. Configure the production Firebase client, production backend, provider flows and Play listing separately. Enable production builds to make a candidate from `main`, and test that exact bundle on the production listing's Internal testing track. Before enabling public submission, confirm the approval configuration and launch gates in the [Android readiness plan](../planning/android-production-readiness.md).

The generated code is the environment's offset plus the mobile workflow run number. Re-running a failed publish job uses the same bundle and code. If Play already has identical bytes, the job can reuse that upload; if the code has different bytes, create a new run. The job refuses downgrades and drops a pending edit if a newer Android change supersedes it. Merges that only touch docs or the website do not supersede Android candidates. If Play returns an in-review conflict, wait for or resolve the review in Play Console before retrying. GitHub serializes publishing per branch, so rapid merges may replace a queued candidate with a newer one.

Set the relevant publish flag to `false` to pause new submissions; cancel any waiting deployment in GitHub too. If a bad version is already live, halt a gradual rollout in Play Console or fix forward with a new version code. Play does not let an older code replace one already installed.

Backend and website deployments keep their existing workflows. Android release automation does not deploy API or database changes.
