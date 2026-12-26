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

Everything in this table also runs once a month on `main` as it is, with
nothing pushed (the 9th), and whenever it is started by hand (Actions, the
workflow, "Run workflow"). What a run fetches from elsewhere can be
withdrawn, or stop working, while nothing is pushed here: the monthly run
finds out before a release does (`.github/workflows/app.yml` says more).

| Suite | Command | Where | What it drives |
|---|---|---|---|
| App | `bash apps/app/tool/check.sh` | Flutter | The app (one codebase for Android and the browser): its state against the real server, every screen against a stand-in for it that is held to the real server's answers, its own copies of the server's rules against the server's (how a name is folded, by the same cases; what a rating and a language are called on each site, by the server's own lists read out of its source), each screen through the accessibility guidelines, for what a reader would see wrong (stray words, words that do not fit) and for what a screen reader would be told wrong (things folded into one another, a heading told with more than its own words, words told before what they are drawn under, something on a card told before the card's title, the same name on things to press on two cards, a button it cannot press, somewhere the keyboard stops that it is not told of), that a fic's own words in another language than the app's are told in that language, and the app's words among them, or a title that has none of that language's letters, are not, for a box that is no name or password handed to whatever fills in forms, at phone and wide size, light and dark; that Browse's search and its address say the same thing whichever changed, and what the browser is told of it (a new address in place of the last, never a step for Back); and Tab pressed all the way round each screen in a wide window (it comes round, and goes through all of one card before the next). A picture of every screen is kept, and the pictures the README shows are held to them: a screen that has changed fails the run until its new picture is taken (`bash apps/app/tool/readme-pictures.sh`). Also what the tests on a phone ask the server with from outside the app, against the real server: however long they wait for it, they sign in once (the server refuses a name that signs in too often). |
| App in a browser | `npm run test:web` | Chromium (Playwright) | The app as built for the browser, served by the real server under its real content policy: nothing is fetched from anywhere else, a window another site opened it in is no hold on it, its page cannot ask the browser for what the app never uses (a camera, where the reader is), sign-in survives a reload, addresses inside the app, a search on Browse as part of its address (a link to it opens it, after signing in where that is needed; a reload keeps it; typing it adds no step for Back and leaves the keyboard in the box; Back to an earlier search shows that one), a shared link, "Download my data", what the browser itself tells a screen reader of a fic's card, of a page's parts and headings and of what is in a fold, that the title and the summary of a fic in another language are marked as written in it (in the order it is drawn, the filters part by part), a long place scrolled with the keyboard's keys, a list under a filter box as it is said in passing and gone through with the arrows, that the keyboard is still in a box after Enter was pressed in it (the browser's own keyboard, which is where typing goes), that Tab and Shift+Tab go round each screen through things with a name and nothing else (the browser's own idea of where the keyboard is, which is what a screen reader follows), that a box that was typed in leaves no form of the framework's behind in the page (a "Submit" and a copy of the box, where a screen reader finds them), that one of the reader's fandoms on Browse is a button to a screen reader, which it can press, and no tick box, that a dialog is told by a name (a question by what it asks, another by its title) with the keyboard on it, and that a fic's card is told from its title on, with what its squares show after the title as one thing and what is pressed on it named for its fic. |
| Browser script | `npm run test:script` | Chromium (Playwright) | The browser script on sample fic pages, against the real server: connecting with a code, a fic hoarded and its chapters marked read, the place in a chapter kept, a listing marked and hoarded, a list its reader keeps on Archive of Our Own gone through by itself page after page (each after a while, "Stop" at every moment of it, a page with no fic on it, a next page that does not come), what a script on the page cannot do or read (a made-up press, what a mark says), the panel in a very short window. Then what the app's reader runs in a site's page. Pictures of the panel are kept. |
| Test environment | `npm run test:env` | Node | That an environment starts empty, shares nothing with another, and is gone when closed. |
| Unit and API | `npm test` | Node | The server through its HTTP API with a real database in memory (what it answers a browser's page with included: its content policy, that its pages share nothing with another site's window, what in them a browser is told never to allow); the site adapters and the reader-view sanitiser on sample pages, and the sanitiser decision by decision (each thing it keeps, each it leaves out, and where the line between them is drawn); what the build uses of its own (the fetching of the web app's fonts; that the `Dockerfile` names every image it is built on by digest, and the tool that says when one has moved on; that the workflows name every action they use by a whole commit, the same one everywhere, with its release beside it; that every run a release needs is started by every push to `main`, whatever it changes; that every picture the README shows is a file of the repository, light, and told in words to a reader who cannot see it, and that its screens are the ones held to the app). |
| Types | `npm run typecheck` | Node | Every TypeScript package. |
| Server image | `docker build -t fic-hoard .` | Docker | The image as anyone builds it from a checkout: the app built inside it with the Flutter the repository names, served by the server, answering, with its fonts. First that the build is refused when that version of Flutter is not the commit the `Dockerfile` names. |
| Bridge | `python3 -m unittest discover -s examples/kobo-bridge` | Python | The example Kobo bridge: a whole run against sample calibre and calibre-web databases (what is reported for each book, and that nothing about the reader leaves), what it hands over, how often, and what it refuses. |
| App on a phone | `bash apps/app/tool/device-test.sh` | Emulators, Android 15 and Android 8 | The app built from this commit, on a phone, against the test environment and invented fic pages: first start and sign-in, the reader on a real web view (a chapter read, the site's own page, a question that page asks, a page made for a wide screen, a link that asks for a window of its own), a search of both sites from Browse read out of sight (each site's line, the fics they list, no page shown; and a site that answers "429 Too Many Requests", told from a page of its own by the real web view and said on its line), a list its reader keeps on a site opened from Import and gone through by itself in the real web view (to its last page; and one that runs into "429 Too Many Requests", which stops it there), a fic shared to it, a fic link opened with it. Then the app installed over the one before it (its server, its sign-in, how the reader view was set, and a fic site's sign-in are all still there), the app ended by the phone while out of sight and come back to (the reader is in their chapter), a fic link that starts the app, the app closed and opened again (Home, with the fic being read a press away), a fic opened from another app and closed (the phone is where the link was pressed), the phone checking for new chapters by itself (turned on in Account, the phone's question answered; the app ended, the check run by Android, a chapter read off the fic's page and told the server, one notification, pressed: the hoard with that fic first; again with the app open, told of the newer chapter alone; nothing of it on a phone locked with a number; a site that answers "429 Too Many Requests" and for how long; turned off), and that older app against a server that already serves this one. What was on the screen is kept. |
| Managers | `node tests/managers/run.ts firefox\|chrome <manager>` | Firefox and Chrome, each with Violentmonkey | The built browser script, installed through the manager's own install page and used: connect with a code, a listing marked (what the marks say closed to the page), "+ Hoard", a chapter marked read, on from a chapter list, every page of a list its reader keeps on the site at the script's own pace (what it keeps from one page to the next is kept by the manager), "Stop" while the next page is on its way (the page stays). Screenshots are kept. |

The sample pages in `packages/core/test/fixtures` are hand-written copies
of each site's markup. No test on GitHub touches the real sites: they
refuse visitors from there. A userscript manager runs the script only at
the sites' own addresses, so for the Managers suite the sample pages are
served at those addresses by a server on the test machine, and the browser
is given a proxy that leads there and nowhere else.

## Flow by flow

**A** = automatic, on every push. **H** = by hand before a release (below).
**–** = not something that client does.

| Flow | App | Browser script | Reader, in the app on a phone | Bridge |
|---|---|---|---|---|
| Create an account by invite; refused without one | A | – | – | – |
| Sign in; wrong password refused; sign out leaves nothing behind | A (and on a phone) | – | – | – |
| Change password; other sign-ins end; device tokens withdrawn when ticked | A | – | – | – |
| Choose a server at first start | A (and on a phone) | – | – | – |
| Connect with a connection code; wrong code explained | – | A | – | – |
| A withdrawn connection is said and forgotten | – | A | – | A (API) |
| Hoard by link | A | – | – | – |
| Hoard by share | A (`/share`, and the share sheet on a phone) | – | – | – |
| A fic link opened with the app | A (on a phone) | – | A | – |
| Hoard from a fic page | – | A | A | – |
| Hoard from a listing | – | A | A | – |
| Hoard the rest of a listing at once | – | A | A | – |
| Go to the next page of a listing | – | A | A | – |
| Every page of a list its reader keeps on Archive of Our Own, by itself: each after a while, to the last; "Stop"; a next page that does not come | – | A (and inside a manager) | A (and on a phone) | – |
| Import a list of links, or a Fic Hoard export | A | – | – | – |
| Hoard from Discover | A | – | – | – |
| Already hoarded: nothing is moved | A (API) | A (API) | A (API) | A (API) |
| Open at the next unread chapter | A (link) | A (AO3 chapter list) | A (AO3 chapter list, on a phone too) | – |
| Chapter marked read at its end; Undo | A (buttons) | A | A (on a phone too) | – |
| A chapter left part-way opens where the reader stopped | A (the card says how far) | A | A | – |
| A report that fails is said and tried again | A | A | A | A |
| New chapters shown; mark as seen | A | A (listing marks) | – | – |
| Shelves, search, filters, sorting | A | – | – | – |
| Discover: suggestions, steering, Browse | A | – | – | – |
| Browse's sort orders, filters and filter line | A (API, and the Filters form) | – | – | – |
| A forum's fic (SpaceBattles, Sufficient Velocity), a chapter at a time | A (API: the forum adapter) | – | A (on a phone too) | – |
| Download a fic; read it with no connection; Export as EPUB | A | – | A (on a phone too) | – |
| Check a download for new chapters; nothing new is said, with the time | A | – | – | – |
| New chapters looked for by the phone with the app closed; one notification; off until turned on | – | – | A (on a phone; what is due, what is told, a check cut off anywhere: the app's own tests) | – |
| Reading done with no connection told the server later | A | – | – | – |
| Signed out by the server before it was told: kept on the phone, told when the same reader signs in again, never told someone else | A | – | – | – |
| Sign out asks first when it takes downloads or untold reading off the phone | A | – | – | – |
| Browse searching the sites with the catalogue, out of sight | A | – | A (on a phone too) | – |
| Reader view; "Adjust text"; site page and back | – | – | A (on a phone too) | – |
| A question a site's page asks ("Are you sure?") is asked by the app | – | – | A (on a phone too) | – |
| Back in the chapter after the phone ended the app out of sight | – | – | A (on a phone too) | – |
| A fic opened from another app, closed: back where the link was pressed | – | – | A (on a phone too) | – |
| A phone whose web view is too old to read with says what to update | – | – | A (on a phone too) | – |
| A question before something is undone ("Unhoard this fic?") | A | – | – | – |
| Invites; People: suspend, sign out, delete | A | – | – | – |
| Download my data; privacy page | A | – | – | – |
| Hand over hoarded fics to be fetched | – | – | – | A |
| Reading progress from an e-reader | – | – | – | A |
| Text that looks like HTML is shown as text | A | A (sanitiser) | A (sanitiser) | – |
| A database from every earlier release opens | A (API) | – | – | – |
| Coming from the app or the web app before this one: still signed in, settings kept | A (in a browser, and on a phone) | – | A (on a phone) | – |

The App column is the app's own code, which is the same in a browser and on
Android: its screens are tested once, and "on a phone" marks what is also
run on an emulated phone, where the phone itself takes part. The Reader
column is the reader's code tested against a stand-in for a fic site's
page, with "on a phone" where it is also run on a real web view.

The Browser script column is the script's code run in Chromium with a stand-in
for the userscript manager; the Managers suite repeats the main flows
(connect, listing, "+ Hoard", a chapter read, on from a chapter list) inside
a real manager in Firefox and Chrome.

"A (API)" means the rule is tested where it is enforced, on the server,
not once more through that client's screen.

## How the tests wait

No step waits a set time and hopes. A test of a screen waits until the app
has nothing left to do; a test in a browser waits for what the page says
(its accessibility tree, the same a screen reader is given), reads what
the app itself put into a box by pressing into that box first (until a box
has had the keyboard, the framework's engine leaves the page's own box
empty, for a screen reader too: flutter/flutter#194548), presses
keys in a box only once the app listens to that box, and presses the next
key, or lets go of the mouse, only once the page has taken the last press
in (the framework's engine puts a little of its bookkeeping of where the
keyboard is off by a timer of no length; the page is asked to run a timer
of its own after it, which no hand would need); a test on a
phone waits for words on the screen or for what the server holds. The only
waits by the clock show that something does *not* happen (a chapter is not
marked read before its end is reached), and are marked as such where they
stand.

## What the invented pages say

An invented page of a fic says what the invented hoard has heard of that
fic: as many chapters out, the same date. Where the two differ, what a
screen says depends on which of them it asked, and a test passes or fails
by that and not by what it is about. So the app's stand-in server notes
every report of a page older than what it holds, and each of the app's
tests ends by failing if one came that the test had not said it meant
(`apps/app/test/flutter_test_config.dart`; a test about an old copy says so
with `oldCopiesMeant`). The fic the tests on a phone read is held to the
same: the test environment's own tests read its invented page with the
project's reader of Archive of Our Own pages and compare the chapters it
gives with the hoard's (`tests/env/env.test.ts`).

## Would the tests notice?

A test that passes says little until it is known to fail when the code is
wrong. Mutation testing makes the code wrong on purpose, one small change at
a time (a *mutant*: a `<` made `<=`, a condition made `true`, a call left
out, a text emptied), runs on each the tests that run that code, and lists
every change no test failed on: a decision of the code that nothing checks.
`npm run mutate` does it for the lines changed since `origin/main`
(`npm run mutate -- --base <commit>` since another commit,
`npm run mutate -- <file>…` for whole files, `<file>:<first>-<last>` for
lines of one, `-- --jobs 2` for two at a time). It is run before a change
is pushed, not on every push: it runs the tests hundreds of times (a few
minutes for a change to the server, half an hour for a large file of the
app).

- **The server and the shared code** are mutated by
  [StrykerJS](https://stryker-mutator.io), only on the lines asked about.
  A mutant is tried with the test files that run its line: told apart by
  file, not by test, so a slow test file makes every mutant it runs slow.
- **The app** is mutated by [dart_mutant](https://pub.dev/packages/dart_mutant),
  a whole file at a time; only the mutants of the lines asked about count.
  It works in copies of the app, one for each mutant tried at a time (a few
  hundred megabytes each once their tests are built), except for a file
  whose tests do not pass in a copy, because they read something outside
  the app (the contract tests start the real server): that file is changed
  where it is, a mutant at a time, and put back after each, so leave the
  app alone while it runs. A file's mutants are tried with its nearest
  test files: those that import it, or, where none does, those that import
  a file that imports it, and so on. What only the app's own start reaches
  (`main.dart`, and what it chooses for each platform) is out of its reach:
  the phone and browser tests run that.
- **Each is installed on its own**, so that no other install fetches it:
  `npm ci --prefix tests/mutation`, and
  `dart pub global activate dart_mutant 0.2.2` (the version
  `tests/mutation/mutate.ts` asks for).
- **A mutant no test failed on is a test to write.** Unless no test could
  ever tell it from the code, because the two are the same program (a
  counter that starts at 1 instead of 0, and is only ever compared with
  itself): then it goes in `tests/mutation/equivalent.json`, with where it
  stands in its line (`at`, as the run says it) and why, and is set apart.
  The same change elsewhere in that line is not. The reports, `tests/mutation/reports/server.html` and
  `app.html`, show every mutant where it stands.
- **The whole codebase** is mutated by the Mutation workflow
  (`.github/workflows/mutation.yml`), started by hand (Actions, Mutation,
  Run workflow) about once a month and after large changes: every mutant
  of the server, the shared code and the app, shared out between GitHub's
  machines (`tests/mutation/full-run.ts`): the app's files in groups of
  about the same work, each group run in parts by dart_mutant
  (`--shard`), and the files of the server and the shared code in parts
  for StrykerJS. Its last job puts the parts together into one report, the
  artifact `mutation`: `mutation.html`, the page, and `survivors.md`,
  every mutant no test failed on, by file. A part that is missing, or a
  file a part could not test, is named there and fails that job; the
  survivors do not, because finding them is what the run is for.

## Not automatic

- **The real sites.** Archive of Our Own and FanFiction.Net change their
  pages without notice, and neither can be reached from GitHub.
- **Other userscript managers and browsers.** The script is installed and
  used inside Violentmonkey, in Firefox and in Chrome. Tampermonkey, other
  managers, and phone browsers are not automated.
- **Android versions between 8 and 15**, and real phones. The emulators run
  Android 15, and Android 8 (the oldest the app installs on) as far as its
  image goes: that image carries the web view Android 8 shipped with, which
  no phone still has, so there the test is everything but reading: the app
  starts, takes a server address, signs in, takes a share, arrives as an
  update, and explains the old web view.
- **The Kobo bridge against real calibre and calibre-web.** A whole run is
  tested against small databases laid out as those programs lay theirs
  out; a change in a newer calibre-web would not be seen.
- **A phone left to itself**: that Android runs the checks for new chapters
  about when it is asked to, asleep overnight, saving its battery, or
  after a restart. The device test has it run them on the spot, and reads
  that Android means to keep them through a restart.
- **A site's own sign-in and its questions** (AO3's adult-content question,
  FanFiction.Net's checks) inside the Android app.

## By hand before a release

1. Review every picture from the app's run, the browser script's and the
   emulated phones' ([RELEASING.md](RELEASING.md#2-the-review)).
2. With the newly built script, on the real sites: a fic page and a listing
   on Archive of Our Own, on FanFiction.Net's wide and phone pages, and a
   story thread on SpaceBattles or Sufficient Velocity.
   Every fic is read with its title, author, chapter count and summary; the
   marks are drawn.
3. On a real phone, with the signed app from the release: open a fic from
   Home on each site, at a chapter past the first; read to the end of a
   chapter; "Adjust text"; "View site page" and back; a listing; a forum's
   fic; a fic downloaded, then read with the phone in airplane mode.
4. Install the released script in a userscript manager: connect, open a
   fic, see the panel.
