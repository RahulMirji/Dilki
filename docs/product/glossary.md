# Dilki: glossary

| Field | Value |
|---|---|
| Status | v0.1, 19 Nov 2026 |
| Purpose | One meaning and one spelling for each word that appears in the product, the API, the database and the code. If this file and another place disagree, this file wins and the other place is fixed |
| Rules | Every definition comes from a cited source (the PRD or an ADR). Nothing is invented here. A term is added when a review finds a second meaning or a second spelling |
| Checked by | `tools/check-terms.sh` fails when a retired word (last section) appears in new code areas |
| Related | `PRD.md`, `adr/0002-product-name-and-currency.md` |

## Product and money

| Term | Meaning | Source |
|---|---|---|
| Dilki | The name of the product. Use it in all code, copy, folders, identifiers and documents. The domain is `dilki.in`. The product was called Frndu until 20 Nov 2026 | ADR-0002 |
| Diamond | The virtual currency. Users buy diamonds and are charged per minute of a call. Hosts earn diamonds, net of the platform's commission, and withdraw the value as money. Balances are whole numbers. In the API and the database the word is `diamonds` | PRD §1, §7.2; ADR-0002 |
| Bundle | A purchasable amount of diamonds at a price, sometimes with bonus diamonds. Bundles are listed in the recharge store (screen 30) | PRD §7.9 |
| Ledger | The append-only, double-entry record of every movement of diamonds and money. Balances are integers | PRD §7.2 |
| Commission | The platform's share of what a call earns. Host earnings = gross × (1 − commission). The default is 30% and it is configurable | PRD §7.2 (open item #6) |

## People and roles

| Term | Meaning | Source |
|---|---|---|
| User | A person who places calls and buys diamonds. The PRD's "Normal Male User" and "Normal Female User". A user never receives a call | PRD §3 |
| Host | A verified person who receives calls and earns diamonds. This is the only word used in the API, the code and the app. The PRD also says "hoster" (27 times, against 238 for "host") | PRD §3 |
| Admin, moderator | Back-office staff who use the web panel | PRD §3, §9 |

## Calls and discovery

| Term | Meaning | Source |
|---|---|---|
| Call | A one-to-one audio or video session between a user and a host, charged per minute | PRD §1 |
| Quick Match | Starting a call without choosing a host: the user picks voice or video and the system matches an available host | PRD §1, screen 13.1 |
| Availability | A host switches voice, video and chat on or off separately. Only the call types a host has on are routed to them | PRD §1 (goals) |

## Payouts and trust

| Term | Meaning | Source |
|---|---|---|
| Withdrawal | A host's request to turn earned diamonds into money. The API, the code and the history screens say "withdrawal"; the button reads "Request Cash Out" | PRD screens 32 to 35 |
| KYC | The identity check (PAN or Tax ID) and the bank or UPI check a host must pass before a withdrawal | PRD screen 51 |
| Verification | The review that approves someone as a host, on a video track or a voice track | PRD §1, §7.4 |
| Strike | A recorded violation with a severity, a consequence and an expiry | PRD screen 57, §8.6 |

## Retired words

Do not use these in new code, copy or documents.

| Word | Use instead | Why |
|---|---|---|
| Frndu | Dilki | The former product name. It stays only in dated records, in the design set until it is regenerated, and in the names of the two GitHub repositories until their owners rename them (ADR-0002) |
| Coins, coin | Diamonds, diamond | The earlier backend plan said "coins". The app and the REST map already say diamonds. One word keeps API field names and database columns consistent (ADR-0002). The icon named `coins` in the app's icon set is an icon name, not the currency |
| Hoster | Host | One word for one role (PRD §3) |
