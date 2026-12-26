# API

Everything a client can do goes through this HTTP API: the web app, the
browser script, the Android app, and any bridge someone writes for an
e-reader or another tool. There is no second, private interface.

- Base path: `/v1`. Requests and responses are JSON.
- Authentication: `Authorization: Bearer <token>`. A token comes from signing
  in, or from `POST /v1/tokens` (a named token for one device or bridge, which
  can be revoked without changing the password).
- A **sign-in token** (from `POST /v1/sessions` or `/v1/accounts`) can do
  everything. It ends by itself when it has not been used for 90 days. A
  **device token** (from `POST /v1/tokens`) works in the hoard only: it
  cannot make or remove tokens or invites, change the password, sign other
  browsers out, delete the account, export it, or use the People routes
  (403), and `GET /v1/account` does not give it the email address.
- Errors: `{"error": {"code": "...", "message": "..."}}` with a 4xx status.
  `401 unauthorized` means the token is not (or no longer) good; a wrong
  password given to confirm something is `401 bad_credentials`, and the
  token is as good as it was. `429` means too many tries: wait and try
  again. Signing in is limited for each address, for each address at one
  name, and for each name whoever tries. When a name's tries are used up,
  a try from a place its owner signed in from in the last 30 days is still
  looked at, within what that address may try: wrong passwords sent under
  a name do not keep its owner out. From anywhere else a try is refused
  until the name can be tried again, the right password too. Besides the
  limits on signing in and up, each account may make
  240 writes a minute (adding, progress, places, steering, imports,
  observations) and 60 searches or recommendation pages a minute. A
  request body over 256 KB is refused with `413`.
- Limits: a list of tags holds at most 300 names of at most 200 characters
  each; `limit` on lists is 1 to 50 (more is answered as 50); dates are real calendar days, at most
  a day ahead (a site's own time zone); a time is an ISO 8601 UTC time
  (`2026-01-02T03:04:05Z`).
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
sites: `ao3` (Archive of Our Own), `ffn` (FanFiction.Net), `sb` (SpaceBattles), `sv` (Sufficient Velocity).

## Reporting progress: `POST /v1/progress`

The one way reading progress enters the system, whatever the client.

| Field | Meaning |
|---|---|
| `work` | Required. See above. |
| `chapter` | Chapter reached, counting from 1 (`0` = not started). |
| `fraction` | Position through the reader's copy, `0` to `1`. For clients that know a percentage but not a chapter. |
| `chaptersInCopy` | How many chapters the reader's copy holds. Send it with `fraction` from an e-reader: a downloaded file can be behind the site. |
| `finished` | `true` when the reader reached the end of what they have. |
| `reread` | `true` to allow moving backwards. A move back older (`at`) than the last progress reported is ignored. |
| `ifHoarded` | `true` to report only on a work already in the library: one that is not gets 404 and is not added. For progress told late, by a device that read with no connection. |
| `at` | When it happened (ISO timestamp). Defaults to now; future times are pulled back to now. |
| `client` | Free-text name of the client, kept in the reading log (`"browser"`, `"kobo-bridge"`). |
| `meta` | Optional metadata the client can see for this work (see Observations). |

Send one of `chapter`, `fraction` or `finished`.

Rules a client can rely on:

1. **Forward only.** A report at or behind the stored position changes
   nothing, so a device that syncs late cannot rewind progress made elsewhere.
   Set `reread` to go back deliberately; send `at` with a report told late,
   and a move back from before the last progress is ignored.
2. **Idempotent.** Sending the same report twice is harmless. A bridge can
   resend its whole state on every sync.
3. **Adds the work.** Reporting on a work not in the library adds it, as
   `reading` (or `to_read` for chapter 0), unless `ifHoarded` is sent.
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
| `GET /v1/reads` | The reader's own reading log: `since` (when the account was made) and `moves`, in the order told, each `site`, `siteWorkId`, `at`, `fromChapter`, `toChapter`, `client` (`import` for a chapter that came with an import: `at` is then the time of the import, not of the reading). Putting a work on Finished by hand moves nothing here. |
| `POST /v1/library/import` `{works, status?, dryRun?}` | Bring many fics in at once: see below. |
| `PUT /v1/library/:site/:id/place` `{chapter, fraction, at?}` | Remember where the reader stopped inside a chapter: see below. |

Statuses: `to_read`, `reading`, `finished`, `dropped`, `waiting` (tell me when it is complete).

**Importing.** `works` is a list of 1 to 500 items, each `{work, status?,
chapter?, rating?, note?, meta?}`: `work` as everywhere (`{url}` or `{site,
siteWorkId}`), and whatever the place the fic comes from knew about the
reading of it. `status` beside `works` is the shelf for items that name none
(default `to_read`). A fic already in the hoard is left exactly as it is, and
a link that is not a fic on a supported site does not fail the request. The
answer is `{added, already, unsupported, unsupportedCount}` (`unsupported`
holds the first 50). With `dryRun: true` nothing is written and the answer is
`{new, have, unsupported, unsupportedCount}`, where `new` and `have` list the
fics as `site:id`.

**A place inside a chapter.** An entry's `place` is `{chapter, fraction, at}`
or `null`: the chapter the reader stopped in, and how far through that
chapter's text they were, from `0` to `1`. A reader app opens the chapter
there. It is not progress and marks nothing read. The newest report wins
(scrolling back counts), a report for a chapter already read is ignored, and
the place is gone once that chapter is read. Fics outside the hoard have no
place (`404`).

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
| `GET /v1/discover/search?q=&fandom=&site=&complete=1&sort=&hideMine=1&limit=&offset=` | Search the catalogue. `q`: words looked for in titles, tags, authors and summaries; a word can be aimed with `fandom:`, `pairing:` (`a/b`, any order), `character:`, `tag:` (or `genre:`), `category:`, `warning:`, `author:`, `site:`, `complete:yes|no`, `rating:` (`general`, `teen`, `mature`, `explicit`, `unrated`, or a site's own name; several with commas: `rating:teen,mature`, the same on every site), `language:` (`english`, `spanish`, … or the site's own name), `words>N` / `words<N` (`50k` allowed); a leading `-` means without; quotes keep words together. An aimed `character:`, `pairing:`, `tag:` and the like matches whole words of a name (`character:noceda` finds Luz Noceda; `character:noce` does not). `fandom`: a fandom's key from `/v1/discover/fandoms`, or any site's name for it. `sort`: `updated` (default), `published`, `liked`, `followed`, `commented`, `read` (by the counts each fic's site shows: kudos or favs, bookmarks or follows, comments or reviews, hits or views; a fic its site shows none of comes last), `longest`, `shortest`, `title`. Each fic carries `shelf` (the reader's, or null). `hideMine=1` leaves out fics the reader already has; `inLibrary` says how many matches they have either way. |
| `GET /v1/discover/names?kind=&fandom=&q=&limit=` | Names the catalogue has of one kind, most fics first, for a form to offer as a name is typed: `kind` is `character`, `relationship`, `tag`, `category` or `warning`; `fandom` (a key or any site's name for it) keeps to that fandom's fics; `q` keeps to names with those letters in them; `limit` 1 to 50 (12). Each is `name` (as most fics write it) and `works`. |
| `GET /v1/discover/fandoms` | Fandoms in the catalogue, most fics first: `key` (the same for every site's name for it), `fandom` (the name most fics use), `works`, `names`. |
| `GET /v1/discover/recommendations?limit=&offset=&complete=1` | Suggestions, best first, each with up to three `reasons` (`kind`, `tag`, `because`, `explicit`); `total` (how many there are) and `catalogue` (how many fics there were to choose from). |
| `GET /v1/discover/next-parts` | The parts that come next in the series the reader has finished a part of (the 100 finished last), of those the catalogue holds and the reader does not have: `{parts}`, each `series` (the series' number on Archive of Our Own, the one site with series), `position` and `work` (as in a search; `hidden` when the reader is not interested in it). A part the catalogue has not seen is not listed: that does not say there is none. |
| `PUT /v1/signals/:site/:id` `{signal?, aspects?, hidden?}` | Steer suggestions. `signal`: `more`, `less`, `exclude` (do not learn from it) or `null`. `aspects` narrows more / less to any of `pairing`, `tropes`, `fandom`, `author`, `length`. `hidden: true` = never suggest it. |
| `GET /v1/signals` · `DELETE /v1/signals/:site/:id` | Everything the reader has said; take one back. |
| `GET /v1/exclusions` · `PUT /v1/exclusions` `{tags}` | Tags never to suggest. |
| `GET /v1/saved-searches` | Browse's searches the reader saved to come back to, in the order saved: each is `name`, `q` (the words), `filters` (the filter line), `sort` (the app's name for an order) and `places` (the app's names for where it searches, on a device that searches the sites itself; may be empty). |
| `POST /v1/saved-searches` `{name, q?, filters?, sort, places?}` | Keeps one: in the place of the one saved under the same name, whatever its capitals, or after the others. `name` 1 to 100 characters, `q` up to 1,000, `filters` up to 4,000, `sort` and each of up to 20 `places` a word of letters and digits. At most 100 are kept: a 101st is refused (400). Answers `{searches}`, all now kept. |
| `DELETE /v1/saved-searches` `{name}` | Forgets the one saved under `name`, whatever its capitals, if there is one. Answers `{searches}`. |

Signals, exclusions and saved searches are private: only that reader sees them.

## Names: what the sites call things

What a site calls a fandom, and the codes its addresses take for it, as
devices came across them, kept for every device signed in to the server
(and every reader on it). For now FanFiction.Net's: the fandoms in each of
its sections' lists, and what each fandom's own form offers to narrow its
list by. Nothing kept says who read what.

| Request | Does |
|---|---|
| `GET /v1/names/ffn/fandom?name=&sections=` | A fandom's page on FanFiction.Net. `name`: the fandom as any site names it. `sections`: where to look, the likeliest first, comma-separated, each once: `anime`, `book`, `cartoon`, `comic`, `game`, `misc`, `movie`, `play`, `tv`. Looked for by the fandom's key, or by its first title alone (FanFiction.Net's "Gundam Wing/AC" is "Gundam Wing" elsewhere), in each section in turn. Answers `{page, choices}` once a section's list has it: `page` is its address's path (`/cartoon/Owl-House/`), `choices` what its form offered when last read (`{languages, characters}`, each a list of `{name, code}`), or null if no device has read its form yet. `{page: null, read}` when the section `read` must be read first: no device has read its list, or not for 7 days (the site adds fandoms). `{page: null}` when no section asked about has it. |
| `POST /v1/names/ffn/fandoms` `{section, fandoms, whole}` | Fandoms a device read in a section's list: each `{name, page}`, `name` 1 to 300 characters, `page` a fandom's path in that section (`/cartoon/<name>/`, at most 300 characters between the strokes). One that is not refuses the whole request, so a client leaves out what it cannot send. Up to 2000 at a time: a longer list comes in parts, `whole: true` with the last, and only then is what it lacks known not to be there. A whole list with no fandoms in it is refused: every section has some. |
| `PUT /v1/names/ffn/choices` `{page, languages, characters}` | What a fandom's page offered in its form, each a list of at most 5000 `{name, code}` (a name 1 to 100 characters; a code a number of 1 to 12 digits, as the page's addresses take it). In the place of what it offered before: what it no longer offers is not given out again. A form with nothing in it changes nothing a form with something said. Kept with the page, whatever names a list gives it. Answers `{kept: false}` for a page no list has had. |

## Observations: `POST /v1/observations`

`{"works": [meta, …]}` (up to 100). A client reports what it can see for works
on a page the reader has open: this is how the shared catalogue learns about
new chapters. `meta` is the `WorkMeta` shape from `packages/core`
(`site`, `siteWorkId`, `title`, `authors`, `fandoms`, `relationships`,
`characters`, `tags`, `warnings`, `categories`, `rating`, `language`, `words`,
`chaptersPosted`, `chaptersPlanned`, `complete`, `publishedAt`, `updatedAt`,
`series`, and optionally `summary`, `wordsRounded` and the counts of its
readers its site shows: `likes` (kudos, favs, a forum's likes), `follows`
(bookmarks, follows, watchers), `comments` (comments, reviews, replies) and
`hits` (hits, a forum's views)).

- `wordsRounded: true` says the site gave only a rounded count ("13k+"):
  `words` is then "at least this many", and an exact count already held is
  not replaced by it.
- What a report leaves out is kept as it was: a page that shows less (a
  listing, a phone page) does not erase what a fuller page reported.
  `chaptersPlanned: null` is itself a statement (the writer has not said how
  many chapters there will be); leave the field out when it is not known.
- A report older than what is held (by `updatedAt`) changes nothing.

## Accounts and tokens

| Request | Does |
|---|---|
| `GET /v1/health` | No sign-in needed. `{ok, signup, contact}`: whether a Fic Hoard server is here, how sign-up works (`open`, `invite`, `closed`), and the operator's contact line if set. |
| `POST /v1/accounts` `{username, password, email?, invite?}` | Create an account; returns a token. `invite` is required when sign-up is by invite. |
| `POST /v1/sessions` `{username, password, device?}` | Sign in; returns a token. |
| `DELETE /v1/sessions/current` | Sign out (revokes the token used). |
| `GET /v1/account` | Username, optional email (not to a device token), settings. |
| `GET /v1/account/export` | Everything held about the account. Sign-in token only. |
| `POST /v1/account/password` `{current, password, withdrawTokens?}` | Change the password. Every other sign-in ends (`ended`: how many). With `withdrawTokens: true` every device token is withdrawn too (`withdrawn`: how many); left out, they keep working. |
| `DELETE /v1/account` `{password}` | Delete the account and all its data. An account on the server's admin list cannot delete itself. |
| `GET /v1/tokens` · `POST /v1/tokens` `{name}` · `DELETE /v1/tokens/:id` | Device / bridge tokens. A token is shown once, when created. `GET` also lists the account's sign-ins (`sessions`: when each was made and last used, and which one is asking). |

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
| `POST /v1/admin/works/:site/:id/reset` | Forget what has been reported of one fic (its details, tags and history of changes), for the next real report to fill in afresh. For details that are wrong or were sent to mislead. Nobody's hoard changes. `404` if the fic is not known. |

An admin cannot act on themselves or on another admin.

## Writing a bridge

A bridge for a device or app needs only: a token made on the Account screen
("Devices and bridges"), a way to know which work each of its books is (the
source URL), and `POST /v1/progress`. How the device stores positions is the
bridge's own business and never reaches the server.

`work.readUrl` in a library entry is the address to open the fic at the next
unread chapter. Archive of Our Own cannot be asked for a chapter by number,
so there it is the fic's chapter list with the chapter named after the `#`
(`…/works/1234/navigate#chapter-12`); the browser script and the Android app
go on from that list to the chapter itself.
