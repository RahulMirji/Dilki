# Host discovery (13 Home Feed, 14 Filter & Search, 16 Host Profile)
> Development only. `hosts.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the Explore tab: the header and banners of 13, the host feed, presence updates, the
filter and search sheet of 14 and the public host profile of 16 (`architecture.md` §7.3 names
`GET /hosts`, `GET /hosts/{id}`, `POST /hosts/{id}/favorite`; the rest is proposed by the UI). Paths
are relative to the API base URL, which already ends in `/v1`.

The twelve sample hosts are `HST-1` (Priya) to `HST-12` (Pooja). Their IDs are the ones `calls.mjs`, `chats.mjs`
and `reports.mjs` accept, so a card opens a profile that can call, message and report. Photos are the pictures
of the golden tests, served at `/__mock/hosts/photo/:name` (`priya`, `priya_alt`, `priya_full`, `ananya`,
`ananya_alt`). Every host is in India (`country: "IN"`) and names its state. One host has no photo, one has voice only and one has video only. The viewer is Aarav; the
balance follows the Store scenario (`wallet_store`: 1250, 0 or 12480).

Display texts (banner title/body/cta, state, language and country names, the `HOST_NOT_FOUND` message) come in
the language of `Accept-Language` (`en`, `hi`, `kn`, `ta`, `te`; English otherwise). Host names, bios and reviews
stay as written.

## Endpoints
| Method and path | Auth | Request | Success response |
|---|---|---|---|
| `GET /v1/home` | Bearer | none | `200` the home object below |
| `GET /v1/hosts` | Bearer | query `category` (`POPULAR` default, `NEW`, `VIDEO`, `AUDIO`, `NEARBY`), `mode` (`VIDEO` or `VOICE`), `languages` (codes, comma separated), `cursor` | `200 {"featured"?, "items", "next_cursor"}` |
| `GET /v1/hosts/presence` | Bearer | query `ids` (comma separated) | `200 {"presence": {"HST-1": "ONLINE"}}`, known hosts only |
| `GET /v1/hosts/filters` | Bearer | none | `200` the filter options below |
| `DELETE /v1/hosts/recent-searches` | Bearer | none | `204` |
| `GET /v1/hosts/search` | Bearer | query `q`, `mode` (`ALL` default, `VIDEO`, `VOICE`) | `200 {"hosts": [...]}`; an empty `q` gives `[]` |
| `GET /v1/hosts/:id` | Bearer | none | `200` the profile below |
| `PUT /v1/hosts/:id/favorite` | Bearer | none | `204`, idempotent |
| `DELETE /v1/hosts/:id/favorite` | Bearer | none | `204`, idempotent |
| `GET /__mock/hosts/photo/:name` | none | none | `200 image/jpeg` (mock only) |

### Home (`GET /v1/home`)
```json
{
  "balance": 1250,
  "me": {"nickname": "Aarav", "avatar_url": null},
  "banners": [{"id": "BNR-1", "title": "...", "body": "...", "cta": "...", "image_url": null, "target": "30", "host_id": null, "kind": "OFFER"}],
  "categories": ["POPULAR", "NEW", "VIDEO", "AUDIO", "NEARBY"],
  "host_verification_pending": false
}
```
`target` is the design screen ID a banner opens (`30` Store, `16` with `host_id`). `kind` (optional) is
`OFFER` (gems in place of the picture), `SPIN` (a prize wheel in place of the picture; a tap opens the Spin & win
wheel, `wallet.md`, and `target` is ignored) or absent/unknown for a normal banner with `image_url`. The server lists the
categories it offers; Nearby may be cut (`tasks.md` T-31).

### Feed (`GET /v1/hosts`)
`featured` (the carousel) comes with the first page only; `items` are the grid. Page one has 3 featured hosts and
4 items, later pages 4 items each. `next_cursor` is opaque and `null` on the last page. Popular sorts by rating,
New by the day the host joined, Nearby keeps the hosts near the viewer. Each host:
`{id, name, photo_url, presence, country, state, age, languages, rating, followers, voice_rate, video_rate}`. `photo_url` may be `null`,
standard rates are the same for all hosts (`voice_rate: 40`, `video_rate: 80`), `languages` are display names. `state` is the Indian state the host
is from, as a display name (`"Karnataka"`, `"Tamil Nadu"`); it is optional (absent or `null` hides it on the card).
Dilki launches in India only, so 13 shows the state instead of a country flag; every sample host has `country: "IN"`.
13 lists `featured` first, then `items`, as one single-column list (a host is in one of the two only).

### Filters and search
`GET /v1/hosts/filters` gives `{recent_searches, languages: [{code, label}], age_groups}`. `age_groups` is
`null` until the API offers the age filter (open question Q2). A search is remembered as a recent search (5 at most,
newest first) until `DELETE /v1/hosts/recent-searches`. A search row is `{id, name, public_id, photo_url, status}`.

### Profile (`GET /v1/hosts/:id`)
`{id, name, public_id, status, age, country: {code, name}, state, languages, photos, intro_url, bio, rating,
review_count, talk_hours, followers, voice_rate, video_rate, chat_enabled, favorite, rating_counts: {"5".."1"}, reviews:
[{author, rating, text, created_at}], reviews_cursor, viewer_balance}`. `intro_url` is `null` in the mock: the app
has no video player yet. `reviews_cursor` is set while more reviews exist than the five sent. `favorite` reflects
the PUT and DELETE calls of this server run.

### Errors
| Status | Code | When |
|---|---|---|
| 400 | `BAD_REQUEST` | Unknown `category`, `mode` or language code; a `cursor` the server did not issue |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 404 | `HOST_NOT_FOUND` | No such host (profile, favorite) |
| 500 | `SERVER_ERROR` | `server_error` scenarios, and the pages after the first in `load_more_error` |

## Scenarios
| Key | Value | Effect | Frames |
|---|---|---|---|
| `disc_home` | `ok` (default) | Header, two banners, five categories | 13 Default |
| `disc_home` | `guest_pending` | `host_verification_pending: true` | 13 Guest-Verification-Pending |
| `disc_home` | `without_nearby` | No `NEARBY` category | 13 Without-Nearby |
| `disc_home` | `no_banners` | `banners: []` | 13 without the carousel |
| `disc_home` | `contract_error` | `me` missing | 13 load error: banner, pull down to retry |
| `disc_home` | `slow` | 3 s, then like `ok` | 13 Loading |
| `disc_home` | `drop` | Connection closed | 13 Offline-Cached once an earlier load was saved on the device, otherwise 13 load error |
| `disc_home` | `server_error` | 500 | 13 load error |
| `disc_hosts` | `ok` (default) | 3 featured and 9 more hosts in pages of 4 | 13 Default, Load-More |
| `disc_hosts` | `empty` | No hosts | 13 Empty |
| `disc_hosts` | `long_name_missing_photo` | The first featured host has a 34-character name and no photo | 13 Long-Name-Missing-Photo |
| `disc_hosts` | `load_more_error` | Page one is fine; pages after it answer 500 | 13 Load-More failing |
| `disc_hosts` | `contract_error` | The first grid host has no `photo_url` | 13 load error |
| `disc_hosts` | `slow` | 3 s, then like `ok` | 13 Loading |
| `disc_hosts` | `drop` | Connection closed | 13 Offline-Cached once an earlier load was saved on the device, otherwise 13 load error |
| `disc_hosts` | `server_error` | 500 | 13 load error |
| `disc_presence` | `steady` (default) | Every host keeps its status | 13 Default |
| `disc_presence` | `churn` | Every 15 s one host in four flips between `ONLINE` and `BUSY` | 13 Busy-Status-Change |
| `disc_presence` | `server_error` | 500 on the poll | the next poll tries again |
| `disc_filters` | `ok` (default) | Recent searches, seven languages, `age_groups: null` | 14 Default |
| `disc_filters` | `with_age_groups` | Four age groups | 14 Q2-Age-Group |
| `disc_filters` | `no_recent` | No recent searches | 14 without the list |
| `disc_filters` | `contract_error` | `age_groups` missing | 14 Error |
| `disc_filters` | `slow` | 3 s, then like `ok` | 14 loading |
| `disc_filters` | `drop` | Connection closed | 14 Error |
| `disc_filters` | `server_error` | 500 | 14 Error |
| `disc_search` | `ok` (default) | Hosts whose name or ID contains the query | 14 Results |
| `disc_search` | `no_results` | `hosts: []` | 14 No-Results |
| `disc_search` | `slow` | 3 s, then like `ok` | 14 Searching |
| `disc_search` | `drop` | Connection closed | 14 Error |
| `disc_search` | `server_error` | 500 | 14 Error |
| `disc_profile` | `ok` (default) | Priya-like profile, three photos, both modes, five reviews | 16 Default |
| `disc_profile` | `long_bio` | A bio of 700 characters | 16 Long-Bio |
| `disc_profile` | `no_reviews` | No reviews, counts 0 | 16 No-Reviews |
| `disc_profile` | `no_photos` | `photos: []` | 16 Missing-Photos |
| `disc_profile` | `voice_only` | `video_rate: null` | 16 Video-Mode-Off |
| `disc_profile` | `chat_off` | `chat_enabled: false` | 16 Chat-Off-Toast |
| `disc_profile` | `busy` | `status: BUSY` | 16 Host-Busy |
| `disc_profile` | `offline` | `status: OFFLINE` | 16 Host-Offline |
| `disc_profile` | `not_found` | 404 `HOST_NOT_FOUND` | 16 Error |
| `disc_profile` | `contract_error` | `photos` missing | 16 Error |
| `disc_profile` | `slow` | 3 s, then like `ok` | 16 Loading |
| `disc_profile` | `drop` | Connection closed | 16 Error |
| `disc_profile` | `server_error` | 500 | 16 Error |
| `disc_favorite` | `ok` (default) | 204, kept until `/__mock/reset` | 16 Favorite-On |
| `disc_favorite` | `slow` | 3 s, then 204 | 16 heart pending |
| `disc_favorite` | `drop` | Connection closed | 16 heart rolls back |
| `disc_favorite` | `server_error` | 500 | 16 heart rolls back |

## Open questions for the backend
1. 13 no longer has a carousel: it shows `featured` as the top of the host list. Can `featured` be dropped, or is it
   a separate ranking the server wants on top?
2. Should `GET /hosts/presence` give `last_seen` for offline hosts, or will presence arrive over the WebSocket
   (`presence.update`, `feed.subscribe`, `architecture.md` §7.4) instead of polling?
3. The reviews of 16 page with `reviews_cursor`, but no endpoint for the next page is drafted yet.
4. `intro_url` needs the client's choice of player and format.
