# Fic Hoard

<img src="assets/icon-128.png" alt="Fluffnir, the Fic Hoard mascot: a green dragon asleep on a stack of books" width="96">

A reading tracker for fanfiction. It remembers where you are in every fic,
shows when fics you follow get new chapters or are finished, and suggests
what to read next. It works with Archive of Our Own (AO3), FanFiction.Net,
and the story threads of SpaceBattles and Sufficient Velocity.

<p>
  <img src="docs/pictures/the-hoard.png" width="250" alt="The Hoard on a phone: a chip for each shelf with its count (All 5, Reading 2, To read 1, Waiting 0, Finished 1, Dropped 1), a box to search the hoard, and a card for each fic. The first card is Three Rooms, a finished Les Misérables fic of 3 chapters and 9,800 words, with a full progress bar and the buttons Open fic and More. The next card, The Long Way Round, a work in progress (its square says WIP), is marked: 2 new chapters, 14,650 words; it stands at chapter 3 of 7, with the buttons Continue at chapter 4 and More. A third card, Paper Boats, begins below it.">
  <img src="docs/pictures/the-reader-view.png" width="250" alt="A chapter in the reader view on a phone, with nothing else on the screen: the fic's title, The Lighthouse Keeper's Ledger, by saltmarsh, the heading Chapter 3: Low Water, the chapter's summary and the author's notes folded away, and then the text in large dark letters on a cream page, with its italics, its bold, a note set in from the margin and a line where the scene changes.">
  <img src="docs/pictures/discover-what-is-suggested.png" width="250" alt="Discover on a phone, on its tab For you: 2 suggestions. The first card is Barricade Days, with the squares for its rating and warnings as Archive of Our Own draws them and one marked WIP (a work in progress), its writers and fandoms, its language, 48,200 words, 9 chapters so far, updated 3 weeks ago, and why it is suggested: it shares two fandoms with Three Rooms, a fic in the hoard. Under its summary and tags are the buttons Hoard it, More like this, Less like this and Not interested.">
</p>

Your hoard, a chapter in the reader view, and what Discover suggests, on a
phone. The fics in the pictures are made up: they are the ones the app's
tests use.

Fic Hoard is free and open source, and you can run your own server. The
server keeps a fic's details, the author's summary and a link to it, never
the fic's text. (A fic you download in the Android app, to read with no
connection, is kept on your phone alone.)

What there is today:

- **A server and web app**: your hoard (every fic you keep, on shelves), reading progress, what is new, steerable
  suggestions, search across everything the server has seen. A list of
  links from anywhere can be imported in one go, and your lists on Archive
  of Our Own a page at a time, or a whole list by itself once you say so.
- **A browser script** for the fic sites: marks chapters read as you finish
  them, opens a chapter where you stopped in it, and shows your shelves on
  listings.
- **An Android app**: the same app on your phone. Fics open inside it in a
  reader view: the chapter alone, in colours and type you choose. Leave a
  chapter part-way and it opens there the next time, on any of your
  devices. "Share" from a browser adds a fic. Download a fic to read it
  with no connection, or save it as an EPUB for another reader. If you turn
  it on, your phone looks for new chapters by itself and notifies you.

Not built yet: the server checking sites for updates by itself, and the
browser extension. See
[CHANGELOG.md](CHANGELOG.md) and [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

Fic Hoard is unofficial. It is not connected to, or endorsed by, Archive of
Our Own, the Organization for Transformative Works, FanFiction.Net,
SpaceBattles or Sufficient Velocity.

## Words

A work of fanfiction is a **fic**. A reader's collection is their **hoard**. To **hoard** a fic is to add it;
a fic is then **hoarded**, and everything else is **unhoarded**. To
**unhoard** it is to take it out again. The full list is in
[docs/UX.md](docs/UX.md#words).

## Try it

The maintainer runs a small server at **https://fic-hoard.duckdns.org**. New
accounts are by invite: to ask for one,
[open an invite request](https://github.com/AzaleaHarper/fic-hoard/issues/new?template=invite-request.md)
and a single-use invite link will be posted in reply.

It is a hobby server on a home connection, so it may be down at times.
Download your data now and then, and run your own server if you come to rely
on it: moving is a matter of exporting from one and importing that file
into the other (Account, "Import fics").

If you run a server of your own: sharing between servers (fic details, and
counts of which fics readers finish together, never anyone's hoard) is
planned but not built. This server will be open to it. If you are interested,
open an issue.

## Run a server

With Docker:

    docker build -t fic-hoard .
    docker run --name fic-hoard -p 8787:8787 -v fic-hoard-data:/data fic-hoard

The first build takes some minutes: it fetches Flutter, to build the app the
server serves to a browser.

A new server takes accounts by invite only. Make the first invite with
`docker exec fic-hoard node apps/server/src/invite.ts`, then open
http://localhost:8787 and create an account with it. Put it behind HTTPS
before using it from anywhere but your own machine.

Settings (environment variables):

| Setting | Meaning |
|---|---|
| `PORT`, `HOST` | Where to listen. Default `8787` on `127.0.0.1` (`0.0.0.0` in the container). |
| `FICHOARD_DB` | The database file. |
| `SIGNUP` | `invite` (default), `open` or `closed`. (`ALLOW_SIGNUP=0`, the older spelling, means `closed`.) |
| `FICHOARD_ADMINS` | Usernames who run the server, separated by commas: unlimited invites and the People screen. |
| `FICHOARD_INVITES_PER_USER` | Invites every other account may make. Default `0`. |
| `FICHOARD_CONTACT` | How to reach whoever runs the server; shown on the privacy page. |
| `FICHOARD_WEB` | The folder of the app as built for the browser (`bash apps/app/tool/build-web.sh`). Default: where that build leaves it, if it is there; without one the server is the API alone. |
| `FICHOARD_ICONS` | The folder of the icons served with the web app. Default: `assets` in the repository. |
| `TRUST_PROXY` | How many reverse proxies stand in front of the server (usually `1`); each must add the address it was called from to `X-Forwarded-For`. Unset when there is none: the header is then ignored. Sign-in limits count tries by this address, so a number that is too high lets a caller pretend to be someone else. |

Invite codes can also be made from the command line:
`node apps/server/src/invite.ts 3 "for friends"`.

### Upgrading and going back

To upgrade, build the new release and start it on the same data:

    git fetch --tags && git checkout v0.24.0
    docker build -t fic-hoard .
    docker rm -f fic-hoard
    docker run --name fic-hoard -p 8787:8787 -v fic-hoard-data:/data fic-hoard

A release that changes how the database is laid out says so in its notes,
in a **Database:** line naming the layout it brings it up to. It changes the
database on its first start, and the release before cannot open it after
that. Just before, the server keeps a copy of the database as it was, next
to it: `fic-hoard.layout-8.2026-12-12T183000Z.db` is layout 8 as it was at
18:30 UTC on 12 December 2026. It keeps the newest copy of each layout for
30 days, and removes every copy when an account is deleted, since the
account would otherwise live on in it. If it cannot keep a copy (the disk is
full), it changes nothing and stops, saying why. A release with no
**Database:** line leaves the database as it is: to go back from it, start
the release before. (0.21.0 and older releases keep no copies and remove
none.)

To go back from a release that changed the database, put the copy in the
database's place and start the release before: here 0.21.1, on layout 8.
Whatever was done on the newer release is lost.

    docker rm -f fic-hoard
    docker run --rm -v fic-hoard-data:/data --entrypoint sh fic-hoard -c 'ls /data'
    docker run --rm -v fic-hoard-data:/data --entrypoint sh fic-hoard -c 'cd /data && mkdir newer && mv fic-hoard.db* newer/ && mv fic-hoard.layout-8.2026-12-12T183000Z.db fic-hoard.db'
    git checkout v0.21.1
    docker build -t fic-hoard .
    docker run --name fic-hoard -p 8787:8787 -v fic-hoard-data:/data fic-hoard

`fic-hoard.db-wal` and `fic-hoard.db-shm`, where they are, belong to the
newer database and go into `newer/` with it: left beside the copy, they
would be read into it. Remove `newer/` once you are sure, as it holds
everyone as they were. Without Docker, the same is done in the folder of
the file `FICHOARD_DB` names.

## Use it

- **Browser script**: on the Account screen, "Track reading in your browser"
  explains the three steps. It needs a userscript manager such as
  Violentmonkey or Tampermonkey.
- **Bridges**: a small program of your own can report reading from
  somewhere else, with a token made on the Account screen.
  [examples/kobo-bridge](examples/kobo-bridge) is a working one, for a Kobo
  synced through calibre-web.
- **Android app**: add `https://github.com/AzaleaHarper/fic-hoard` in
  [Obtainium](https://github.com/ImranR98/Obtainium), which takes the file
  for your phone's kind of processor, or download that file from the latest
  release: `fic-hoard-<version>-arm64-v8a.apk` for nearly every phone,
  `fic-hoard-<version>-armeabi-v7a.apk` for an older, 32-bit one,
  `fic-hoard-<version>-x86_64.apk` for an emulator or a PC. On first start,
  enter the address of your server.

## Develop

Needs Node 22.18 or newer and, for the app, Flutter and, for its Android
build, Java (the versions in `apps/app/mise.toml`).

    npm install
    npm test              # the server, the site adapters, what reads a fic page
    npm run typecheck
    npm run build         # the browser script -> packages/content/dist/fic-hoard.user.js
    bash apps/app/tool/check.sh       # the app: format, analyze, every test; see docs/RELEASING.md
    bash apps/app/tool/build-web.sh   # the app for a browser -> apps/app/build/web
    npm run test:web      # that build, in a browser
    npm run test:script   # the browser script on sample fic pages
    node tests/managers/run.ts firefox <Violentmonkey.xpi>   # the script inside a real userscript manager; see docs/TESTING.md
    npm run server        # the API, and the app once it is built for a browser, on http://127.0.0.1:8787; data in ./fic-hoard.db
    npm run env           # a server with an invented hoard, to look at the app by hand; see docs/TESTING.md
    npm run mutate        # would the tests notice a mistake in the lines changed? see docs/TESTING.md

The server uses Node's built-in SQLite, which prints an "experimental"
warning on Node 22.

Documents: [how it works](docs/HOW-IT-WORKS.md), [the API](docs/API.md),
[design principles and the UX review](docs/UX.md),
[what is tested](docs/TESTING.md), [releasing](docs/RELEASING.md).

## Fluffnir, and a call for an artist

The dragon asleep on the hoard is **Fluffnir** (they/them). The name is
"fluff", the cosiest kind of fic, and Fáfnir, the dragon of Norse legend who
lay on a hoard of his own. Fluffnir's hoard is the to-read pile.

**Fluffnir needs an artist.** The drawing here and in the app is a
placeholder: a vector graphic made by an AI. Fluffnir should be drawn by a
person, and we want to commission one. If you draw dragons and take
commissions, or know someone who does, please
[open an issue](https://github.com/AzaleaHarper/fic-hoard/issues) and say so.

What is wanted: Fluffnir as an app icon that can still be made out at 16
pixels, and one larger drawing for this page. The artist is credited here
by name.

## Licence

AGPL-3.0. See [LICENSE](LICENSE).
