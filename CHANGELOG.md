# Changelog

## 0.25.1

Three small things: a question on Home answered for one fic at a time, a
switch that says what it is for, and a keyboard that keeps its place. The
server's database stays as it is.

- **Don't ask about this one.** On Home, under "Just finished: want more
  like it?", each fic can be left unasked by itself, beside "More like this"
  and "Less like this". "Don't ask about these" answers for all of them, and
  is there when there is more than one.
- **New chapters over mobile data.** In the Android app, the second switch
  under "New chapters" in Account now reads "Check for new chapters over
  mobile data". It said "updates" for the same thing. What it does has not
  changed.
- **Going back with the keyboard.** In a browser at a phone's width, going on
  from a place in the bar with Tab and straight back to it could leave the
  keyboard on nothing. It stays on the place now.

## 0.25.0

Your phone can look for new chapters by itself, and your reading is there in
numbers. The checks for new chapters are off until you turn them on. The
server's database stays as it is. Update the server first: "Your reading, in
numbers" needs the server of this release.

- **Your reading, in numbers.** On Account, "See your reading in numbers":
  fics finished and chapters read, by month, fandom, pairing and tag, and
  the words of the fics you finished. It counts only what your server has
  written down since your account was made, says what that leaves out, and
  nobody else can see it.
- **New chapters, told by your phone.** In the Android app, Account has
  "Check my fics for new chapters", off until you turn it on. Your phone
  then looks at the page of each unfinished fic on Reading and To read
  about once a day (once a week for one with nothing new in six months),
  with the app closed, and tells you of all the news in one notification.
  Press it, and those fics are first in your hoard. It uses Wi-Fi only,
  unless you allow mobile data, and is not shown on a locked phone. The
  privacy page says what your phone asks and what your server learns.
  For this the app asks two more things of Android: to show notifications
  (from Android 13 on, your phone asks you when you turn the checks on), and
  to go on checking after the phone was restarted.
- **Offline reading over mobile data.** "Keep my Reading shelf downloaded"
  can now use mobile data too, if you allow it in Account.
- **A site that says how long to wait** is left alone for that long, by
  whatever in the app reads it out of sight. Until now it was five minutes.

## 0.24.0

Series, a way to a fic's kudos button, and an app that keeps still while you
read down it. The server's database stays as it is. Update the server first:
until then the app works, but of a next part you do not have it can only
show the way to the series' page.

- **Series.** A fic that is part of a series on Archive of Our Own says so
  on its card: "Part 2 of …" opens the series' page, where "Hoard all" works
  as on any list. When you finish a part, Home offers the next one: to start
  if you have it, to hoard if your server has seen it, or the way to the
  series' page if it has not.
- **A series' page is read right.** Its fics' tags were taken for more
  series.
- **Thank the writer.** A fic you have finished, on your e-reader too,
  offers "Leave kudos on its site": on Home, under More on its card, and at
  the end of a whole fic in the reader. It opens the fic's page on Archive
  of Our Own at the kudos button, for you to press; the app never presses
  it, and does not know whether you did.
- **Home keeps still while you read down it.** News that comes in meanwhile
  moves no card: a line over the lists says "News of 1 fic:", with "Show".
  "Mark all as seen" marks what Home shows, not news that still waits.
- **A phone on its side** has the four places in the bar along the top, and
  the rest of the height for the screen.
- **The reader starts a chapter below its line** ("Unhoarded: this fic is
  not in your hoard."), which lay over the fic's title. With a keyboard, Tab
  goes from link to link of the chapter and Enter opens one.
- **Typing.** "Hoard a fic" and "Delete my account" open with the cursor in
  their box. The first match under the Fandom box is lit when typing on a
  phone too: it is the one the Search key takes. A box being typed in has
  one sign of it, its green edge, and no ring inside that.
- With a keyboard, a notice along the bottom no longer lies over what the
  keyboard is on. The ring round a green button shows on the light page: it
  was white there.
- In a wide window with very large print, the bar along the top no longer
  runs off the screen.
- A chapter made of tens of thousands of small pieces side by side opens at
  once in the reader. It could keep the app busy for a minute.

## 0.23.0

Nine small things in how the app looks and answers, the empty lines a writer
left in the reader view, and an Android app less than half the size to
download. The server's database stays as it is.

- **Discover: "Hoard it" has one place.** On every card it is under what the
  card says of the fic, the first of its buttons; it no longer stands beside
  a short title and under a long one. The square of a fic still being
  written says WIP: three dots in a square looked like a menu's button.
- **"Adjust text" leaves the chapter in view.** The panel takes two fifths
  of the screen, not over half (what does not fit is scrolled to). Each
  choice of colours shows them, and the one chosen of every setting has a
  check mark before its name.
- **Small things, alike everywhere.** The lines that open a part of a screen
  ("Filters", "Show search tips", "Filter and sort") are written alike. An
  empty Browse or For you offers what to do next ("Clear search and
  filters", "Go to Browse", "Hoard a fic"). On People, "Suspended" is no
  longer in the green of news, and a refusal no longer offers "Try again".
  In the reader, the end of a chapter gives the same total as the menu's
  line (how many chapters are out), and with nobody signed in the button
  under "Sign in to Fic Hoard…" says "Sign in".
- **The reader view keeps the empty lines and the set-in lines a writer
  left.** An empty line between two scenes, and a line set in from the
  edge, are in the chapter as its writer made them, as on the site's
  page. Until now the app's reader view dropped the empty line and
  started the set-in line at the edge. A fic with an empty line after
  every paragraph has them in the reader view too.
- **The Android app is less than half the size to download.** A release
  has one file for each kind of processor a phone can have, where it had
  one file with the code of all three:
  `fic-hoard-<version>-arm64-v8a.apk` for nearly every phone,
  `-armeabi-v7a.apk` for an older, 32-bit one, `-x86_64.apk` for an
  emulator or a PC. Obtainium takes the one for your phone by itself, and
  the app on your phone updates as before.

## 0.22.0

The hoard's cards are compact, about four to a phone's screen, and whoever
knows a username can no longer keep its owner out by guessing.

- **Compact cards in the hoard.** About four fics fit on a phone's screen
  where two and a half did. A card has the fic's title, who wrote it and
  its fandoms on one line, its shelf, how it stands, how far you are and
  the button to read on. The summary and the tags are under More, the
  summary first. Home shows the same card; Discover's cards keep the
  summary and the tags, where they help to choose.
- **A fic that arrives while you are part-way down your hoard waits.**
  Hoarded on another device, it used to push every card down one place.
  Now the list stays as it is, and a line at the top says "1 new fic:"
  with "Show", which brings it in. At the top of the list it is simply
  there, as before.
- **Browse: one line for the sites.** After a search of the sites, one
  line says how many fics came and how many sites had trouble or were not
  asked ("120 fics · 3 sites had trouble"). Press it for each site's own
  line and its buttons, which stood over every list before.
- **Wrong passwords under your name do not keep you out.** A name has a
  number of sign-in tries, whoever makes them, so that a password cannot be
  guessed from many addresses at once. Anyone who knew a username could use
  them up with wrong passwords, again and again, and its owner could not
  sign in on a new device for as long as that went on. Now a try from a
  place the owner signed in from in the last 30 days is still looked at
  when the name's tries are used up. From anywhere else it is refused as
  before, and what one address may try at one name is as it was.
- **Privacy.** For that, the server keeps a scrambled note of the network
  address a sign-in came from, for 30 days: not the address, and a
  different note for each person. The privacy page says so, in place of
  "does not store it", and "Download my data" lists when each place was
  last signed in from. The notes go with the account when it is deleted.
- **Database:** layout 9, the places a person signed in from, made on the
  server's first start, after a copy of the database as it was has been
  kept next to it. 0.21.1 cannot open it after that: to go back, put the
  copy in the database's place and start 0.21.1 (README, "Upgrading and
  going back").

## 0.21.1

The days Sufficient Velocity gives a story, and a server that keeps its
database as it was before a release changes it.

- **Sufficient Velocity's days.** The day a story began and the day it was
  last updated are read on Sufficient Velocity, in its story library and on
  its threads. Neither was: that forum writes each moment another way than
  SpaceBattles does, and only SpaceBattles' way was asked for. In the app
  and in the browser script.
- **A copy before the database changes.** When a release changes how the
  database is laid out, the server first keeps a copy of it as it was,
  next to it: the newest copy of each layout, for 30 days, and every copy
  is removed when an account is deleted, since the account would otherwise
  live on in it. If it cannot keep a copy, it changes nothing and stops,
  saying why. This release leaves the database as it is: the first copy is
  kept by the next release that changes it. The README says how to upgrade
  and how to go back ("Upgrading and going back").
- **What a release does to the database is in its notes**, in a line that
  starts "Database:". A release with no such line, as this one, leaves the
  database as it is: to go back from it, start the release before.
- **The server's image.** The images it is built on are named as their
  tags are today: Node 22.24.0 as before, now on Alpine 3.25.1.

## 0.21.0

A search of FanFiction.Net that found nothing, and fandoms kept on the
server for every device.

- **FanFiction.Net searched with its own filters.** With a fandom chosen,
  Browse asks the fandom's page for what its form takes: two genres, a
  language, the ratings, a length, complete, and up to four characters,
  those of a pairing too. It was asked only for its newest fics, and the
  app kept to the filters itself: a search for a pairing found only what
  was among the newest 25, and could find none. The app still keeps to
  every filter itself.
- **Fandoms known once, for every device.** Where FanFiction.Net lists
  each fandom, and the characters and languages each fandom's page offers,
  are kept on the server: read on the site once by any device signed in
  to it, for every fandom (a phone kept twenty, each for itself). With no
  server to ask, or one older than the app, a phone reads the site as
  before.
- **Fandom names.** A fandom FanFiction.Net names with its title in
  another alphabet too ("Overlord/オーバーロード") is one fandom with the
  same one elsewhere, and a name with a quote in it is read as the site
  means it. On FanFiction.Net's full site, a fandom's page gives each fic's
  fandom: a fandom filter left none of them.
- **Privacy.** The privacy page says that on a server with few readers,
  the others may guess which FanFiction.Net fandoms you browsed.
- **Safer.** A list of fandoms read from a site is taken only at addresses
  on that site a reader would open.
- **Database:** layout 8, the fandoms, made on the server's first start.
  0.20.0 cannot open it after that: to go back, keep a copy of the database
  from before.

## 0.20.0

What was asked for on 10 December, a whole list brought in from Archive of
Our Own by itself, and a pass over the app for keyboards and screen readers.

- **Saved searches.** "Save this search" under Browse's box keeps what it
  asks for (its words, its filters, its order and, on a phone that searches
  the sites, where it looks) under a name. They are kept with your account:
  every device you sign in on has them. One press searches it again; the
  one Browse is showing is marked as chosen.
- **What is chosen stands out.** A chosen chip or button is drawn in the
  theme's own green, in light and in dark, so it is plain which one is
  picked.
- **A whole list from Archive of Our Own.** Where Import asks for a shelf, a
  box to tick, "Every page after this one too", goes on through a History,
  Marked for Later or bookmarks page by page by itself, until the list ends
  or Stop is pressed. In the app's reader and in the browser script.
- **"Asked too often".** A site that answers that it is being asked too
  often (429) is left alone for five minutes by Browse and by downloads, and
  the browser script says so instead of "open it again".
- **Downloads.** A fic its site shows fewer chapters of than are said to be
  posted is no longer read again at every look: an hour later, six hours
  later, then daily. A forum's next chapter on a page that is not a
  chapter's is asked for again. Chapters read offline outlive a sign-in the
  server ended, and are told once their reader signs in again.
- **Browse's search in the address.** In a browser, reloading, a bookmark
  or a shared link comes back to the same search.
- **Languages.** A fic in another language is told to a screen reader as
  written in it, and its EPUB says its language: every written language
  Archive of Our Own lists is known by its own name.
- **Keyboard and screen reader.** Tab goes through one card before the
  next and comes round on every screen; buttons on a card are named for
  their fic; what a screen reader is told follows what is drawn; dialogs
  have names; what the squares at a fic's head mean is said under More, and
  the squares grow with the print.
- **Safer.** The web app keeps another site's window from holding on to it,
  and asks a browser for nothing it never uses; what a build fetches is held
  to what it was when written down.
- **Database:** layout 7, saved searches, made on the server's first start.
  0.19.0 cannot open it after that: to go back, keep a copy of the database
  from before.

## 0.19.0

From a pass over the app on a real phone, and the rest of what the full
review found.

- **The reader no longer sits on "Loading…".** A chapter that has not come
  after eight seconds says "Still waiting for the site's page.", and an
  address that is not a fic's (a search, a writer's page) opens as the
  site's page at once.
- **"Check for new chapters" answers.** With nothing new it says
  "Checked at 14:05: no new chapters." instead of nothing.
- **FanFiction.Net on a phone.** A list of more than one fandom's fics
  (a search, Just In) is read with each fic's own fandom, rating and
  language: those lists name the fandom first, which was taken for the
  rating.
- **Gentler on the sites.** The pages the app reads out of sight are kept
  apart on each site, whoever asks: Browse's searches and downloads share
  one pace, and a download pauses between one fic and the next.
- **Signing in.** A box left empty says so under that box, and the
  keyboard goes to it. Each of the first screens has its own title in the
  browser's tab ("Sign in · Fic Hoard").
- **For a screen reader.** Buttons that repeat down a list are named for
  their fic ("Hoard it: The Long Way Round"); more of a list arriving is
  said ("20 more fics."). What comes up over something pointed at stays
  while the pointer is on it.
- **The browser script.** What a mark on a listing says (your shelf, the
  chapter you reached) is closed to the page, as the panel is: the site's
  scripts and its advertisers' cannot read it. A mark stands after a
  fic's title, never inside the title's link, and "+ Hoard" is named for
  its fic. The panel takes at most two fifths of a short window.
- **Named as they are.** Help lines name every site the app reads, the
  forums included, from the one list of them.
- **Sturdier.** A refusal that arrives late for a sign-in already ended no
  longer signs out the reader who has just signed in again. Words typed
  into Browse a moment before a filter is chosen are searched for with
  it. A long screen keeps each of its rows when the rows above change. A
  download with a character an EPUB may not hold still exports. A setting
  that cannot be saved no longer stops the ones after it. A writer named
  again without their page keeps the page.
- **The server's limits are written down.** A request body over 256 KB is
  refused and a list is 50 at most; `docs/API.md` says both.
- **Kobo bridge (example).** Titles and names with `&` in them arrive as
  written, a field too long for the server is cut to fit, and one refused
  detail no longer holds back a fic's progress.

## 0.18.0

From a full review of the app, server and tests, with the choices it left
open settled.

- **A compact card.** A fic's card in your hoard holds what it is (title,
  writer, fandoms, the start of its summary and one line of its tags),
  where you are in it, and one button to read it: about three to a phone
  screen. Everything else is under one **More** row: marking a chapter
  read, More/Less like this, shelf, chapter, rating, note, download and
  unhoard. Under **All**, each card says its shelf. On Home, **Just
  finished** keeps More/Less like this on the card, since it asks about
  them.
- **Wide windows.** From 1000 wide, cards are two to a row (hoard, Home,
  Discover). Boxes to type in and what sections say are no wider than is
  good to read, and the reader view keeps lines to about 66 letters.
- **Browse.** Your fandoms are one line of small chips that scrolls
  sideways, and **Sort by** sits beside how many were found, just above
  the list.
- **Only the squares a site gives.** A rating, category or warnings a site
  does not give no longer shows as a blank grey square.
- **Changing your password asks about device tokens.** "Also withdraw
  device tokens" is ticked to start with: a token made by someone who had
  your password would otherwise outlive it. Untick it to keep a bridge
  working. (API: `withdrawTokens`.)
- **Privacy, plainly.** The privacy page says that on a server with few
  readers the shared catalogue can give you away: the fics you open or add
  by link go into it, Discover can show them to the others, and they stay
  after your account is deleted. It also lists sign-ins and how far into a
  chapter you are.
- **A new server takes accounts by invite** unless `SIGNUP` says `open` or
  `closed`. The README says how to make the first invite.
- **Sturdier.** Downloads go whenever their reader is signed out; reading
  done offline is told as of when it was read and never re-hoards a fic; a
  fic unhoarded while the hoard was being fetched stays gone; a Wi-Fi
  behind its sign-in page is not taken for online (Android); a value from
  a newer server no longer stops the app. The server keeps device tokens
  out of the export, removes sign-ins unused for 90 days, limits each
  account's writes and costly searches, hashes passwords at today's cost
  off the main thread, and a catalogue report with no date cannot move a
  dated fic on.
- **Easier to use with a keyboard or screen reader.** No Tab trap in the
  filter string, names on the filter boxes, a focus ring that shows on any
  ground, the keyboard kept in place when what it was on goes, errors
  said beside the box they are about, and a red button when asked before
  something is lost.

## 0.17.0

- **Sort Browse by kudos and favs, and more.** Sort by now also has
  **Newest posted**, **Most liked (kudos, favs)**, **Most followed
  (bookmarks, follows)**, **Most commented (comments, reviews)** and **Most
  read (hits, views)**, in the app and in a browser. In the app every site
  ticked is asked for the order, and the one list is in it; a site that
  cannot sort that way says why (FanFiction.Net's search sorts by date
  only) instead of holding the list back. Each card now shows how many
  readers liked the fic, by its site's own word ("Kudos: 1,204",
  "Favs: 310"), and its details list every count the site shows.
- **FanFiction.Net fills in for a fandom (Android).** With a fandom chosen
  and nothing typed, Browse reads that fandom's own page on FanFiction.Net,
  in the order chosen, all ratings included. The app finds the page in the
  site's own lists of fandoms the first time ("The Owl House (Cartoon)" is
  FanFiction.Net's "Owl House" under Cartoons) and remembers it on the
  phone.

## 0.16.1

- **Browse looks everywhere from the start (Android).** Opened with
  nothing typed, Browse lists the newest updates from every place ticked
  under **Search in** (your server, Archive of Our Own, FanFiction.Net's
  "Just In", and the forums where ticked), in one list headed **Newest
  updates**. Before, it showed only what your server had already seen
  until words were typed. A fandom chosen with nothing typed is looked
  for everywhere too. (In a browser, Browse is still your server's
  alone: the server never asks the sites.)

## 0.16.0

- **Offline reading (Android).** Download a fic from **Manage** on its
  card, and read it where there is no connection: opened with none, it
  opens from the phone, where you are in it. Or keep your whole Reading
  shelf downloaded (Account > Offline reading: on Wi-Fi, new chapters as
  they come). What you read offline is told your server when it answers
  again, and never undoes a place reached elsewhere since. When the
  server does not answer, its page lists your downloads. **Export as
  EPUB** saves a download as a file for another reader or an e-reader.
  The text is kept on your phone alone, never sent to the server, and
  goes when you remove the download or sign out.
- **SpaceBattles and Sufficient Velocity.** A story thread on either forum
  is a fic: hoard it, read it in the app, and have your place kept, as on
  Archive of Our Own and FanFiction.Net. Its chapters are the posts its
  writer threadmarked, read one at a time from the forum's reader pages;
  the next chapter on the same page opens without loading anything. A
  thread's link can be opened with the app, and the browser script runs
  on both forums.
- Browse can search them too: tick **SB** or **SV** under **Search in**.
  Browse reads each forum's story library (by fandom, where one is
  chosen) and keeps it to the words typed, because a guest's search there
  is of every thread, stories or not. They start unticked: each place
  ticked is a page read out of sight at every search.
- **Browse is one search.** It searches every place ticked under
  **Search in** (a row of small chips: Your server, AO3, FFN, SB, SV) and
  lists what they found together. The separate "Search AO3" / "Search
  FFN" buttons are gone. **Your fandoms** (from every site, most kept
  first) now set the fandom of that one search instead of opening a site.
- A forum's card says only what the forum does: no rating squares, its
  words and threadmarks, the day of its newest threadmark (not of the
  latest reply), and no "In progress", which the forums' lists do not
  say.
- The reader: going on to a chapter on the same page of a forum (where
  only the "#" of the address changes and nothing loads) now shows that
  chapter.
- Kobo bridge: where you are inside a chapter is sent as well as how far
  through the book, so the app opens the chapter where the Kobo left it.
- Server: a report that says nothing of how many chapters there are to be
  (a forum's later reader pages and its lists) no longer makes a finished
  fic unfinished.

## 0.15.0

- **Browse the sites from the app.** Discover › Browse now has **On the
  sites**: "Search Archive of Our Own" and "Search FanFiction.Net" with the
  words you typed, and your own fandoms on Archive of Our Own, newest fics
  first. In the app on a phone they open in the reader: what you have is
  marked, and the rest is hoarded at once. In a browser they open in a tab
  of their own, where the browser script does the same.
- **Fics look as their sites list them.** Each card starts with the
  squares Archive of Our Own's listings start with (rating, category,
  warnings, complete; drawn by the app), or FanFiction.Net's rating
  letter. Tags come in the site's order, warnings first, and by the
  site's names (Archive Warnings, Relationships, Additional Tags; Genres
  on FanFiction.Net), and chapters are counted the site's way
  ("Chapters: 9/?").
- **Search the sites with your server.** In the app on a phone, Browse
  has **Search in**: Your server, Archive of Our Own and FanFiction.Net,
  ticked as you choose and remembered. What you type is searched in every
  place ticked, and what they find is one list, newest update first, each
  fic saying its site. A line for each place says how far it got; a site
  that lists nothing offers its own search page, one that does not answer
  can be asked again, and "Show more" fetches what comes next. The phone
  reads the sites' search pages itself, out of sight, signed in as you are
  in the reader; the server never asks the sites for anything.
- The "Search FanFiction.Net" button now asks for stories, as the site's
  own search form does.
- **Filters.** Browse has a fold-out **Filters** form: rating, genres,
  fandom, then that fandom's characters and relationships, tags to
  include or leave out, categories, warnings to leave out, length,
  complete only and language. What is chosen is written as search words
  on the **Filter string** line at the top, which can be typed into too:
  typing there ticks the form, and words the form has no place for are
  kept. As you type in it, it offers what can come next, as a site's
  search box does: the keys (`fandom:`, `rating:`, …), then their values,
  fandoms and the fandom's characters and pairings among them. The
  fandom is now a box that offers your own fandoms, then any fandom as
  you type, instead of a list of every one; characters,
  relationships and tags are offered as you type, most fics first. The
  filters apply to the sites' fics in the list as well as the server's.
- A rating means the same on both sites (`rating:teen` finds "Teen And Up
  Audiences" and "T"); several can be asked for at once
  (`rating:teen,mature`), and so can a language (`language:spanish`).
- Aimed words match whole words of a name: `character:eda` no longer finds
  Luz Noceda.
- Server: `GET /v1/discover/names` offers the catalogue's characters,
  relationships, tags, categories and warnings, in a fandom or all of
  them. Categories and warnings are now kept as tags too: the server
  re-reads its catalogue's names once, on its first start after the
  update.

## 0.14.0

- **One app, rebuilt.** The Android app and the web app are now one app,
  written once and the same on a phone and in a browser. It installs over the Android app before it as an update: the
  server, your sign-in, how your reader view was set and your sign-ins on
  the fic sites all stay. Nothing was dropped on the way; what follows is
  what is new or different.
- **Reading.** The chapter is drawn by the app itself: tables, typed text,
  coloured and sized text, small words over a word and pictures (SVG ones
  too) as the writer had them. While a chapter is all there is, the
  phone's own bars are put away; touching the page brings the menu, and
  the first chapter you read says so once. Over a site's own page, "Go
  back", "Use reader view" and "Open in browser" are along the top.
- **Typefaces.** The reader view carries its own: Atkinson Hyperlegible
  Next (the default), Literata, OpenDyslexic and more, with their
  licences under Account.
- **Coming back.** If the phone ends the app while you are away from it,
  you come back to the chapter you were in, where you were in it, also
  when your server does not answer at that moment. Opened again after
  being closed, the app is at Home, with what you were reading first.
- **Keyboards.** Page Down, Space, the arrows, Home and End scroll every
  screen and the chapter, in the browser and with a keyboard or page
  turner on a phone.
- **Screen readers** are told each part of a fic's card on its own: its
  title, how far you are, and each button.
- A phone whose Chrome is what shows web pages in apps (Android 7 to 9)
  is told to update Chrome, by that name, when it is too old to read with.
- The name you type for Archive of Our Own's lists stays on the device
  when you sign out. Signed out while your server does not answer, you
  still see the sign-in form.

- **A chapter opens where you stopped.** Leave a chapter part-way and the
  Android app's reader and the browser script bring you back to that place
  the next time, on any of your devices, and say so ("Back where you
  stopped: 20% through chapter 3", with "Start chapter again"). The fic's
  card says how far into the chapter you are. Only the chapter number and
  how far through it are kept, on your server; never the text.
- **Import fics** (Account, "Import fics"): paste anything with links to
  fics in it, or choose a file (a browser's bookmarks, a spreadsheet saved
  as CSV, another tracker's backup, a Fic Hoard export). The links are
  picked out in your browser, you are told what the import would do before
  it does anything, and it only adds: a fic already in your hoard is never
  changed. A Fic Hoard export brings shelves, chapters reached, ratings and
  notes with it.
- **Hoard a whole page at once.** On any listing (your bookmarks, your
  history, a tag, a search) the browser script's panel and the Android
  reader offer "Hoard all" for the fics on the page you do not have yet,
  onto a shelf you choose, and "Go to next page" for a list that goes on.
  The import screen makes the links to your own
  Marked for Later, History and Bookmarks on Archive of Our Own, which has
  no export of its own.
- The Android app explains a phone whose "Android System WebView" is too
  old to run it, and leads to the update, instead of showing an empty page.
- The tests wait on what the app and the browser report, not on the clock.
- The mascot has a name: **Fluffnir** (they/them). The README says that the
  current drawing is an AI-made placeholder, and asks for an artist to
  commission.
- The Account screen's steps for the browser script say what Chrome needs
  before any userscript runs there ("Allow User Scripts").
- The browser script asks its userscript manager to keep it apart from the
  page's scripts (`@sandbox`, `@inject-into`).
- New tests run the built script inside a real userscript manager
  (Violentmonkey) in Firefox and in Chrome on every push: installed through
  the manager's own page, connected with a code, and used.

## 0.13.0

After a review of the whole project (server, web app, browser script,
Android app, site reading) and of every screen.

**Reading**

- **"Continue at chapter 12" on Archive of Our Own opens chapter 12.** It
  used to stop at the fic's chapter list. The Android app and the browser
  script now go straight on from that list to the chapter. (A browser
  without the script still lands on the list: AO3 has no address for
  "chapter 12".)
- The Android reader's buttons say what they do: "Adjust text" (was
  "Text"), "View site page" (was "Site page"), "Use reader view", "‹ Back".
- Advertisements are no longer shown as links inside a chapter in the
  reader view.
- A footnote link inside a chapter no longer leads out of the reader view.
  A numbered list that starts at 4 starts at 4.
- The Android app keeps your place when the system puts it away and brings
  it back, and when you go to the site's page and return. "Match phone"
  follows the phone going dark while a chapter is open.
- The browser script says when a chapter could not be marked read, and
  tries again by itself.

**Web app**

- Every button says what it does: "Mark as seen" (was "Dismiss"), "Manage:
  shelf, chapter, rating, note, unhoard" (was "More: …"), "Show details",
  "Refresh suggestions", "Remove token", "Withdraw invite", "Read the
  privacy page", "Don't ask about these" (was "Not now").
- **Change password** on the Account screen. It signs every other browser
  out.
- Hoarding a fic that is already in your hoard no longer moves it to
  another shelf: you are told where it is.
- When the server cannot be reached you are told so, in words, where you
  are looking, with "Try again". A list that could not be loaded no longer
  shows as empty and no longer retries without end. A wrong password typed
  to confirm something no longer signs you out.
- Pressing a button on a card no longer loses a note you were typing, your
  place on the page, or the keyboard's focus. Moving a fic to Finished
  with chapters unread asks first.
- Home and Hoard catch up when you come back from reading.
- Signing out leaves nothing of you in the browser: not your filters,
  your search, or your suggestions.
- Home no longer says "You are caught up" under a fic with chapters to
  read. "Complete · last chapter 6 May 2024" for a fic that is complete;
  "You finished it …" for one you have read.
- Fields on the sign-in screen have labels that stay when filled. A server
  that takes no new accounts says so.
- In the dark scheme the chosen shelf and tab can be seen. The "Put it on"
  list in the add dialog is no longer four rows tall. Small buttons on
  Discover cards are full-size tap targets.
- "More like this", once pressed, no longer has its words against the
  edge of the button on a phone. The tick box for "Complete only" can be
  seen in the dark scheme. In a card's "Manage" the fields line up on a
  wide screen. "Show search tips" becomes "Hide search tips" when open.
  "Sign out everywhere else" is offered only when you are signed in
  somewhere else.
- The browser script's panel says "chapter 3 of 3 so far" for a fic that
  is still being written.

**Safety**

- A sign-in that is not used for 90 days ends by itself.
- A device token (the browser script's, a bridge's) reaches your hoard and
  nothing else: it cannot change your account, make tokens or invites, or
  use the People screen.
- Sign-in tries are limited per address and per username, and the limit
  cannot be reset by flooding the server with made-up addresses.
  `TRUST_PROXY` is now the number of proxies in front of the server (`1`
  works as before).
- A malformed request can no longer stop the server.
- An account on the admin list can only be created by the first person to
  sign up or with an invite made from the command line. Suspending someone
  withdraws the invites they have not handed out.
- What a writer types into a fic is never taken for part of the site's
  page: a list item dressed as "Next chapter" or a summary dressed as
  another fic's entry is text.
- The browser script keeps apart from the page it runs in: its panel is
  closed to the site's scripts, it acts only on a real press, and the
  connection code is asked for in the browser's own box.
- The Android app takes the site and the fic from a page's address, not
  from what the page says, and a "+ Hoard" counts only when the screen was
  touched. The app's sign-in is not copied to a new phone.
- Releases: the signing key is used in a job of its own, which runs
  nothing from npm and checks the app against the key's fingerprint.

**For people running a server or writing a client**

- `POST /v1/account/password`. `GET /v1/tokens` also lists sign-ins.
- A report that leaves a detail out no longer erases it.
- Dates must be real days and not in the future.
- A database last opened by a newer release is refused instead of written
  to.
- Tests: the example Kobo bridge has its own; a database from every
  earlier release is opened by this one. `docs/TESTING.md` lists what is
  automatic and what is checked by hand.

## 0.12.0

**A reader view in the Android app.**

- A fic now opens as its text alone, not as its site's page: no site
  header, adverts or cookie banners, and "Next chapter" at the foot.
- "Text" sets how it looks: colours (match the phone, Paper, Sepia, Dusk,
  Black), typeface, size, weight, line spacing, margins, ragged or
  justified, and whether coloured text keeps its colours. Each change
  shows on the chapter in view, and the choices are kept on the phone.
- A writer's formatting is kept: bold, italic, underline, strike-through,
  coloured and resized text, centred lines, quotes, lists, tables, rules
  and pictures. Chapter summaries and author's notes are folded beside the
  text. An embedded video becomes a link.
- "Site page" shows the chapter as its site draws it, and the site's page
  appears by itself when the site asks something first (a sign-in, an age
  or terms question). Listings are still the site's own pages.
- The text goes from the site's page to the screen and nowhere else: it is
  not kept, and never sent to a server. The reader view runs no scripts.
- Your place is kept as before: a chapter is marked read at its end, with
  Undo.

## 0.11.3

Android app, found by using it on a real phone:

- **Buttons that ask first did nothing.** "Unhoard", "Remove" on a token,
  "Use a different server", "Delete my account" and the People screen's
  actions all ask a question before they act. The app never showed the
  question and answered "no" for you. It now asks, and does what you say.

## 0.11.2

Found by reading in the app on a real phone:

- **FanFiction.Net on a phone.** The site sends phones to its own phone
  pages (m.fanfiction.net), which are laid out differently, and Fic Hoard
  could not read them: the app's reader showed no bar, and the browser
  script did nothing in a phone browser. Both now read those pages, fics
  and listings alike.
- The phone pages round word counts ("13k+"). A rounded count never
  replaces an exact one the server already holds.

## 0.11.1

Android app, found by trying it on a real phone:

- On Android 15 and later there was an empty band above the header and
  below the navigation: the app and the page each left room for the system
  bars. The room is now left once.
- In the reader, a page made for a wide screen (FanFiction.Net's) is fitted
  to the phone's width and can be pinched to zoom, as in a browser.

## 0.11.0

**One search, whatever a site calls things.**

- A fandom, character or pairing is now the same thing on every site:
  "Harry Potter - J. K. Rowling" and "Harry Potter"; "Hermione
  Granger/Draco Malfoy" and "Draco M., Hermione G.". The fandom filter has
  one entry per fandom, and suggestions match across sites.
- Search looks in summaries too, and ignores accents and punctuation.
- A word can be aimed: `pairing:hermione/draco`, `character:"luz noceda"`,
  `fandom:"owl house"`, `tag:"slow burn"`, `-tag:angst`, `author:someone`,
  `words>50k`, `complete:yes`, `site:ao3`. "Search tips" under the search
  box lists them.
- Not yet: nicknames and ship names ("Dramione"), translated titles, and
  noticing the same fic posted on two sites.
- A server rebuilds its tag index once on first start after this update.

## 0.10.0

- **Fic, not story.** Every screen, the browser script, the Android app and
  the documents now say "fic".
- Discover cards show the first two lines of the summary. Opening the card
  shows all of it.
- Lists on Discover simply keep loading as you scroll. The tick box that
  switched this off is gone.

## 0.9.0

**Reading inside the Android app.**

- A story link in the app now opens the story's own page inside the app,
  with a bar from Fic Hoard under it. It says whether the story is hoarded,
  offers "Hoard it", marks a chapter read a few seconds after you reach its
  end, and offers Undo. Listings show your shelves and "+ Hoard", as the
  browser script does.
- The story site's page is given no server address and no sign-in, and has
  no way to call the app: the app asks the page what it shows and reports
  to your server itself.
- Fic Hoard can be chosen to open story links from other apps. Android
  leaves that off until you turn it on: Settings, Apps, Fic Hoard, "Open by
  default", "Add link".
- "Open in browser" takes the page to your browser at any time.
- The browser script's description now says it reads summaries (it has
  since 0.8.0).
- Fic Hoard is unofficial, and now says so in the app and the README.

## 0.8.0

- **Summaries.** Fic Hoard now keeps the author's own summary of a story, as
  plain text, and shows it when you open a card on Discover or "More" on a
  hoarded story. The browser script reads it from story and listing pages.
  Story text and author notes are still never kept.
- **An example bridge**: `examples/kobo-bridge` reports Kobo reading
  progress through calibre-web, using a device token. It is the bridge the
  maintainer's own server runs.
- API: story details accept `summary` (plain text, at most 5,000
  characters). A report without one does not erase one already held.

## 0.7.1

Fic Hoard gets a vocabulary, defined in docs/UX.md.

- To add a story is to **hoard** it: "Hoard it" on Discover and on story
  pages, "Hoard a story" in the header. The short button sits beside the
  title again, so more stories fit on a screen.
- A story you have is **hoarded** ("Hoarded: To read"); Discover counts
  **unhoarded** stories; taking one out is **Unhoard**, which still asks
  first and says what goes with it.

## 0.7.0

- **Library is now your Hoard**, everywhere you see it. Old `/library` links
  still work. (The API keeps its names.)
- Discover no longer shows stories you already have. If a search matches
  stories in your hoard, it says how many and links to them.
- Every story on Discover opens from the end of its line of tags ("+7 more",
  or "More") to show all its
  fandoms, pairings, characters and tags, rating, warnings, language,
  chapter count and dates, and a link to its summary on the site.
- The button is "Add to my hoard" again, on its own line of the card.
- Lists keep loading as you scroll unless you untick "Keep loading as I
  scroll".
- API: `GET /v1/discover/search` takes `hideMine=1` and returns `inLibrary`.

## 0.6.0

Discover, reworked.

- Discover is now two tabs: **For you** (suggestions) and **Browse**
  (everything the server has seen). Each has its own address.
- Changing a filter, searching, adding a story or steering a suggestion
  changes the list where it stands. Nothing sends you back to the top.
  Browse searches as you type and can be sorted.
- Story cards on Discover are about a third shorter.
- Long lists come a page at a time, with "Show more". Tick "Keep loading as
  I scroll" to have the next page load by itself; the choice is remembered
  in that browser and applies to both tabs.
- "More like this" and "Less like this" on a suggestion show as chosen and
  can be undone there. The list is refreshed when you ask, not under your
  finger.
- Confirmations no longer redraw the screen when they fade, so nothing being
  typed is interrupted.
- API: `GET /v1/discover/recommendations` takes `offset` and returns `total`.

## 0.5.2

- The privacy screen lists everything that is kept, including what you have
  said to steer suggestions and who invited you, and is exact about network
  addresses.
- "FanFiction.Net" is written the way the site writes it.
- Wording: the browser script is no longer called an extension, which does
  not exist yet.
- Documents: a new "How it works" describes the software as it is. The
  README says what exists today and how to run a server.

## 0.5.1

The first release that carries the Android app: 0.5.0's own release step
stopped before attaching it. Nothing else changed. See 0.5.0 below for what
the app does.

## 0.5.0

**The Android app** (`fic-hoard-<version>.apk`, attached to each release and
signed with the project's key; installable and kept up to date with
Obtainium by adding this repository)
- Asks once for the address of your Fic Hoard server, checks that one answers
  there, and then opens it like any other app. Works with any server.
- "Share" from a browser on a story page adds the story to your hoard.
- Links to story sites open in your browser.
- If the server cannot be reached it says so, and offers to try again or use
  a different server.
- The Account screen shows the app's version and server, and can switch
  server.
- Not yet in the app: reading inside it with automatic progress, and
  downloading your data (use a browser for that).

## 0.4.0

**Running a server: People** (for the usernames in `FICHOARD_ADMINS`, from the
Account screen)
- See every account: when it joined and was last active, who invited it, and
  how many people it has let in. Never anyone's library, ratings or notes.
- Sign an account out everywhere, suspend it (reversible; nothing deleted), or
  delete it with all its data.
- Delete an account together with everyone it let in, directly or through
  others, and withdraw its unused invites: for when one account turns out to
  be a way in for misuse.
- Optional invite allowance for everyone else (`FICHOARD_INVITES_PER_USER`,
  default 0). Every invite records who made it.

**Steering suggestions from what you have read**
- Finished and dropped stories show "More like this" and "Less like this" on
  the card, not only under "More".
- Home asks once about stories finished in the last month.
- Putting a story on the Finished shelf now means all of it has been read.

**Account**: "Sign out everywhere else".

**Fixed**
- One long fandom name made the Discover screen twice as wide as a phone,
  pushing the navigation bar off the screen. Drop-downs and long words can no
  longer widen a page; shelves wrap instead of scrolling sideways.
- The privacy screen now says what the people running a server can see and do.

## 0.3.1

- Suggestions need more than one common tag: a shared fandom, pairing or
  author, or two shared tags, or something you asked for outright.

## 0.3.0

**Discover** (a new screen)
- **Suggested for you**: stories from the catalogue that share a pairing,
  fandom, author or tags with your shelves, each with the reason it was
  chosen. Rare tags count for more than common ones.
- **Steer it yourself**: "More like this", "Less like this" and "Not
  interested" on any suggestion; "More like this", "Less like this" or "Do
  not learn from this one" on any story in your library, optionally only for
  its pairing, tropes, fandom, author or length. What you say outweighs your
  ratings, which outweigh your shelves.
- **Never suggest**: a list of tags that removes any story carrying them.
- **See and undo all of it** in one place.
- **Browse**: search everything the server has seen, from every site, by
  title, author, fandom, pairing or tag, with links to search the sites
  themselves.
- All of this is private: nothing you say counts for or against a story for
  anyone else.

**API**: `/v1/discover/search`, `/v1/discover/fandoms`,
`/v1/discover/recommendations`, `/v1/signals`, `/v1/exclusions`. Library
entries carry `signal` and `aspects`; exports include signals and exclusions.

## 0.2.0

**The browser script** (`fic-hoard.user.js`, attached to each release; needs a
userscript manager such as Violentmonkey or Tampermonkey):
- On a story page: marks a chapter read once its end has been on screen for a
  few seconds, for stories in your hoard, with Undo. Offers to track stories
  that are not.
- On listings (searches, tags, bookmarks): shows which stories are on your
  shelves, with a "+ Hoard" button on the rest.
- Tells the server what the pages say about stories (titles, tags, counts,
  dates; never text), which is how the catalogue learns about new chapters.
- Connects with one code from the Account screen. Disconnect from the
  userscript manager's menu.

**Server and web app**
- `POST /v1/library/lookup`: the entries for a page of works in one call.
- Account: "Track reading in your browser" with a connection code.

## 0.1.0

The first release: a working tracker you can run yourself.

**Server**
- Accounts, sign-in sessions and named tokens for devices and bridges.
- A library with five shelves: Reading, To read, Waiting, Finished, Dropped.
- One progress API for every client (`POST /v1/progress`): a chapter number,
  or a fraction of the reader's own copy for e-readers. Forward-only and safe
  to repeat.
- A shared catalogue of story details, fed by what clients observe. Never
  story text.
- Updates: new chapters and completion since you last looked, with word
  counts where the history allows.
- Sign-up open, by invite, or closed. Invites can be made on the Account
  screen by the people who run the instance.
- Export everything held about you; delete your account.
- Runs from one container with one SQLite file. No third-party runtime
  dependencies.

**Web app**
- Home: what is new, then what to continue reading.
- Library: every story, with shelves as a filter, search across all of them,
  filters and sorting. Unfinished stories show when they last updated.
- Each story opens where you left off (FanFiction.Net by chapter; Archive of
  Our Own at its chapter list).
- Add by link, or from a phone's share sheet once installed.
- Private ratings and notes.
- Works on phones and desktops, light and dark.

**Sites**
- Archive of Our Own and FanFiction.Net.

**Not in this release**
- The browser extension and userscript (automatic progress while reading).
- The Android app.
- Recommendations and stats.
- The server checking sites for updates by itself: updates arrive through
  clients that observe story pages.
