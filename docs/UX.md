# Design and UX

How Fic Hoard is meant to feel to use, how its screens are organised, and how
every change is reviewed. The review described here is required for every UI
change and every release (see [RELEASING.md](RELEASING.md)).

## What a reader comes to do

In order of how often:

1. See what is new in the fics they follow.
2. Carry on reading where they left off.
3. Find a particular fic they saved.
4. Add a fic.
5. Tidy up: move a fic between shelves, rate it, note something.
6. Rarely: connect a device, download or delete their data.

The layout follows that order. Things done often are in front and take one
tap; things done rarely are one level in, grouped with their own kind.

## Where things live

| Place | Holds | Why there |
|---|---|---|
| **Home** | "New since you last looked", then "Continue reading", then "Next in the series", then a prompt about fics just finished: more like it or less, and, where its site has kudos, **Leave kudos on its site**, wherever the fic was read (an e-reader too). It opens the fic's own page at its kudos button, in the app on a phone (as the site's page, whatever view the reader reads in) and in a browser elsewhere; the reader presses it there themselves, and the app never does. The same button is under More on every finished fic's card, and at the end of a whole fic in the reader view. Not wanting to be asked is an answer too: **Don't ask about this one** stands with the other two, on each of these cards, and with several fics just finished one button after them answers for all. **Next in the series** is there for a month after a part of a series is finished: "You finished …. Next:" and the next part. On To read already, it is its card, with "Start reading"; known to the server and not hoarded, its card with "Hoard it"; seen by nobody on the server, which part it would be and "Open the series" (there may be none: that is said). Not a part begun, dropped or set waiting, or one under "New since you last looked". "Don't offer this one" puts it away for good. What changes on Home from somewhere else (a chapter is out, a fic was read on another device) while the reader is part-way down waits as in the Hoard: nothing moves, and a line over the lists says "News of 1 fic:" with **Show**. The count on Home's own button tells of it at once | Tasks 1 and 2: the answer to "what should I read now?" |
| **Discover** | Two tabs. **For you**: suggestions, each with its reason and the buttons that steer it; what steers your suggestions, folded above the list. **Browse**: one search across every site (a fandom, character or pairing is found however its site writes it; "Show search tips" under the box shows how to aim a word), with a sort order (Newest update, Newest posted, Most liked (kudos, favs), Most followed (bookmarks, follows), Most commented (comments, reviews), Most read (hits, views), Longest, Shortest, Title; each count is the site's own, and a card names it as its site does: "Kudos: 1,204" on Archive of Our Own, "Favs: 310" on FanFiction.Net, "Likes" on a forum, with every count in its details) and, folded under the box, **Filters** ("Filters (3 chosen)" when folded with something chosen). Unfolded: the **Filter string**, a line that says in search words everything chosen below it (`fandom:"Avatar: The Last Airbender" rating:teen genre:hurt/comfort`), and can be typed into: what is typed ticks the form, and what the form has no place for (`author:…`) is kept at the end of the line. As it is typed into it offers, under it, what can come next where the cursor is, as a site's own search box does: the keys (`fandom:`, `rating:`, `words>`, …, each with a word on what it takes), then that key's values (the ratings, genres, categories, warnings, languages, `yes`/`no`; fandoms, and the characters, pairings and tags of the fandom written, each with how many fics it has). A key chosen goes straight on to its values; a value chosen is written in place, quoted where it must be, and searched for. With a keyboard, up and down go through what is offered, Tab takes it, Escape puts the list away. Then **Rating** (General, Teen, Mature, Explicit, Not rated: one set for both sites), **Genres** (the eight most used, "Show all genres" for the rest), **Fandom** (a box: empty, it offers the reader's own fandoms; typed into, any fandom with those letters, each with how many fics it has; the box rises up the screen to give them room), and with a fandom chosen, **Characters** and **Relationships** (boxes that offer the fandom's names as they are typed, most fics first; a name chosen is a chip with a cross to take it away; a name not offered can still be typed and chosen), **Tags to include**, **Tags to leave out**, **Categories** and **Warnings to leave out** (Archive of Our Own's), **Words** From and To (`10k` allowed), **Complete only**, **Language** and "Clear filters". Ratings, languages and lengths are asked of the sites too; what a site cannot be asked, the phone keeps to the filters itself, so a site's fics in the list match them as the server's do. Under the box, **Save this search** (once anything narrows it) keeps the search to come back to, under a name the reader gives (offered: what it asks for); then **Saved searches**, one chip each, in the order saved: pressed, it is searched again as it was (its words in the box, its filters, its order, and where it searched, on a phone that searches the sites); the one Browse shows is chosen, and beside the title **Forget this saved search** forgets it after asking. Saved under a name already kept, the new one takes its place (the dialog says so first). They are kept with the account (on the server), so every device the reader signs in on has them, and fetched again when the reader comes back to the app; a save the server does not hear keeps its dialog open, with the name typed and why. **Your fandoms:** each sets the fandom of the search. Then **Already seen by your server**: the list. In the app on a phone, **Search in** under the box ticks where Browse looks: Your server, Archive of Our Own, FanFiction.Net (all at first; remembered; one at least), and the box says what it searches ("Search your server and the sites"). With a site ticked, the list is **Newest updates** while nothing is typed (what every place ticked has updated last: Archive of Our Own's search for everything, FanFiction.Net's "Just In", a forum's story library, the server's newest) and **Found** once words are: one list, newest update first, from every place ticked, each card saying its site and a fic hoarded already marked with its shelf; every place ticked is asked for the order chosen, and the list is in it; a place that cannot list its fics that way says why instead ("FanFiction.Net sorts a search by date only. To sort it this way, clear the search box and choose a fandom under Filters."; "… sorts this way only within a fandom"; "… has no list of its own for this fandom"; "… cannot sort its fics this way"), and holds nothing back. With a fandom chosen and nothing typed, FanFiction.Net is read from the fandom's own page, which sorts by update, posting, reviews, favs and follows. Above it, beside the order, **one line** says how many fics came and how many of the places had trouble or were not asked ("120 fics · 3 sites had trouble", the trouble in the colour of a problem; "… · your server and 1 site had trouble"; "… · 1 site not asked"). Pressed, it opens a line for each place under it, and pressed again it puts them away (it stays as it was left while the app is open): "Archive of Our Own: 20 fics so far", "…, all it has", or what went wrong: "… listed nothing for this, or wants something first." with "Open Archive of Our Own's search" (the site's page, in the reader, to see what it says), or "… did not answer." with "Ask … again", or "… says it is being asked too often. Try again in a few minutes." with the same button (the site is left alone for five minutes: asked again sooner, the line stays). The list goes only as far down as nothing still to come could be newer; "Show more" at its end asks each place that needs to for its next page. The sites are asked once the box has stayed as it is for a second. Neither tab shows fics already in the hoard. A card is laid out as its site lists a fic: four squares at its head on Archive of Our Own (rating, category, warnings, complete; drawn by the app, each saying in words what it shows; a fic still being written has the letters WIP on its square), the rating letter and complete on FanFiction.Net; "by" its writers and its fandoms; "AO3 · English · Words: 48,200 · Chapters: 9/?"; its tags in the site's order (warnings in bold, relationships, characters, the rest). It is short: two lines of the summary, and the end of its line of tags ("Show details, +7 more") opens everything known about it, by the site's own names (Archive Warnings, Relationships, Additional Tags; Rated and Genres on FanFiction.Net). **Hoard it** is under that, in the same place on every card, however long the title: the first of the card's buttons, before the ones that steer; a fic hoarded already says so beside its title ("Hoarded: To read"). A list that could not be loaded says so and offers "Try again": it never shows as empty, and never tries by itself. A list that is empty says what to do about it: under "Nothing unhoarded matches.", "Clear search and filters" (the box emptied, every filter off); under a For you with nothing to suggest, "Go to Browse", and "Hoard a fic" too while the hoard has none. Lists keep loading as the reader scrolls | Finding something new is its own task, between "what now?" (Home) and "what do I have?" (Hoard). Being offered fics and looking for one are different moods, so each gets its own tab and neither pushes the other down the page. Steering sits with the suggestions it changes. |
| **Hoard** | Every fic the reader keeps. Shelves are a filter (All, Reading, To read, Waiting, Finished, Dropped), with search, filters and sorting. A fic that comes into the hoard somewhere else (another device, the browser script) while the reader is part-way down the list waits: the list does not move, and a line over it says "1 new fic:" with **Show**, which brings it in and goes to the top. At the top of the list, and when the hoard is gone to, it is simply there. A pressed notification of new chapters lists the fics it named first, under "New in 2 fics", then "The rest of your hoard", all shelves; **Show my usual list**, or choosing a shelf, puts everything back | Task 3. A fic is found without knowing which shelf it is on. A list catches up when it is asked to. |
| **Add fic** | A button in the header on every screen, opening a small dialog | Task 4 is needed from anywhere, but is not a place to visit. |
| **A fic's card** | In the Hoard and on Home, compact, about four to a phone screen: title, who wrote it and its fandoms on one line (cut where the line ends), its shelf where every shelf is listed ("All") beside its state (how long ago it was updated) and, of a fic in a series, "Part 2 of …", which opens the series' page (a fic of several: the first; all are under More), position and bar; one prominent action (read it); one **More** row for the rest (mark a chapter read, the whole summary, more/less like this, shelf, chapter, rating, note, download, everyone who wrote it and every fandom, the day of its last update, every tag, what the squares at its head show, in words, unhoard). On Home's "Just finished" the more/less buttons stay on the card: that section asks about them. A fic in Discover, which is not kept yet, has the start of its summary and its tags on its card: there they help to choose. | Task 5 belongs with the fic it changes. The Hoard is for finding a fic kept, among as many as fit on the screen. |
| **On the fic sites** (browser script) | A small panel in the corner of a fic page: whether it is in your hoard, your position, Hoard it / Undo. On listings: your shelf beside each title, or "+ Hoard" | Progress is recorded where reading happens, and fics are added where they are found, without leaving the site. |
| **In the Android app** | The same screens: it is the same app. On a phone it adds a first-start screen asking for the server, "Add to Fic Hoard" in the phone's share sheet, "This app" on the Account screen, and the **reader**. A fic link opens in the reader view: the chapter's text alone in the reader's own colours and type, the author's notes folded beside it, and the way to the next chapter at its foot. Touching the page brings a menu down over it: what the browser script's panel says (Hoarded / Unhoarded, "Hoard it", the chapter just marked read, Undo), "Adjust text" (how the text looks: colours, typeface, size, weight, line spacing, margins, line ends, coloured text; in a panel under the chapter that takes two fifths of the screen at most, a little over half in the largest print, so that most of the screen is still the chapter; each choice of colours shows them, a letter in its ink on its paper, and the one chosen of each setting has a check mark before its name), "View site page" (the chapter as its site draws it, with "Use reader view" to come back and "Open in browser") and "Close reader". A page that is not a chapter (a listing, a sign-in, a question the site asks first) is shown as the site's own page. Over the site's own page, along its top: "Go back", "Use reader view" and "Open in browser"; the menu button holds the rest. The first chapter read on a phone says once how the menu comes; while a chapter is all there is, the phone's own bars are put away. The end of a chapter says which chapter it was and of how many are out: the number the menu's line gives ("chapter 4 of 7"), the most that the page being read and the hoard have heard of, not the number its writer plans. With nobody signed in the chapter is still read; the menu's line says to sign in, and its button is "Sign in" | Nothing has to be learned twice. Most reading happens on a phone, so the place where a fic is read is also where its progress is kept, and reading is the one thing the reader should be able to shape to their own eyes. While reading, the chapter is all there is on the screen: what can be done is one touch away and never in the way. "Adjust text" changes the chapter while it is in view, so each choice is judged on the words themselves. |
| **Your reading** (from Account) | A screen of its own behind "See your reading in numbers": fics finished, chapters read, the words of the fics finished and the longest of them, in all; then by month, with months without reading as one line; then by fandom, pairing and tag, the first five of each and the rest behind "Show all". It counts only what was written down, says since when that is, and says under "How it is counted" what is left out and why: nothing on it is an estimate, and nothing on it is a goal or a streak | About the person, like the rest of Account, and looked at now and then: one level in. |
| **Account** | Sign out (here or everywhere else), the browser script, devices and bridges, invites, change password, your data, privacy, delete account. For the people who run the server: a link to **People** (who has an account; suspend, remove; a suspended account is marked "Suspended" in the colour of a problem, not in the green of news; someone who does not run the server is told so, with the way back to Account and no "Try again": the answer would be the same) | Task 6. About the person, not about fics, so it is never mixed in with shelves. |
| **New chapters** (in Account, on a phone) | "Check my fics for new chapters", off at first, and whether over mobile data too; what the last check read, how many fics have news, and how many it could not read, or that what shows a page on this phone is too old to read any and is to be updated; a site that asks something only the reader can answer, with the way there; that notifications are off, where they are. Beside it Offline reading, with a mobile-data switch of its own. A check that finds something says so in one notification, which names the fics (six at most) and is not shown on a locked phone; pressed, it opens the Hoard with them first | A choice about the phone, made once. What is new is where it always was, on Home: the notification only says that there is something. |

Navigation: Home, Discover, Hoard and Account are the only destinations. On a phone
they sit at the bottom, under the thumb; on a wide screen, in the header.
In a window too low for two bars (under 480 high: a phone on its side, a
browser zoomed in a lot) they are in the header too, each with its name
under its picture, the app's name is its picture alone and "Hoard a fic" is
a plus: one bar, and the rest of the height is the screen's. So it is, too,
in a wide window in print too large for them side by side.
Each has its own address, so the browser's Back button and bookmarks work.
A search on Browse is part of Browse's address (its words, its filters and
its order): loading the page again, a bookmark, and a link given to someone
else on the same server all come back to that search. It is written in
place of the address before it, so typing adds no step for Back: Back
leaves Browse as it always did, and returns to an earlier search only where
the reader went somewhere else between the two. The Hoard's search is not
in its address: the hoard is searched on the device and its words are never
sent to the server, and an address is, each time its page is loaded.

## Words

Fic Hoard has a small vocabulary of its own. These words are used the same
way everywhere: the web app, the browser script, the Android app and the
documents.

| Word | Means | Seen as |
|---|---|---|
| **fic** | A work of fanfiction, whatever its site calls it (a work, a story) | everywhere |
| **hoard** (noun) | A reader's own collection: every fic they keep, on whatever shelf | "Your hoard", the Hoard tab |
| **hoard** (verb) | Add a fic to your hoard | "Hoard it", "Hoard a fic", "+ Hoard" on the fic sites |
| **hoarded** | In your hoard | "Hoarded: To read" |
| **unhoarded** | Not in your hoard. Discover only ever shows unhoarded fics | "20 unhoarded fics" |
| **unhoard** | Take a fic out of your hoard, with its reading log | "Unhoard", and it asks first |
| **shelf** | Where a hoarded fic sits: To read, Reading, Waiting, Finished, Dropped | the shelf chips |
| **catalogue** | Every fic a server has seen, shared by everyone on it. Details only, never text | Discover |
| **kudos** | A reader's thanks to a writer on Archive of Our Own, in its own word. Given on the site, never by the app, and nothing about it is kept | "Leave kudos on its site", the counts on a card |
| **steer** | Tell suggestions what you want: more like this, less like this, not interested | the buttons on a suggestion |
| **reader view** | A chapter shown by the Android app in the reader's own colours and type, instead of as its site draws it | "Use reader view", "View site page" |
| **bridge** | A small program that reports reading from somewhere else, such as an e-reader | Account, "Devices and bridges" |
| **WIP** | A work in progress: a fic its writer has not finished. Fandom's own short word, not the app's | The orange square at the head of a fic's card (said to a screen reader as "Work in progress") |

How the voice is used:

- A coined word is welcome where it is shorter than the plain phrase and
  its meaning is plain from the word itself ("unhoarded" for "not already
  in your hoard"). New ones are added to this table in the change that
  introduces them.
- Shelf names, settings, the privacy screen and anything about an account
  stay in plain words: To read, Sign out, Delete my account.
- An action that loses something says what will be lost when it asks,
  whatever the button is called.
- The API was named first and calls the hoard `library`.

## Principles

1. **One prominent action per card**, and it is the thing people came for:
   open the fic where they left off.
2. **Say it in words.** Every field has a visible label, or always shows a
   value that says what it is ("Any fandom", "Longest first"). Buttons say
   what will happen, starting with the doing word ("Mark chapter 8 read",
   "Adjust text", "View site page": never a bare noun like "Text", which
   reads as a heading, not as something to press). A symbol never stands
   alone: it sits beside words that say what it changes.
3. **Status at a glance.** Finished or not, when it last updated, how much is
   left: visible without opening anything.
4. **Every action answers back**: a short confirmation, or a plain-words
   reason it did not work, next to where it happened. Nothing typed is lost
   when something is refused.
5. **Empty screens explain themselves** and offer the next step: a button
   under the words, where there is something to do.
6. **Rare and destructive things are out of the way**, ask first, and say
   what will be lost.
7. **The reader's own words stay private** and the interface says so where
   they are entered.
8. **Same thing, same name, same place** on every screen and at every size.
   The line that opens a part of a screen (a fold) is written by one piece
   of the app, quietly, with an arrow at its end: no screen sets its own.
   A card's buttons are under what the card says, never beside a title
   whose length would move them.
9. **Nothing is hidden behind a gesture.** Anything scrollable sideways is
   also reachable another way.
10. **The reader is never moved.** Filtering, loading more, or pressing a
    button on a card changes that list or that card where it stands. The
    screen is not redrawn, the scroll position and the keyboard focus stay
    put, and a list is not reshuffled under a finger: it catches up when
    asked. (Going to another place is the reader's own move: a place is
    gone to at its top.) A notice along the bottom ("Moved to Finished.")
    does not lie over what the keyboard is on: that is scrolled up from
    under it. A line that comes over a chapter by itself ("Unhoarded: this
    fic is not in your hoard.") comes over room left for it: the title
    starts below it, and nothing moves when it goes.
11. **Readable by everyone**: WCAG AA contrast, 44 px controls where space
    allows (never under 24), and a name for every control that a screen
    reader can announce. What a button with only a picture on it is for
    comes up for a pointer resting on it, and for the keyboard walked to
    it with Tab or an arrow (Escape takes it away). To a screen reader
    those words are the button's name; over something with a name of its
    own, as a fic's title has, they are told after the name. A button
    that says more to a screen reader than is drawn on it says it as its
    own words: it is still pressed from a screen reader, and the keyboard
    on it is still told. What is pressed on a fic's card is named for
    its fic ("Continue at chapter 4: The Long Way Round"): down a list
    every card has the same buttons, and a screen reader goes from one
    button to the next. Tab goes round a screen through what can be seen
    and has a name, and stops on nothing else; where two cards lie side
    by side it goes through all of one before the other. A dialog is
    called, in a browser, by its title or by what it asks. Larger print
    makes everything larger with it, the squares at the head of a fic
    too; from one and a half times the usual print they go over the
    title, which then has the card's width. A list that a box offers as
    it is typed in is one thing to a screen reader: it says how many it
    offers, the one the arrows are on as they go through it, and that
    none are left. Where Enter (the Search key of a
    keyboard on the glass) takes the first of them, as in the Fandom box,
    that one is drawn as chosen from the start, for a finger too. A box
    being typed in has one sign of it, its own edge in the app's colour;
    everything else the keyboard is on has a ring. A dialog that asks for
    one thing to be typed opens with the cursor in its box, and one that
    opens filled in does not. In the reader view Tab goes from link to
    link of the chapter, and Enter opens the one it is on. A fic written in another language than the app's is told
    to a screen reader as written in it, where its site says which: its
    title and its summary on a card, and in the reader view its name, its
    text and what its writer says beside it, are read out in that
    language's voice and not in the app's. What the app says among them
    (the name of something folded away, a picture nobody described) is
    told as the app's, and so is a title or a summary that has none of
    the letters of the fic's language: a title in English over a fic in
    Russian. A screen reader is given a
    page in parts:
    the places as a navigation, the screen as the page's main part, the
    app's name as the one heading of the first level, a screen's name of
    the second and what is on it of the third. (A page that stands alone,
    as the privacy page does before signing in, starts at the first.)
    What is on a screen is told in the order it is drawn, but for a
    fic's card, which is told from the fic's title on: who wrote it and
    its fandoms, what its squares show (in words, as one thing), and then
    what is new on it, though the squares are drawn before the title and
    what is new over it. Someone who goes from title to title hears each
    fic's own. Under a line
    that opens and closes a part of a screen, what is in the part comes
    after that line, piece by piece. A part of a form is a thing of its
    own, named by the title over it, with its boxes and buttons in it; a
    title over one box is that box's name, and is not told twice. Words
    that are said as they change (how many fics are showing, how far
    something has got) are a thing of their own, said by themselves.

## The review

Automatic checks (`bash apps/app/tool/check.sh`) catch what a machine can: broken flows,
stray text, contrast, tap size, missing names, words that do not fit their
button. They cannot
tell whether the app is pleasant or sensible. So, for every UI change and
every release, someone goes through the saved screenshots and the running app
and answers these, screen by screen:

**Is it in the right place?**
- Does each thing on this screen belong to this screen's purpose? Would a new
  reader look for it here first?
- Are things of different kinds mixed in one group or one row?
- Is anything about the account or the system sitting among reading controls,
  or the reverse?

**Can it be found?**
- Can each of the six tasks above be started from where the reader is, in at
  most two taps, without scrolling sideways or guessing?
- Is anything important only visible after scrolling, opening or hovering?

**Is it clear?**
- Would each label, button and message make sense to someone who has never
  seen the app? Any jargon, abbreviation, or bare symbol?
- Does every button say what pressing it does, beginning with a verb? A tab
  or a choice among settings names the place or the value instead.
- Is it obvious which action is the main one? Is more than one thing shouting?
- Does the screen show its state (where am I, what is selected, what is on)?

**Does it behave?**
- After every action: is there feedback, in the right place, in plain words?
  After one that failed too (switch the network off and press things)?
- After a button on a card: is the keyboard's focus still on that card, and
  is a note that was half typed still there?
- With a keyboard: do Page Down, Space, the arrows, End and Home move the
  screen as they move a page in a browser (and a chapter in the reader
  view), and is a space typed into a field still a space?
- To a screen reader: is each thing told where it is drawn, a title before
  what is under it, a box by its own name and nothing more? Does the
  keyboard stop only on what can be seen?
- To a screen reader: are the words of a fic in another language told as
  written in that language (its title, its summary, its chapter), and the
  app's own words among them as the app's?
- With a keyboard in a box that offers a list: do the arrows show and say
  where they are, does Enter take that one, and does what is typed next
  still go into the box (in a browser too)?
- With a keyboard: is what it is on clear of the notice along the bottom?
- In a low window (a phone on its side): does the screen have the height,
  and can every place be gone to?
- After every refusal: is what was typed still there, and is the way forward clear?
- After a filter, "Show more" or a button on a card far down a list: is the
  reader still where they were?
- How many fics fit on one phone screen? Is every line on a card earning
  its place?
- Do Back, reload and a shared link do what a person would expect? Is what
  a screen was asked for still there after a reload, and did typing it add
  a step for Back?

**Does it hold together?**
- Phone and desktop, light and dark: same names, same order, nothing cut
  off, crowded or lost.
- In the largest print a phone has: is anything cut, or squeezed to a word
  a line?
- Spacing and alignment: any dead gaps, orphaned buttons, uneven rows?

Anything found is fixed before release, or raised as an issue with the
reason it was left.
