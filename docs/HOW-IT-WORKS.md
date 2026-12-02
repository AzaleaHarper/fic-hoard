# How Fic Hoard works

This describes the software as it is today. For what each release added, see
[CHANGELOG.md](../CHANGELOG.md).

## What it keeps to

1. **About stories, never the stories.** Fic Hoard stores what describes a
   story: its title, authors, tags, counts and dates, the author's own
   summary, and a link to it. It never stores or sends story text or author
   notes.
2. **The site stays the place to read.** Every story links back to where it
   was posted.
3. **Private by default.** A reader's hoard (the stories on their shelves), its ratings and notes, and everything
   said to steer suggestions are visible only to their owner.
4. **No scores on stories.** There are no public ratings or rankings, and
   nothing one reader says counts for or against a story for anyone else.
5. **Self-hostable.** One container, one database file, no outside services.

## The parts

| Part | What it is |
|---|---|
| `packages/core` | Site adapters: for each supported site, how to recognise a story's address and read a story page or a listing page. Supported: Archive of Our Own (AO3) and FanFiction.Net. |
| `packages/content` | The browser script. It runs on the story sites, built as a userscript. |
| `apps/server` | The server: accounts, hoards, the catalogue, suggestions, and the HTTP API ([API.md](API.md)). It also serves the web app. |
| `apps/web` | The web app. Plain JavaScript, no build step. |
| `apps/android` | The Android app: the web app of the reader's server in its own window, a reader for story pages, and "Share". |
| `tests/ui` | The UI and UX check ([RELEASING.md](RELEASING.md)). |

A reader's collection is called their **hoard** everywhere a person sees it. The API, which was
named first, calls it the library.

Every client uses the same API. A "bridge" is any small program that reports
reading from somewhere else, such as an e-reader's sync data, through that
API, with a token made on the Account screen. A working example is in
[examples/kobo-bridge](../examples/kobo-bridge).

## How a story gets in

- **By link:** pasted into the web app, or shared to it from a phone.
- **From the site:** the browser script adds "+ Hoard" beside each story on a
  listing, and "Track this story" on a story page.
- **From a bridge**, through the API.

A story added by link is known only by its address until some client has
seen its page. Then its title, tags and counts appear.

## How progress is recorded

There is one way in: `POST /v1/progress`. It takes a chapter number, or a
fraction of the reader's own copy for clients (such as e-readers) that know
a percentage but not a chapter.

- Progress only moves forward, unless a re-read is asked for, so a device
  that syncs late cannot undo progress made elsewhere.
- The same report can be sent twice without harm.
- The browser script marks a chapter read once the end of the chapter has
  been on screen for a few seconds, for stories already in the hoard, and
  offers Undo.

## Reading inside the Android app

A story link in the app opens the story's own page on its own site, inside
the app, with a bar from Fic Hoard under it: whether the story is hoarded,
"Hoard it", the chapter just marked read, and Undo. Listings get the same
marks as the browser script draws.

The page belongs to the site, and the site's scripts run in it, so the page
is given nothing worth taking. It gets no server address and no sign-in, and
it has no way to call the app. The app asks the page what it shows, through
a small script that only looks, and sends every report to the reader's
server itself. Signing in to a story site happens on that site's own page;
Fic Hoard never sees it.

## How it learns about new chapters

The server keeps one **catalogue** entry per story, shared by everyone on
that server. Clients tell it what they see: the browser script reports the
details of every story on the pages its reader opens, and bridges can do the
same. The newest report wins. A report whose own "updated" date is older
than the one already held is ignored, because sites serve cached pages.

When the catalogue learns a story has more chapters, or has been completed,
everyone with it on a shelf sees that under "New since you last looked".

**The server does not visit story sites by itself.** A story nobody's client
has looked at since it updated will not show the update yet.

## Suggestions

Suggestions are stories in the catalogue that a reader does not have, chosen
by what they share with that reader's shelves: pairing, fandom, author and
tags, with rare tags counting for more than common ones.

How much each story on a reader's shelves counts, strongest first:

1. what they said: "more like this" or "less like this", optionally for only
   its pairing, tropes, fandom, author or length; "do not learn from this
   one" leaves a story out altogether;
2. their private rating;
3. their shelves: finished, reading, waiting, to read, dropped.

A story is suggested only if it shares a fandom, pairing or author, or two
tags, or matches something asked for outright. Stories carrying a tag on the
reader's never-suggest list, and stories marked "not interested", are never
suggested.

Tags are compared as written. The same fandom named differently on two
sites counts as two fandoms.

## What is stored about a person

- A username and a one-way hash of the password. An email address only if
  one is given.
- For each story on their shelves: the shelf, the chapter reached, the dates
  it was added, started and finished, and their rating and note.
- A reading log: when their position moved, and which client reported it.
- What they have said to steer suggestions, and their never-suggest tags.
- The names of their device tokens and when each was last used.
- Who invited them, and whether the account is suspended.

Never stored: story text, passwords or cookies for any story site, or what
they browse outside the pages of supported story sites. Fic Hoard does not
store network addresses; the web server in front of it may keep its own
logs, which is up to whoever runs it.

A reader can download everything held about them and delete their account.
Deleting removes all of the above. Catalogue entries are about stories, not
people, and stay.

## Running a server

Sign-up can be open, by invite, or closed. The usernames listed as running
the server can invite without limit and have a **People** screen showing,
for each account, when it joined and was last active and who invited it.
It never shows anyone's hoard. From it an account can be signed out, suspended,
or erased, alone or together with everyone it let in.

Settings are listed in the [README](../README.md).

## Not built yet

- The server checking sites for updates by itself, and notifications.
- The browser script packaged as a browser extension.
- Reading statistics.
- Suggestions drawn from what other readers finished, and sharing between
  servers.
- Importing an existing reading history from a site.
