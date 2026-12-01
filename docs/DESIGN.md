# Design

Name: **Fic Hoard**.

A reading tracker for fanfiction, in the spirit of StoryGraph: it remembers
where you are in every story on every site, tells you when stories update or
finish, recommends what to read next, and shows you your reading in numbers.

## Decisions already made

| Decision | Ruling |
|---|---|
| Audience | Public from day one, for as many readers as possible: any browser, many fanfiction sites. |
| Feature order | 1. Tracking updates. 2. Recommendations. 3. Stats. |
| Where data lives | Accounts on the project's server, holding the minimum the features need. |
| Ratings | Star ratings are personal and never shown publicly. Kudos / favourites pass through to the site itself. |
| Money | Free, funded by donations. No paid tier, ever. |
| Licence | AGPL-3.0: anyone may run or change it, but a hosted copy must share its changes. |
| Distribution | Public GitHub repositories under the owner's personal account; installable from GitHub releases. Store listings are optional and undecided. An Android app is wanted eventually. |

## Principles

1. **Metadata and links only.** The project never stores, transmits or
   processes story text, summaries or author notes. Titles, authors, tags,
   counts and dates only. No story text is ever given to an AI model.
2. **The author's site stays the place to read.** Every work links back to
   its source. Kudos, favourites and comments happen on the source site.
3. **Private by default.** A library is visible only to its owner unless they
   publish a list. Nothing about who reads what is ever exposed.
4. **No scores on free hobby writing.** No public ratings, no rankings of
   works or authors.
5. **Polite to the sites.** Prefer data the reader's own browser already
   loaded; fetch from servers slowly, identifiably, and only public pages.
6. **Self-hostable.** Anyone can run their own copy of the server.

## Parts

```
packages/core        Site adapters and shared types (TypeScript, no dependencies).
packages/content     The script that runs on story sites. Built as a userscript.     [built]
                     The same script will be packaged as a browser extension and
                     run inside the Android app's browser.                          [not built yet]
apps/server          Accounts, libraries, the shared catalogue, the API.            [built; update checks by the server itself not yet]
apps/web             Web app, installable on a phone (PWA). No build step.          [built]
apps/android         Android app: the server's web app in its own window, with       [built]
                     Share. Reading inside it with automatic progress.              [not built yet]
```

### Site adapters (`packages/core`)

One module per site. An adapter is a set of pure functions over a parsed page:

- `matchUrl(url)` – is this a work on my site, and which one?
- `parseWorkPage(doc, url)` – the work's metadata and the chapter being read.
- `parseListing(doc, url)` – every work on a search, tag, bookmark or history page.

The same adapter runs in the extension (on the page the reader has open,
which also covers login-only works and sites that block servers) and on the
server (on a fetched public page). Adding a site means adding one adapter.

Built: Archive of Our Own, FanFiction.net. Next: sites with per-story feeds
(Royal Road, Scribble Hub, SpaceBattles / Sufficient Velocity), then Wattpad.

### One API for everything

Every client talks to the same public HTTP API ([API.md](API.md)): the web
app, the extension, and bridges for e-readers or other tools. Reading progress
has a single entry point, `POST /v1/progress`, which accepts a chapter number
or a fraction of the reader's own copy. Device-specific formats stay inside
the bridge that understands them; the server has no per-device code.

### Ways to add a story

1. **Extension**: reading a story adds it and keeps the chapter position current.
2. **Link**: paste a URL into the web app, or share it to the installed web app from a phone browser.
3. **Import**: AO3 history, bookmarks, subscriptions and "marked for later";
   FanFiction.net favourites and follows. Done by the extension walking the
   reader's own pages slowly.
4. Bridges: anything that can call the API (an e-reader sync script, a Calibre plugin).

## Feature 1: tracking updates

**Shared catalogue.** Each work is stored once, however many people track it:
identity (site + site id), the latest metadata, and when it was last observed.

**Observations.** Every read of a work (from any reader's extension, an
import, or the server) is an observation with a timestamp. The catalogue keeps
the newest. Notes from live testing:

- AO3 serves signed-out visitors cached pages, so a listing and a work page
  can disagree for a while. Newest observation wins; a lower chapter count is
  valid (authors delete chapters) and is not treated as an error.
- A listing page carries chapter counts for 20–25 works at once, so ordinary
  browsing by extension users keeps much of the catalogue fresh for free.

**Server checks** fill the gaps for public works only: slowly, with an honest
User-Agent, backing off on any refusal. How often a work is checked follows
its own history: recently updated works often, long-quiet works rarely,
completed works almost never. Sites with per-story feeds are checked by feed.

**What the reader gets**

- "You're on chapter 14 of 20: 6 chapters, 31,000 words unread."
- Statuses: reading, to read, finished, dropped, **waiting for completion**
  (tell me when it's finished).
- A "probably abandoned" flag after a long silence relative to the work's own rhythm.
- Delivery: in-app list, browser push notification, optional email digest,
  a private feed URL.

## Feature 2: recommendations

1. **From tags, from the first day**: fandom, pairing, tropes, length, rating,
   complete-only; plus a hard exclusion list for things the reader never wants.
   Needs a shared vocabulary across sites (AO3's canonical tags as the spine).
2. **From readers, opt-in**: "people who finished this also finished…".
   Built only from accounts that opted in, only from finish / re-read
   signals, never revealing any individual's library.
3. **Lists made by people**: a reader can publish a list of works with their own notes.

### Telling it what you want

Whatever the engine works out by itself, the reader can steer it directly.
These actions are on every work: in the library, on a suggestion, and in the
extension's panel on the story page.

| Action | Effect |
|---|---|
| **More like this** | Pulls suggestions towards this work. |
| **Less like this** | Pushes suggestions away from it. |
| **Don't use this for recommendations** | The work stays in the library and in stats, but is ignored when working out taste (a one-off, a read for a friend, a hate-read). |
| **Not interested** (on a suggestion) | Hides that work from suggestions for good. |

- **Which part?** "More" and "less" apply to the whole work by default. The
  reader can narrow it to the pairing, the tropes, the fandom, the author or
  the length, so that "less like this" about one trope does not bury a fandom.
- **Explicit beats inferred.** Order of weight: these actions, then the
  private star rating, then behaviour (finished, re-read, dropped).
- **Every suggestion says why** ("because you chose *more like this* on X",
  "shares Slow Burn and Found Family with three works you finished"), with
  the actions next to it.
- **One page lists every signal given**, each editable and removable.
- **Negative signals stay personal.** "Less like this" and "not interested"
  shape only that reader's suggestions. They never count against a work for
  anyone else (principle 4). Only positive signals from opted-in readers feed
  reader-based suggestions.

**Built so far (0.3):** suggestions from tags, the explicit actions with
narrowing, the never-suggest list, the page listing every signal, and
catalogue search. Not built: published lists, and suggestions from other
readers (which waits for pooling, see "Many instances").

## Feature 3: stats

Words read, time, fandoms, pairings, tropes, finished vs dropped, re-reads,
mood over time (from tags such as Angst, Fluff, Slow Burn), and a year in
review that can be shared as an image.

## Many instances

Anyone can run their own server, so there will be instances with one reader
and instances with many. Three things keep that workable:

1. **Clients take a server address.** The web app is served by its instance;
   the extension, the Android app and bridges ask which server to use.
2. **Moving is easy.** Export from one instance, import into another.
3. **Pooling, opt-in, between instances that trust each other.** A small
   instance has too few readers for reader-based suggestions, and its catalogue
   learns slowly. An instance may therefore publish, and fetch from named peers:
   - catalogue observations (public story details only);
   - reader-based signals as counts only: "N readers finished both A and B",
     published only above a minimum N, so that a one-reader instance never
     publishes something that is really one person's library.

   A small instance can fetch a large instance's published table and compute
   suggestions locally, without sending anything about its own readers.

   Pooling can be abused: an instance can invent readers to push a story. So
   each admin chooses which peers to listen to, every peer's influence is
   capped, and nothing from peers ever outranks a reader's own explicit signals.
   Libraries, ratings, notes and negative signals never leave an instance.

This is not general federation (no accounts or timelines across servers), and
it is not built yet. It belongs with reader-based suggestions in release 2.

## Running a public instance

- Sign-up can be open, by invite code, or closed (`SIGNUP` setting).
- The people who run it (`FICHOARD_ADMINS`) have a People screen: account
  facts only (joined, last active, invited by), never a library. They can sign
  an account out, suspend it, erase it, or erase it together with everyone it
  let in. Every invite records who made it, so access given by an account
  that turns out to be misused can be traced and withdrawn in one step.
- Erasing an account removes the person and everything of theirs. Story
  details in the shared catalogue are not personal data and stay.
- Every instance serves a privacy page stating what is kept and how to
  export or delete it.
- The project's own instance starts small, by invite, and can move hosts by
  copying one database file.

## Data kept per person

| Kept | Why |
|---|---|
| Username, sign-in secret (passkey or password hash) | To have an account. |
| Email, optional | Only for email digests and account recovery. |
| Per work: status, last chapter read, dates, private rating, private note | Tracking, stats. |
| Per work: recommendation signals (more / less like this and which part, don't use, not interested) | Recommendations. |
| Preference lists (exclusions, notification choices) | Recommendations, alerts. |
| Opt-in flag for reader-based recommendations | Consent. |

Never kept: story text, site passwords or cookies, browsing outside supported
story pages, real names, IP addresses beyond short-lived abuse protection.
Full export and full deletion are available from day one.

**Kudos / favourite pass-through.** The extension presses the site's own
button inside the reader's logged-in tab. The server never holds a site login.
Without the extension, the app opens the work at its kudos button.

## Distribution

| Piece | From GitHub alone | Needs a store |
|---|---|---|
| Web app | Yes: it is a website; "install" from the browser menu on Android, iOS, desktop. | No |
| Userscript (Tampermonkey / Violentmonkey) | Yes: one click on the release file, updates itself. Works in desktop Chrome/Edge/Firefox and Firefox for Android. | No |
| Firefox extension, desktop | Yes: Mozilla signs it without listing it; the signed file goes on the GitHub release. | No |
| Chrome / Edge extension | Developers only ("load unpacked", no updates). Chrome blocks normal installs from outside its store. | Chrome Web Store (one-off US$5) for ordinary users. |
| Firefox extension, Android | Not practical. | addons.mozilla.org listing (free). |
| Android app | Yes: APK on GitHub releases, installable and kept updated through Obtainium; F-Droid is possible because the project is open source. | Google Play optional (adult-content policy is a risk). |
| Server | Yes: container image on GitHub's registry for self-hosting. | No |

The userscript is what makes "GitHub only" workable for most people, so it is
built from the same code as the extension and ships in the first release.

## Releases

1. **Updates**: accounts, library and statuses; extension + userscript for AO3
   and FanFiction.net with automatic chapter progress; add by link; update
   alerts and "tell me when it's finished"; AO3 import.
2. **Recommendations**: tag vocabulary, exclusions, tag-based suggestions,
   the explicit actions (more / less like this, don't use, not interested),
   published lists, then opt-in reader-based suggestions.
3. **Stats**: charts and year in review. (The data is collected from release 1.)

Later: more sites, Android APK, e-reader progress.

## Open questions

- Which name and email appear on public commits (the repositories will live
  under the owner's personal GitHub account).
- Where the official server runs, and what pays for it before donations do.
- Trust in observations: any signed-in client can report metadata for a work.
  Before public launch the catalogue needs protection against false reports
  (server confirmation for public works, agreement between several readers).
- Asking the Organization for Transformative Works (AO3) for their view of
  the update-check approach before launch.
