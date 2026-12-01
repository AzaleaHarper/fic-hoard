# Changelog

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
- Each story opens where you left off (FanFiction.net by chapter; Archive of
  Our Own at its chapter list).
- Add by link, or from a phone's share sheet once installed.
- Private ratings and notes.
- Works on phones and desktops, light and dark.

**Sites**
- Archive of Our Own and FanFiction.net.

**Not in this release**
- The browser extension and userscript (automatic progress while reading).
- The Android app.
- Recommendations and stats.
- The server checking sites for updates by itself: updates arrive through
  clients that observe story pages.
