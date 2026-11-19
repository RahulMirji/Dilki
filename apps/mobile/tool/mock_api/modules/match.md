# Quick Match (13.1 Quick Match Picker, 15 Matching Radar)
> Development only. `match.mjs` serves sample data by design and must never be imported by the app.

Draft contract for finding a host at once (`architecture.md` §7.3 names `POST /match/start` and
`POST /match/cancel`; this draft uses `POST /match` and `DELETE /match/{id}` with a polled status, because
15 shows Searching, Still-Looking and No-Hosts-Available). A match that finds a host starts a ringing call
(`calls.mjs`), so 15 moves on to 17 Outbound Ringing with a call ID 17 can read.

The sample hosts online are the ones of `hosts.md` (the lowest price is Neha's 25 per minute by voice and
Divya's 70 per minute by video). The balance follows the Store scenario (`wallet_store`).

## Endpoints
| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `GET /v1/match/quote` | Bearer | none | `200` the quote below |
| `POST /v1/match` | Bearer | `{"mode": "VOICE" or "VIDEO", "match_languages": true}` | `201 {"match_id": "M-1000"}`. The choice is remembered for the next quote |
| `GET /v1/match/:id` | Bearer | none | `200 {"status": "SEARCHING"}`, `{"status": "MATCHED", "call_id": "CALL-1000"}`, `{"status": "NO_HOSTS"}` or `{"status": "CANCELLED"}` |
| `DELETE /v1/match/:id` | Bearer | none | `204`, idempotent. A match that already has a call is not cancelled |

```json
{
  "modes": {
    "voice": {"from_price": 25, "covers_minutes": 50, "few_online": false},
    "video": {"from_price": 70, "covers_minutes": 17, "few_online": false}
  },
  "last_mode": "VIDEO",
  "match_languages": true
}
```
| Field | Meaning |
|---|---|
| `from_price` | Lowest diamonds per minute among the hosts online in the mode |
| `covers_minutes` | Whole minutes the balance covers at that price; 0 shows Balance-Too-Low |
| `few_online` | Fewer than 3 hosts are online in the mode |
| `last_mode`, `match_languages` | The last choice, preselected on 13.1 |

### Errors
| Status | Code | When |
|---|---|---|
| 400 | `BAD_REQUEST` | `mode` is not `VOICE` or `VIDEO`, or `match_languages` is not a boolean |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 402 | `MATCH_INSUFFICIENT_BALANCE` | The balance covers less than one minute in the mode |
| 404 | `MATCH_NOT_FOUND` | No such match (status, cancel) |
| 503 | `MATCH_UNAVAILABLE` | `start_error` scenario |
| 500 | `SERVER_ERROR` | `server_error` and `status_error` scenarios |

## Scenarios
| Key | Value | Effect | Frames |
|---|---|---|---|
| `match_quote` | `ok` (default) | Prices from the hosts online, minutes the balance covers | 13.1 Video-Selected, Voice-Selected; with `wallet_store=balance_zero`, Balance-Too-Low |
| `match_quote` | `few_online` | `few_online: true` in both modes | 13.1 Few-Hosts-Online |
| `match_quote` | `contract_error` | `modes.video` missing | 13.1 error |
| `match_quote` | `slow` | 3 s, then like `ok` | 13.1 Loading-Prices |
| `match_quote` | `drop` | Connection closed | 13.1 error |
| `match_quote` | `server_error` | 500 | 13.1 error |
| `match_result` | `found` (default) | SEARCHING for 4 s, then MATCHED with a ringing call | 15 Searching, then 17 |
| `match_result` | `still_looking` | SEARCHING for 12 s, then MATCHED | 15 Still-Looking (after 10 s) |
| `match_result` | `no_hosts` | SEARCHING for 5 s, then NO_HOSTS | 15 No-Hosts-Available |
| `match_result` | `stuck` | SEARCHING for good; the app gives up after 30 s | 15 No-Hosts-Available |
| `match_result` | `start_error` | `POST /v1/match` answers 503 | 15 No-Hosts-Available |
| `match_result` | `status_error` | `GET /v1/match/:id` answers 500; the app keeps looking | 15 Searching |
| `match_result` | `slow` | 3 s on every request, then like `found` | 15 Searching |
| `match_result` | `drop` | Connection closed on every request | 15 No-Hosts-Available |

The scenario is read when a match starts, so changing it does not turn a search that is already running into
another one.

## Open questions for the backend
1. Should the match choose the host, or hand 17 a list to ring in turn?
2. Does a match that found a host stay cancelable until the host answers?
