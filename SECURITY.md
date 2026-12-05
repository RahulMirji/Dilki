# Security

Dilki will hold phone numbers, payments, identity documents and live calls between adults. A security report is handled before feature work.

## Report a vulnerability

Do not open a public issue or pull request for a security problem. Use one of these:

- On GitHub: the **Security** tab, then **Report a vulnerability**, which opens a private advisory.
- A direct message to the repository owner, [@RahulMirji](https://github.com/RahulMirji).

Say what you found, how to reproduce it, and what someone could do with it. Do not include real user data in the report.

## What must never be committed

| Never commit | Keep it in |
|---|---|
| Passwords, API keys, tokens, webhook secrets | An env file that `.gitignore` excludes, for example `infra/stack/env/local.env` |
| Signing keys: `*.jks`, `*.keystore`, `*.p8`, `*.p12`, `key.properties` | The release owner's secure storage |
| Service account files, cloud credentials | A secret manager |
| Database dumps (`*.dump`) and anything with real user data | Nowhere in the repository |
| KYC documents, photos of real people | Object storage with access control |

Commit a template with the same names and no values (`local.env.example`), and describe each variable.

CI scans the whole history with gitleaks on every pull request (`make check-secrets`). The scan is a safety net and it does not replace care: it finds patterns, not every secret.

## If a secret was committed

1. **Treat it as stolen, at once.** Revoke or rotate it at the provider first. That is the only step that makes it safe again.
2. Tell the repository owner.
3. Remove it from the code. Removing it from the history is a later, separate step. A pushed secret may already be copied, so rotating comes first.
4. If it is a false alarm, add its fingerprint to `.gitleaksignore` with a comment that says why.

## Where the line is today

- The local database and cache bind only to the VM's loopback address and hold no real data. Their passwords are random per machine and not shared.
- There is no production environment yet. Nothing in this repository is deployed.
- The design repository that `design/` points to is public. Do not put anything private in it.
