# Design and UX

How Fic Hoard is meant to feel to use, how its screens are organised, and how
every change is reviewed. The review described here is required for every UI
change and every release (see [RELEASING.md](RELEASING.md)).

## What a reader comes to do

In order of how often:

1. See what is new in the stories they follow.
2. Carry on reading where they left off.
3. Find a particular story they saved.
4. Add a story.
5. Tidy up: move a story between shelves, rate it, note something.
6. Rarely: connect a device, download or delete their data.

The layout follows that order. Things done often are in front and take one
tap; things done rarely are one level in, grouped with their own kind.

## Where things live

| Place | Holds | Why there |
|---|---|---|
| **Home** | "New since you last looked", then "Continue reading" | Tasks 1 and 2: the answer to "what should I read now?" |
| **Discover** | "Suggested for you" with the reason for each and the buttons that steer it; what steers your suggestions, folded beneath; then "Browse": search of everything the server knows | Finding something new is its own task, between "what now?" (Home) and "what do I have?" (Library). Steering sits with the suggestions it changes. |
| **Library** | Every story. Shelves are a filter (All, Reading, To read, Waiting, Finished, Dropped), with search, filters and sorting | Task 3. A story is found without knowing which shelf it is on. |
| **Add story** | A button in the header on every screen, opening a small dialog | Task 4 is needed from anywhere, but is not a place to visit. |
| **A story's card** | Title, state, position; one prominent action (read it); "More" for shelf, chapter, rating, note, remove | Task 5 belongs with the story it changes. |
| **On the story sites** (browser script) | A small panel in the corner of a story page: whether it is in your hoard, your position, Track / Undo. On listings: your shelf beside each title, or "+ Hoard" | Progress is recorded where reading happens, and stories are added where they are found, without leaving the site. |
| **Account** | Sign out (here or everywhere else), the browser script, devices and bridges, invites, your data, privacy, delete account. For the people who run the server: a link to **People** (who has an account; suspend, remove) | Task 6. About the person, not about stories, so it is never mixed in with shelves. |

Navigation: Home, Discover, Library and Account are the only destinations. On a phone
they sit at the bottom, under the thumb; on a wide screen, in the header.
Each has its own address, so the browser's Back button and bookmarks work.

## Principles

1. **One prominent action per card**, and it is the thing people came for:
   open the story where they left off.
2. **Say it in words.** No control is a bare symbol; every field has a visible
   label; buttons say what will happen ("Mark chapter 8 read").
3. **Status at a glance.** Finished or not, when it last updated, how much is
   left: visible without opening anything.
4. **Every action answers back**: a short confirmation, or a plain-words
   reason it did not work, next to where it happened. Nothing typed is lost
   when something is refused.
5. **Empty screens explain themselves** and offer the next step.
6. **Rare and destructive things are out of the way**, asked twice, and say
   what will be lost.
7. **The reader's own words stay private** and the interface says so where
   they are entered.
8. **Same thing, same name, same place** on every screen and at every size.
9. **Nothing is hidden behind a gesture.** Anything scrollable sideways is
   also reachable another way.
10. **Readable by everyone**: WCAG AA contrast, 44 px controls where space
    allows (never under 24), names for screen readers, full keyboard use.

## The review

Automatic checks (`npm run test:ui`) catch what a machine can: broken flows,
stray text, contrast, tap size, missing names, console errors. They cannot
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
- Is it obvious which action is the main one? Is more than one thing shouting?
- Does the screen show its state (where am I, what is selected, what is on)?

**Does it behave?**
- After every action: is there feedback, in the right place, in plain words?
- After every refusal: is what was typed still there, and is the way forward clear?
- Do Back, reload and a shared link do what a person would expect?

**Does it hold together?**
- Phone and desktop, light and dark: same names, same order, nothing cut
  off, crowded or lost.
- Spacing and alignment: any dead gaps, orphaned buttons, uneven rows?

Anything found is fixed before release, or recorded below with the reason it
was left.

## Review log

### 2026-12-02: first full review

Found in the first version and changed:

- Settings sat in the same row as the reading shelves. Now **Account** is its
  own destination, apart from stories.
- Six shelf tabs scrolled sideways on a phone, hiding half of them, and a
  story could only be searched for inside one shelf. Now the **Library**
  shows everything, with shelves as a filter and search across all of them.
- Updates, the first thing people come for, was one tab among seven. Now
  **Home** leads with what is new, then what to continue.
- The add-a-link box and four filter controls stood above the stories on
  every screen. Now adding is a header button with its own dialog, and
  filters fold away, showing how many are on.
- Cards had a bare "+" and "−", an unlabelled drop-down, and a loud "mark
  read" button. Now the prominent action is **Start reading / Continue at
  chapter N**, opening the story at the right place where the site allows
  it; other controls are labelled, under "More".
- "Dismiss" for an update sat alone on its own row. Now it is beside the
  "new chapter" label it dismisses.
- A refused sign-up cleared the form. Now what was typed is kept.
- No confirmation after saving a note, moving shelves or removing. Now each
  answers back.
- "Waiting for the end" was unclear. Now the shelf is **Waiting**, spelled
  out as "Waiting until it is finished" where it is chosen.
- Screens had no addresses, so the browser's Back button left the app. Now
  each destination has its own address.

### 2026-12-02: invites, and the browser script

- Invites live on the Account screen, for the people who run the server
  only. An invite is a link that opens sign-up with the code already filled
  in, so the person invited never handles a code.
- Tokens, invite links and connection codes all have a Copy button and the
  same "not shown again" wording.
- The browser script's panel says one thing at a time, in a corner, and can
  be dismissed for the page. It never marks a chapter read on arrival: only
  after the end of the chapter has been on screen for a few seconds, and
  with Undo.
- Field hints that were cut off on a phone ("Who it is for (optiona") became
  full labels above the field.

### 2026-12-02: Discover

- Each suggestion's reasons were three wrapped bullets. Now one sentence
  ("Shares the pairing X and the tag Y with Z").
- "What steers your suggestions" was below the whole browse list. Now it is
  folded directly under the suggestions, showing how many things have been
  said.
- The three steering buttons wrapped on a phone. Now they share one row.
- On a library story, steering is a labelled choice under "More"; choosing
  more or less reveals "all of it, or only its…" so narrowing is offered
  only when it means something.

### 2026-12-02: a page wider than the phone (reported from real use)

- On a real library the Discover screen lost its navigation bar: one
  80-character fandom name made a drop-down, and with it the whole page,
  twice the width of the screen. Fixed at the root (drop-downs and long words
  can no longer widen what holds them).
- Why the review missed it: the sample stories all had short, tidy names.
  The check now uses long real-world names, and fails if a page lays out
  wider than the screen or the navigation bar leaves it.
- The shelf chips scrolled sideways on a phone, hiding Finished and Dropped
  behind a gesture, against principle 9. They wrap now.

### 2026-12-02: People, and steering from finished stories

- People (running the server) is reached from Account and is not a main
  destination: it is rare, and only some accounts have it. Destructive
  actions sit behind "Manage", each asks first and says exactly what is
  erased and what is kept.
- "More like this / Less like this" was only under "More" on a library
  story. For stories that have been read or dropped it is now on the card,
  and Home asks once about anything finished in the last month, with "Not
  now".
- A story moved to Finished by hand said "Not started" and offered "Start
  reading". Finished now means read: the card says when it was finished.

### 2026-12-02: the Android app

- Reviewed from emulator screenshots of each native screen (first start,
  server unreachable) and of the web app inside it. The app adds exactly
  three things a reader meets: a one-field first-start screen, "Add to Fic
  Hoard" in the share sheet, and "This app" on the Account screen for
  switching server. Everything else is the web app, already reviewed.
- First start asks for one thing, explains where to find it, checks it, and
  says plainly when nothing answers.

Known and left for later:

- In the Android app, "Download my data" does nothing: the app's web view does
  not save files. Use a browser for now.

- Archive of Our Own chapters cannot be linked by number, so "Continue at
  chapter N" opens that story's chapter list there. The browser extension
  will be able to open the exact chapter.
- Deleting an account asks for the password in a plain browser prompt.
