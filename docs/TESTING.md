# Testing

What is checked automatically, where, and what is still checked by hand.
A flow that is in neither list is not claimed to work.

## Where tests run

Every test runs in a test environment that is started for it and is gone
afterwards. No test, on GitHub or on anyone's machine, is pointed at a
server that people use, and no test signs in to a real account.

- **The server** is the real one, started by the test with its database in
  memory: it begins empty, and nothing of one test (or one run) is there for
  the next. `tests/env/hoard.ts` is that environment for the browser tests
  of the app; the other suites start the same server the same way.
- **The fic sites** are sample pages kept in this repository, never the real
  sites (see below for the one check that does read them).
- **GitHub runs exactly these commands.** A workflow has no environment of
  its own: what passes there is what passes here.
- **A look by hand uses it too.** `npm run env` starts the environment with
  an invented hoard of fics shaped like real ones (long fandom names, forty
  tags, titles in other scripts) and says where it is and how to sign in;
  `npm run env -- --lan` makes it reachable from a phone or an emulator.
  Ctrl-C ends it, and nothing remains.

## What runs on every push

| Suite | Command | Where | What it drives |
|---|---|---|---|
| App | `bash apps/app/tool/check.sh` | Flutter | The app (one codebase for Android and the browser): its state against the real server, every screen against a stand-in for it, each screen through the accessibility guidelines at phone and wide size, light and dark. A picture of every screen is kept. |
| App in a browser | `npm run test:web` | Chromium (Playwright) | The app as built for the browser, served by the real server under its real content policy: nothing is fetched from anywhere else, sign-in survives a reload, addresses inside the app, a shared link, "Download my data". |
| Browser script | `npm run test:script` | Chromium (Playwright) | The browser script on sample fic pages, against the real server: connecting with a code, a fic hoarded and its chapters marked read, the place in a chapter kept, a listing marked and hoarded, what a script on the page cannot do. Then what the app's reader runs in a site's page. Pictures of the panel are kept. |
| Test environment | `npm run test:env` | Node | That an environment starts empty, shares nothing with another, and is gone when closed. |
| Unit and API | `npm test` | Node | The server through its HTTP API with a real database in memory; the site adapters and the reader-view sanitiser on sample pages. |
| Types | `npm run typecheck` | Node | Every TypeScript package. |
| Bridge | `python3 -m unittest discover -s examples/kobo-bridge` | Python | The example Kobo bridge: a whole run against sample calibre and calibre-web databases (what is reported for each book, and that nothing about the reader leaves), what it hands over, how often, and what it refuses. |
| UI and UX | `npm run test:ui` | Chrome | The web app as a reader uses it, and the browser script on sample fic pages. Phone and desktop, light and dark. Screenshots are kept. |
| Android | `apps/android/ci-smoke.sh` | Emulator, Android 15 | The app built from this commit, and the last released signed app. Screenshots are kept. |
| Managers | `node tests/managers/run.ts firefox\|chrome <manager>` | Firefox and Chrome, each with Violentmonkey | The built browser script, installed through the manager's own install page and used: connect with a code, a listing marked, "+ Hoard", a chapter marked read, on from a chapter list. Screenshots are kept. |

The sample pages in `packages/core/test/fixtures` are hand-written copies
of each site's markup. No test on GitHub touches the real sites: they
refuse visitors from there. A userscript manager runs the script only at
the sites' own addresses, so for the Managers suite the sample pages are
served at those addresses by a server on the test machine, and the browser
is given a proxy that leads there and nowhere else.

## Flow by flow

**A** = automatic, on every push. **H** = by hand before a release (below).
**–** = not something that client does.

| Flow | Web app | Browser script | Android app | Bridge |
|---|---|---|---|---|
| Create an account by invite; refused without one | A | – | – | – |
| Sign in; wrong password refused; sign out leaves nothing behind | A | – | A (debug sign-in) | – |
| Change password; other sign-ins end | A | – | – | – |
| Choose a server at first start | – | – | A | – |
| Connect with a connection code; wrong code explained | – | A | – | – |
| A withdrawn connection is said and forgotten | – | A | – | A (API) |
| Hoard by link | A | – | – | – |
| Hoard by share | A (`/share`) | – | A | – |
| Hoard from a fic page | – | A | A | – |
| Hoard from a listing | – | A | A | – |
| Hoard the rest of a listing at once | – | A | A | – |
| Go to the next page of a listing | – | A | A (offered, not pressed) | – |
| Import a list of links, or a Fic Hoard export | A | – | – | – |
| Hoard from Discover | A | – | – | – |
| Already hoarded: nothing is moved | A (API) | A (API) | A (API) | A (API) |
| Open at the next unread chapter | A (link) | A (AO3 chapter list) | A (AO3 chapter list) | – |
| Chapter marked read at its end; Undo | A (buttons) | A | A | – |
| A chapter left part-way opens where the reader stopped | A (the card says how far) | A | A | – |
| A report that fails is said and tried again | A | A | A (server gone) | A |
| New chapters shown; mark as seen | A | A (listing marks) | – | – |
| Shelves, search, filters, sorting | A | – | – | – |
| Discover: suggestions, steering, Browse | A | – | – | – |
| Reader view; "Adjust text"; site page and back | – | – | A | – |
| A question from the web app ("Unhoard this fic?") | A | – | A | – |
| Invites; People: suspend, sign out, delete | A | – | – | – |
| Download my data; privacy page | A | – | – | – |
| Hand over hoarded fics to be fetched | – | – | – | A |
| Reading progress from an e-reader | – | – | – | A |
| Text that looks like HTML is shown as text | A | A (sanitiser) | A (sanitiser) | – |
| A database from every earlier release opens | A (API) | – | – | – |

The Browser script column is the script's code run in Chrome with a stand-in
for the userscript manager; the Managers suite repeats the main flows
(connect, listing, "+ Hoard", a chapter read, on from a chapter list) inside
a real manager in Firefox and Chrome.

"A (API)" means the rule is tested where it is enforced, on the server,
not once more through that client's screen.

## How the tests wait

No step waits a set time and hopes. The app marks its root element while it
awaits its server (`data-busy`), and the browser suite settles on that and
on the browser's own report of each request; the emulator test waits for
words on the screen or for what the server holds, and looks at what each
press did. The only waits by the clock show that something does *not*
happen (a chapter is not marked read before its end is reached), and are
marked as such where they stand.

## Not automatic

- **The real sites.** Archive of Our Own and FanFiction.Net change their
  pages without notice, and neither can be reached from GitHub.
- **Other userscript managers and browsers.** The script is installed and
  used inside Violentmonkey, in Firefox and in Chrome. Tampermonkey, other
  managers, and phone browsers are not automated.
- **Android versions between 8 and 15**, and real phones. The emulator runs
  Android 15, and Android 8 (the oldest the app installs on) as far as its
  image goes: that image carries the web view Android 8 shipped with, which
  no phone still has, so there the test is that the app starts, takes a
  server address, and explains the old web view.
- **The Kobo bridge against real calibre and calibre-web.** A whole run is
  tested against small databases laid out as those programs lay theirs
  out; a change in a newer calibre-web would not be seen.
- **A site's own sign-in and its questions** (AO3's adult-content question,
  FanFiction.Net's checks) inside the Android app.

## By hand before a release

1. Review every screenshot from the UI run and the emulator run
   ([RELEASING.md](RELEASING.md#2-the-review)).
2. With the newly built script, on the real sites: a fic page and a listing
   on Archive of Our Own, and on FanFiction.Net's wide and phone pages.
   Every fic is read with its title, author, chapter count and summary; the
   marks are drawn.
3. On a real phone, with the signed app from the release: open a fic from
   Home on each site, at a chapter past the first; read to the end of a
   chapter; "Adjust text"; "View site page" and back; a listing.
4. Install the released script in a userscript manager: connect, open a
   fic, see the panel.
