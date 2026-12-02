# API

Everything a client can do goes through this HTTP API: the web app, the
browser script, the Android app, and any bridge someone writes for an
e-reader or another tool. There is no second, private interface.

- Base path: `/v1`. Requests and responses are JSON.
- Authentication: `Authorization: Bearer <token>`. A token comes from signing
  in, or from `POST /v1/tokens` (a named token for one device or bridge, which
  can be revoked without changing the password).
- Errors: `{"error": {"code": "...", "message": "..."}}` with a 4xx status.
- Only what describes a fic is accepted: its details and the author's
  summary (`summary`, plain text, at most 5,000 characters). Unknown fields
  are dropped, so fic text cannot be stored even by mistake. A report
  without a summary does not erase one already held.

## Identifying a work

Anywhere a work is named, send either form:

```json
{ "url": "https://archiveofourown.org/works/1234/chapters/5678" }
{ "site": "ao3", "siteWorkId": "1234" }
```

Any URL of the work is fine (a chapter page, a mobile address). Supported
sites: `ao3`, `ffn`.

## Reporting progress: `POST /v1/progress`

The one way reading progress enters the system, whatever the client.

| Field | Meaning |
|---|---|
| `work` | Required. See above. |
| `chapter` | Chapter reached, counting from 1 (`0` = not started). |
| `fraction` | Position through the reader's copy, `0` to `1`. For clients that know a percentage but not a chapter. |
| `chaptersInCopy` | How many chapters the reader's copy holds. Send it with `fraction` from an e-reader: a downloaded file can be behind the site. |
| `finished` | `true` when the reader reached the end of what they have. |
| `reread` | `true` to allow moving backwards. |
| `at` | When it happened (ISO timestamp). Defaults to now; future times are pulled back to now. |
| `client` | Free-text name of the client, kept in the reading log (`"browser"`, `"kobo-bridge"`). |
| `meta` | Optional metadata the client can see for this work (see Observations). |

Send one of `chapter`, `fraction` or `finished`.

Rules a client can rely on:

1. **Forward only.** A report at or behind the stored position changes
   nothing, so a device that syncs late cannot rewind progress made elsewhere.
   Set `reread` to go back deliberately.
2. **Idempotent.** Sending the same report twice is harmless. A bridge can
   resend its whole state on every sync.
3. **Adds the work.** Reporting on a work not in the library adds it, as
   `reading` (or `to_read` for chapter 0).
4. **Finishing.** Reaching the last posted chapter of a complete work marks
   it `finished`. Finishing an older copy that is missing later chapters does
   not: the response shows the unread chapters instead.

Example, from an e-reader bridge:

```json
POST /v1/progress
{ "work": { "url": "https://archiveofourown.org/works/1234" },
  "fraction": 0.62, "chaptersInCopy": 18, "client": "kobo-bridge" }
```

The response is the library entry, plus `"moved": true|false`:

```json
{ "moved": true, "status": "reading", "lastChapter": 11,
  "unreadChapters": 9, "unreadWords": 31000,
  "work": { "site": "ao3", "siteWorkId": "1234", "title": "…", "chaptersPosted": 20, "complete": false,
            "readUrl": "https://archiveofourown.org/works/1234/navigate", … } }
```

`work.readUrl` is where to open the fic to carry on: the next unread chapter
where the site can be linked by chapter number, otherwise its chapter list.


## Library

The reader's own fics. The apps call this the reader's hoard.

| Request | Does |
|---|---|
| `GET /v1/library?status=reading` | List entries (`status` optional). |
| `PUT /v1/library` `{work, status?, meta?}` | Add a work, or change its status. |
| `GET /v1/library/:site/:id` | One entry. |
| `POST /v1/library/lookup` `{works}` | The entries, if any, for up to 200 works: for marking a listing page. |
| `PATCH /v1/library/:site/:id` `{status?, rating?, note?}` | Change status, private 1–5 rating (`null` clears), private note. |
| `DELETE /v1/library/:site/:id` | Remove the entry and its reading log. |

Statuses: `to_read`, `reading`, `finished`, `dropped`, `waiting` (tell me when it is complete).

## Updates

| Request | Does |
|---|---|
| `GET /v1/updates` | Entries with chapters posted, or completion, since the reader last acknowledged. |
| `POST /v1/updates/seen` `{works?}` | Acknowledge the listed works, or everything. |

Each entry carries `newChapters`, `newlyComplete`, `unreadChapters` and, when
the history allows it, `newWords` and `unreadWords`.

## Discover

| Request | Does |
|---|---|
| `GET /v1/discover/search?q=&fandom=&site=&complete=1&sort=&hideMine=1&limit=&offset=` | Search the catalogue. `q`: words looked for in titles, tags, authors and summaries; a word can be aimed with `fandom:`, `pairing:` (`a/b`, any order), `character:`, `tag:`, `author:`, `site:`, `complete:yes|no`, `rating:`, `language:`, `words>N` / `words<N` (`50k` allowed); a leading `-` means without; quotes keep words together. `fandom`: a fandom's key from `/v1/discover/fandoms`, or any site's name for it. `sort`: `updated` (default), `longest`, `shortest`, `title`. Each fic carries `shelf` (the reader's, or null). `hideMine=1` leaves out fics the reader already has; `inLibrary` says how many matches they have either way. |
| `GET /v1/discover/fandoms` | Fandoms in the catalogue, most fics first: `key` (the same for every site's name for it), `fandom` (the name most fics use), `works`, `names`. |
| `GET /v1/discover/recommendations?limit=&offset=&complete=1` | Suggestions, best first, each with up to three `reasons` (`kind`, `tag`, `because`, `explicit`); `total` (how many there are) and `catalogue` (how many fics there were to choose from). |
| `PUT /v1/signals/:site/:id` `{signal?, aspects?, hidden?}` | Steer suggestions. `signal`: `more`, `less`, `exclude` (do not learn from it) or `null`. `aspects` narrows more / less to any of `pairing`, `tropes`, `fandom`, `author`, `length`. `hidden: true` = never suggest it. |
| `GET /v1/signals` · `DELETE /v1/signals/:site/:id` | Everything the reader has said; take one back. |
| `GET /v1/exclusions` · `PUT /v1/exclusions` `{tags}` | Tags never to suggest. |

Signals and exclusions are private and affect only that reader's suggestions.

## Observations: `POST /v1/observations`

`{"works": [meta, …]}` (up to 100). A client reports what it can see for works
on a page the reader has open: this is how the shared catalogue learns about
new chapters. `meta` is the `WorkMeta` shape from `packages/core`
(`site`, `siteWorkId`, `title`, `authors`, `fandoms`, `relationships`,
`characters`, `tags`, `warnings`, `categories`, `rating`, `language`, `words`,
`chaptersPosted`, `chaptersPlanned`, `complete`, `publishedAt`, `updatedAt`,
`series`).

## Accounts and tokens

| Request | Does |
|---|---|
| `GET /v1/health` | No sign-in needed. `{ok, signup, contact}`: whether a Fic Hoard server is here, how sign-up works (`open`, `invite`, `closed`), and the operator's contact line if set. |
| `POST /v1/accounts` `{username, password, email?, invite?}` | Create an account; returns a token. `invite` is required when sign-up is by invite. |
| `POST /v1/sessions` `{username, password, device?}` | Sign in; returns a token. |
| `DELETE /v1/sessions/current` | Sign out (revokes the token used). |
| `GET /v1/account` | Username, optional email, settings. |
| `GET /v1/account/export` | Everything held about the account. |
| `DELETE /v1/account` `{password}` | Delete the account and all its data. |
| `GET /v1/tokens` · `POST /v1/tokens` `{name}` · `DELETE /v1/tokens/:id` | Device / bridge tokens. A token is shown once, when created. |

`DELETE /v1/sessions/others` signs out every other browser.

**Invites.** `GET /v1/invites`, `POST /v1/invites` `{note?}` (returns the code
once), `DELETE /v1/invites/:id` (unused only). The people who run the instance
(usernames in `FICHOARD_ADMINS`) invite without limit and see every invite;
other accounts may make `FICHOARD_INVITES_PER_USER` invites (default 0) and
see their own. `GET /v1/account` reports `admin` and `invitesLeft`.

**People** (admins only; never exposes a library):

| Request | Does |
|---|---|
| `GET /v1/admin/people` | Accounts: `username`, `createdAt`, `lastActiveAt`, `invitedBy`, `invited` (everyone let in through them), `suspended`, `admin`. |
| `POST /v1/admin/people/:username/sign-out` | End all their sessions and tokens. |
| `POST /v1/admin/people/:username/suspend` `{suspended?}` | Suspend (default) or restore. Suspending also signs them out. |
| `DELETE /v1/admin/people/:username` | Erase the account and its data. `?invited=1` also erases everyone it let in. |

An admin cannot act on themselves or on another admin.

## Writing a bridge

A bridge for a device or app needs only: a token from `POST /v1/tokens`, a way
to know which work each of its books is (the source URL), and
`POST /v1/progress`. How the device stores positions is the bridge's own
business and never reaches the server.
