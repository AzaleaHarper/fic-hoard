# How Fic Hoard works

This describes the software as it is today. For what each release added, see
[CHANGELOG.md](../CHANGELOG.md).

## What it keeps to

1. **About fics, never the fics.** Fic Hoard stores what describes a
   fic: its title, authors, tags, counts and dates, the author's own
   summary, and a link to it. It never stores or sends fic text or author
   notes. The Android app shows a chapter on the phone that has just
   loaded it, and keeps none of it, unless the reader downloads the fic to
   read offline: then its chapters are kept on that phone alone, in the
   app's own folder, until they remove it, and are never sent anywhere.
2. **The site stays the home of the fic.** Every fic links back to where it
   was posted, and a chapter read in the Android app is loaded from there
   at that moment, by the reader's own device.
3. **Private by default.** A reader's hoard (the fics on their shelves), its ratings and notes, and everything
   said to steer suggestions are visible only to their owner.
4. **No scores on fics.** There are no public ratings or rankings, and
   nothing one reader says counts for or against a fic for anyone else.
5. **Self-hostable.** One container, one database file, no outside services.

## The parts

| Part | What it is |
|---|---|
| `packages/core` | Site adapters: for each supported site, how to recognise a fic's address and read a fic page or a listing page. Supported: Archive of Our Own (AO3), FanFiction.Net, and the story threads of SpaceBattles and Sufficient Velocity. |
| `packages/content` | The browser script. It runs on the fic sites, built as a userscript. |
| `apps/server` | The server: accounts, hoards, the catalogue, suggestions, and the HTTP API ([API.md](API.md)). It also serves the app to browsers. |
| `apps/app` | The app, written once (in Flutter) for Android and for the browser: every screen, and on a phone the reader for fic pages and "Share". |
| `apps/android` | The Android app before that one. Kept so that the tests can install the app over it, as the update its users will get. |
| `tests` | The app in a browser and on emulated phones, the browser script on sample fic pages and inside a real userscript manager, and the test environment they all start ([TESTING.md](TESTING.md)). |

A reader's collection is called their **hoard** everywhere a person sees it. The API, which was
named first, calls it the library.

Every client uses the same API. A "bridge" is any small program that reports
reading from somewhere else, such as an e-reader's sync data, through that
API, with a token made on the Account screen. A working example is in
[examples/kobo-bridge](../examples/kobo-bridge).

## How a fic gets in

- **By link:** pasted into the web app, or shared to it from a phone.
- **From the site:** the browser script adds "+ Hoard" beside each fic on a
  listing, and "Hoard it" on a fic page.
- **While reading the sites in the app:** on a phone, a site's pages opened
  in the app's reader are read as the browser script reads them: a list
  says how much of it is hoarded, and "Hoard all" hoards the rest.
- **By import:** Account › Import fics takes links pasted or in a file, or a
  Fic Hoard export; and links to the reader's own lists on Archive of Our
  Own (Marked for Later, History, Bookmarks), read a page at a time with
  "Hoard all". With "Every page after this one too" ticked where the
  shelf is chosen, the pages after it are gone through by themselves:
  each page's fics go on that shelf, and after five seconds the next page
  is gone to, until the list ends or the reader presses "Stop". Only a
  list a reader keeps there is gone through like this (their History,
  Marked for Later, bookmarks), never a fandom's list or a search, and
  only on to the next page of that same list. A page of it with no fic
  on it (bookmarks of series only) is passed over. Where the next page
  does not come (the site asks to wait, or to sign in again), it stops
  and says how far it came; and that the site says it is being asked too
  often, where that is what the site answered ("429 Too Many Requests"):
  known by the answer's number, not by what the page shows, as the
  phone's web view tells it to the app and the browser tells it to the
  browser script (Safari tells a page no such thing: there the script
  says only that the page did not come). It stops after a thousand pages
  in any case.
- **While searching from the app:** on a phone, Browse searches the sites
  with the catalogue, from the moment it is opened. Each site's own search
  page (newest update first; with nothing typed, Archive of Our Own's
  search for everything and FanFiction.Net's "Just In"; in another order,
  each site's own list in it, as its search or its story library can be
  asked; on FanFiction.Net, with a fandom chosen and nothing typed, the
  fandom's own page, found in the site's own lists of fandoms, a section
  such as Cartoons at a time) is loaded in a window of the phone's that
  is never shown, signed in as the reader's own window on that site is,
  and read by the same page script that reads the reader's pages.
  Nothing else asks the sites: the server never does. A fic a site lists
  is told to the server only when the reader hoards, steers or hides it.
  What FanFiction.Net's lists of fandoms say, and what a fandom's page
  there offers in its form, is told to the server as it is read, and
  kept there for every phone signed in to it, so that each is read on the
  site once (a section's list again after a week, for a fandom it does
  not have: the site adds fandoms). Nothing kept says who read it. Where
  the server cannot be asked, the phone reads the site all the same and
  remembers the pages it found. Browse's filters are asked of
  Archive of Our Own by its own search's names for them (fandom,
  characters, relationships, tags, length, complete). FanFiction.Net's
  search is asked for the words only; a fandom's own page there is asked
  for what its form takes (two genres, the ratings, a length, complete,
  and the fandom's own language and up to four of its characters, by the
  codes its form gives them, read from the fandom's page the first time
  any phone needs them). It is
  asked only for what leaves out no fic the phone would keep: not for its
  "Pairing" box, which leaves out a pairing of three. Whatever a site
  lists, the phone keeps to the filters itself, by the same rules the
  server uses on its catalogue.
  The reader's own fandoms, under the search box, set the fandom of the
  search.
- **From a bridge**, through the API.

A fic added by link is known only by its address until some client has
seen its page. Then its title, tags and counts appear.

## How progress is recorded

There is one way in: `POST /v1/progress`. It takes a chapter number, or a
fraction of the reader's own copy for clients (such as e-readers) that know
a percentage but not a chapter.

- Progress only moves forward, unless a re-read is asked for, so a device
  that syncs late cannot undo progress made elsewhere.
- The same report can be sent twice without harm.
- The browser script marks a chapter read once the end of the chapter has
  been on screen for a few seconds, for fics already in the hoard, and
  offers Undo. If the server cannot be told, the script says so and tries
  again by itself.
- "Continue at chapter 12" opens that chapter. FanFiction.Net numbers its
  chapters in their addresses. Archive of Our Own does not, so the link
  goes to the fic's chapter list with the chapter named in it, and the
  browser script or the Android app goes straight on to the chapter. In a
  browser without the script, the list is where the link ends.

## The browser script and the page it runs in

The script shares a page with the site's own scripts, and with whatever
advertising the site carries. So:

- It asks its userscript manager to keep it apart from the page's scripts.
- Its panel is closed to the page, and it acts only on a press made by the
  reader, never on one a script made up. The same goes for "+ Hoard" on a
  listing.
- What it writes beside the fics of a listing (the shelf a fic is on and
  the chapter reached, or "+ Hoard") is closed to the page too, each mark
  on its own. The page's scripts can see that a mark is there and how much
  room it takes, not what it says. A mark stands after the fic's title,
  never inside the title's link.
- The connection code is asked for in the browser's own box, not in a
  field in the page, where the page could read what is pasted.
- What a writer types into a fic (sites allow some HTML there) is never
  taken for part of the page: a list item dressed as "Next chapter", or a
  summary dressed as another fic's entry, is text.
- The box "Every page after this one too" is ticked only by the reader,
  like every press. While a list is gone through by itself, the script
  has to know on the next page that it was on its way there: it keeps
  the shelf chosen, that page's address and how many fics and pages so
  far with its userscript manager, where the page's scripts cannot
  reach, only from the moment one page is left until the next has come,
  and for two minutes at most. A page that comes later than that, or is
  not the one it was on its way to, is a page like any other.
- "Disconnect from Fic Hoard" in the manager's menu stops everything the
  script was doing on the page and removes its marks.

## Reading inside the Android app

A fic link in the app opens in the **reader view**: the chapter's text
alone, in colours and type the reader chooses. "Adjust text" sets them: colours
(matching the phone, Paper, Sepia, Dusk or Black), typeface, size, weight,
line spacing, margins, ragged or justified line ends, and whether text the
writer coloured keeps its colours. The choices are kept on the device.

What a writer did with their site's formatting is kept: bold, italic,
underlined and struck-through text, coloured and larger or smaller text,
centred and right-aligned lines, quotes, lists, tables, rules and pictures.
A chapter's summary and the author's notes sit folded beside the text they
belong to. Something embedded, such as a video, becomes a link to it. A
picture is told to a screen reader by what its writer said it is of; one
nobody described is told as a picture without a description, and one whose
writer gave it an empty description (an ornament) is not told at all,
unless it is a link. A site's own decoration of a fic (an AO3 work skin) is
not carried over; "View site page" shows the chapter as the site draws it.

At the foot of a chapter is the way to the next one. Nothing else is on the
screen while reading, not even the phone's own bars (a swipe in from the
edge brings them back for a moment; the first time, Android itself says
so, once). Touching the page brings a menu down
over it: whether the fic is hoarded and where the reader is in it, "Hoard
it", the chapter just marked read with Undo, "Adjust text", "View site
page", and the way out. The first chapter read on a phone says so, once.
A line that asks something of the reader comes by itself, once in each
chapter: that the fic is not hoarded ("Hoard it"), that nobody is signed
in, that they were taken back to where they stopped ("Start chapter
again"). It goes when they read on. A chapter that has not come after
eight seconds says so ("Still waiting for the site's page."); the menu and
"View site page" are there all the while. An address that is not a fic's
(a search, a writer's page) is shown as the site's page at once.

Where the text comes from: the phone loads the fic's own page from its own
site, as a browser would, and keeps it behind the reader view. A small
script that only looks reads the chapter out of that page and strips it to
formatting: no scripts, style sheets, forms or frames, and only a short
list of styles. The reader view is drawn by the app itself, not by a
browser: nothing in it can run, and it loads pictures and nothing else.
The typefaces it offers are carried in the app. The text goes from the site's page to the
screen. It is not kept on the device (unless the reader downloads the fic:
see Offline reading, below), and it is never sent to a server, Fic
Hoard's included.

The site's page is shown instead whenever it is not a chapter: a listing
(with the same marks as the browser script draws), a sign-in, or something
the site asks first. Once a chapter is on it, the reader view returns. Over
the site's page, along the top, are "Go back", "Use reader view" and "Open
in browser"; the line about the fic is under them, and the menu holds the
rest.

The site's page belongs to the site, and the site's scripts run in it, so
it is given nothing worth taking. It gets no server address and no sign-in,
and it has no way to call the app. The app asks the page what it shows and
sends every report to the reader's server itself. Signing in to a fic site
happens on that site's own page; Fic Hoard never sees it.

The marks on a listing are the one thing the app draws into the site's
page. They are closed to the page as the browser script's are. Here,
though, the app's script runs as part of the page and not apart from it,
so a site that set out to read its marks could: which of the listed fics
are in the hoard, on which shelf, and the chapter reached.

The page's answers could have been written by those scripts, so the app
believes them only so far. Which site and which fic a page is about is
taken from its address, and an answer naming another fic is dropped. A
"+ Hoard" counts only when the screen was really touched. The reader view
can neither run a script nor send a form, whatever the text handed to it
holds. The app's place in a chapter survives the system putting the app
away while it is out of sight.

Whether a list is one the app goes through by itself ("Every page after
this one too") is taken from the page's address as well, never from what
the page says of itself: a list a reader keeps on Archive of Our Own,
and on to the next page of the same list only. Five seconds pass on each
page before the next is asked for, and no page is asked sooner after
another page of that site than Browse or a download would ask it; a
site that says it is being asked too often is left alone, and the line
says so. Nothing is made of a page before it has finished loading. It
stops when the reader presses "Stop", goes somewhere themselves or
closes the reader, and when the next page has not come after two
minutes.

### Offline reading

A fic can be downloaded to the phone, to read where there is no
connection: from **More** on its card, or by keeping the whole Reading
shelf downloaded (Account; on Wi-Fi only, unless mobile data is allowed there
too; new chapters as they come).
A download reads the fic's chapters from its site one page at a time,
out of sight, as Browse reads the sites, with a pause between pages. The
pages asked of one site out of sight are kept apart whoever asks for
them, Browse or a download: a second at least since the last page before
a list is asked for, three before a chapter, and three between one fic
and the next. A site that answers that it is being asked too often
("429 Too Many Requests", which is how Archive of Our Own says it) is
left alone for five minutes, the time that site's published settings
count over: nothing is asked of it out of sight meanwhile, by Browse or
by a download. Browse says so on that site's line, with the button to ask
again; a download says so and waits, with the fics of that site behind
it, and goes on by itself, while fics of other sites are downloaded. The
answer is known by its number, as the phone's web view tells it, not by
what the page shows. A download
keeps each chapter as the page script told it: the same stripped text
the reader view draws, never the site's page itself. Only this fic's
chapters, in order, are kept; anything else stops the download (a
sign-in or an age question is said, to answer once in the reader). A fic
on the shelf kept downloaded whose site shows fewer chapters than are
said to be posted (its page some minutes behind the site, or a count
that is not right) is not read again at every look: an hour later, six
hours after that, then once a day, until another number is said. **Check
for new chapters** reads it at once.

The chapters are kept in the app's own folder, which nothing else on the
phone can read, and are never sent to any server. A download is removed
from More, and every download goes when the reader signs out. **Check for
new chapters**, beside it, reads the fic again from where the download
ends; when nothing new has been posted it says so, with the time it
looked ("Checked at 14:05: no new chapters.").

Opened with no connection, a downloaded fic is read from the phone, in
the reader view only. The page that says the server does not answer
lists the downloaded fics. What is read there (chapters reached, the
place inside one) is kept on the phone with what the hoard last said of
the fic, and told the server when it next answers, with the time it
happened: the server keeps the newer, so nothing read elsewhere since is
undone. A download can be saved as an EPUB file (More, **Export as
EPUB**), written from the kept chapters; its pictures are their
descriptions. The file says what language the fic is written in, where
its site said when it was downloaded (an e-reader breaks lines and looks
words up by it), and English otherwise.

Signing out takes the downloads off the phone, and with them any reading
the server has not heard of: where there is something to lose, the app
asks first and says what. A sign-in the server ended (from somewhere
else, or because it was unused for 90 days) is another matter: the reader
did not choose to leave. The downloads still go, but what was read and
not yet told stays on the phone (which fic, which chapter, when), the way
in says so, and it is told the server when the same reader signs in
again. Someone else who signs in on that phone first is not told it: it
is let go.

## How it learns about new chapters

The server keeps one **catalogue** entry per fic, shared by everyone on
that server. Clients tell it what they see: the browser script reports the
details of every fic on the pages its reader opens, and bridges can do the
same. The newest report wins. A report whose own "updated" date is older
than the one already held is ignored, because sites serve cached pages.

When the catalogue learns a fic has more chapters, or has been completed,
everyone with it on a shelf sees that under "New since you last looked".

**The server does not visit fic sites by itself.** A fic nobody's client
has looked at since it updated will not show the update yet. A phone can
look, for its reader:

### A phone checking its reader's fics

In the Android app a reader can have the phone check their fics (Account,
"Check my fics for new chapters"). It is off until they turn it on, and the
choice is that phone's alone. Android then starts a check up to twice a day,
at a moment it chooses, with nothing on the screen; while the app is open,
the app makes the check itself, so that two of them never ask one site at
once. A check

1. asks the server for the hoard;
2. reads the page of each fic that is due, out of sight, one at a time, at
   least three seconds after the last page asked of its site. Due is an unfinished
   fic on Reading or To read that neither the server nor this phone has
   had news of for about a day; for one last updated over six months ago,
   about a week;
3. tells the server what each page says, as when a fic is opened;
4. asks for the hoard again, and shows one notification with what is new
   in it and this phone has not told yet, whoever found it. What Home has
   shown counts as told.

What is new is worked out from the server's hoard and what the phone has
told, never from what one check read, so a check cut off half-way (the
connection gone, Android taking the time back) loses no news and says none
twice. It is made again later, and asks for no page it already has.

A site that answers that it is asked too often is not asked for any other
fic, by a check, for twelve hours, or for as long as it says, where that is
longer (a day at most for the rest of the app). A question only the reader
can answer (a sign-in, whether they are a person) is never worked round: the
Account screen says which site asks, and opens it. A fic whose page is gone
is counted there, and is no news.

It uses Wi-Fi only, unless mobile data is allowed. The notification names
six fics at most, and Android shows none of it on a locked phone. The phone
keeps what it has told and when it asked for each page; that goes when the
reader signs out.

## Suggestions

Suggestions are fics in the catalogue that a reader does not have, chosen
by what they share with that reader's shelves: pairing, fandom, author and
tags, with rare tags counting for more than common ones.

How much each fic on a reader's shelves counts, strongest first:

1. what they said: "more like this" or "less like this", optionally for only
   its pairing, tropes, fandom, author or length; "do not learn from this
   one" leaves a fic out altogether;
2. their private rating;
3. their shelves: finished, reading, waiting, to read, dropped.

A fic is suggested only if it shares a fandom, pairing or author, or two
tags, or matches something asked for outright. Fics carrying a tag on the
reader's never-suggest list, and fics marked "not interested", are never
suggested.


## One name for one thing

Sites write the same fandom, character and pairing differently: "Harry
Potter - J. K. Rowling" on one, "Harry Potter" on another; "オーバーロード |
Overlord" on one, "Overlord/オーバーロード" on another; "Hermione
Granger/Draco Malfoy" on one, "Draco M., Hermione G." on another. Beside
each tag as its site wrote it, the server keeps a **key** that comes out the
same for both (the rules are in `packages/core/src/names.ts`). Search, the
fandom filter and suggestions compare keys; what is shown is always the
site's own wording.

So one search covers every site: words are looked for in titles, tags,
authors and summaries, and a word can be aimed (`pairing:hermione/draco`,
`character:"luz noceda"`, `fandom:"owl house"`, `-tag:angst`, `words>50k`,
`complete:yes`, `site:ao3`, `rating:teen`). An aimed word matches whole
words of a name: `character:eda` finds Eda Clawthorne, not Luz Noceda. A
rating is one thing on every site ("Teen And Up Audiences" on Archive of
Our Own is "T" on FanFiction.Net), and so is a language. The full list is
in [API.md](API.md). Browse's **Filters** form writes these same words.

The rules are simple on purpose. They do not know nicknames, ship names
("Dramione") or translated titles, and they do not yet notice the same fic
posted on two sites.

## What is stored about a person

- A username and a one-way hash of the password. An email address only if
  one is given. When the account was made, and a setting for taking part in
  shared suggestions (not yet used; always off).
- For each fic on their shelves: the shelf, the chapter reached, the dates
  it was added, started and finished, and their rating and note.
- Where they stopped inside a chapter they have not finished: the chapter's
  number and how far through it, as a fraction. It is replaced each time
  and removed once the chapter is read.
- A reading log: when their position moved, and which client reported it.
  "Your reading" in the app is counted from it, on their device; nothing
  more is kept for that.
- What they have said to steer suggestions, and their never-suggest tags.
- Their sign-ins and device tokens: each one's name, when it was made and
  when it was last used. A sign-in unused for 90 days is removed.
- The places they signed in from, each as a scrambled note and the time of
  the last sign-in there, for 30 days after it. A note is made from the
  network address a sign-in came from (or the account was made from),
  scrambled as a password is, with a value only this server has, and it is
  a different note for each person. It answers one question, whether a
  later sign-in comes from the same address, and is used for nothing else:
  when someone has used up a name's tries with wrong passwords, its owner
  still gets in from the places they use. The address itself is not kept.
- Who invited them, and whether the account is suspended.

Never stored on the server: fic text (a fic downloaded for offline
reading is kept on the reader's phone alone), passwords or cookies for
any fic site, or what
they browse outside the pages of supported fic sites. Fic Hoard uses a
network address to limit sign-in attempts and keeps none as it is, only
the scrambled notes above. A note cannot be turned back into its address,
but there are only so many addresses: whoever held the database could try
them one after another, which is why a note is as slow to make as a
password's and is kept for 30 days only. The web server in front of Fic
Hoard may keep its own logs, which is up to whoever runs it.

A reader can download everything held about them and delete their account.
Deleting removes all of the above. Catalogue entries are about fics, not
people, and stay.

When a new release changes how the database is laid out, the server first
keeps a copy of it as it was, next to it, for whoever runs the server to go
back to the release before (README, "Upgrading and going back"). A copy is
removed after 30 days, and every copy when an account is deleted.

On a server with only a few readers, the catalogue can give a reader away.
The fics they open with the app or the browser script, and those they add
by link, go into it whether they hoard them or not, and Discover can show
them to the others, who may guess whose they were. They stay after the
account is deleted. Browse also tells the server which characters and
languages a FanFiction.Net fandom's page offers when it reads that page,
so the others may guess who browsed which fandom there. The privacy page
in the app says so.

## Running a server

Sign-up can be open, by invite (the default), or closed. The usernames listed as running
the server can invite without limit and have a **People** screen showing,
for each account, when it joined and was last active and who invited it.
It never shows anyone's hoard. From it an account can be signed out, suspended,
or erased, alone or together with everyone it let in.

A sign-in that is not used for 90 days ends by itself, and is then removed
(not counted as a place still signed in). A password can be changed on the
Account screen, which signs every other browser out. A device token (for the
browser script or a bridge) reaches the hoard and nothing else: it cannot
change the account, export it, read its email address, make tokens or
invites, or use the People screen. Sign-in tries are limited per address
and per username; an IPv6 address is counted by its /64. Passwords are
hashed with scrypt at an OWASP-recommended cost, off the thread that answers
requests; a hash made at an older cost is redone when its password is next
given.

The app offers a username and a password to whatever fills in forms on the
device (a phone's password manager, a browser), and nothing else: a search,
a note, a link or an invite code is not handed to it. Once a password has
been changed it is told so, and can offer to keep the new one.

Settings are listed in the [README](../README.md). What is tested, and how,
is in [TESTING.md](TESTING.md).

## Not built yet

- The server checking sites for updates by itself. (A phone can: see above.)
- The browser script packaged as a browser extension.
- Suggestions drawn from what other readers finished, and sharing between
  servers.
- Reading positions taken over from a site's own history: "Hoard all" on
  a history page brings the fics onto a shelf, not how far each was read.
