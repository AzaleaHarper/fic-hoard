# Releasing

## The UI and UX check

**Required for every change to anything a person sees or touches, and for
every release.** No UI change is merged, deployed or tagged without it. New
screens and controls get their checks in the same change that adds them.

The check has two halves. Both are required.

### 1. The automatic run

    npm run test:ui

It starts a real server with an empty database and drives the web app in a
real browser, as a reader would: sign-up, adding fics, reading progress,
updates, suggestions, filters, account, privacy, sign-out, and the browser
script on sample fic pages. Screens are visited at phone
size in light and dark, and at desktop size in light and dark.

On every screen it fails the run if it finds:

- stray text shown to the reader (`null`, `undefined`, `false`, `NaN`, `[object Object]`);
- an error in the browser console;
- the page scrolling sideways;
- a control a screen reader cannot name;
- a tap target smaller than 24 x 24 CSS pixels (WCAG 2.2 AA);
- text contrast below WCAG AA (4.5:1; 3:1 for large text);
- an image without alt text.

It needs a Chromium with remote debugging (see the top of
`tests/ui/run.ts`). On every push, GitHub runs it too and attaches the
screenshots to the run.

### 2. The review

The run saves a screenshot of every screen in `tests/ui/out/`. Passing the
automatic checks does not make an interface good: whether things are where
people expect, easy to find, clearly named and pleasant to use is judged by
a person. Before the change goes out, someone goes through every screen with
the questions in [UX.md](UX.md#the-review):

- Is each thing in the right place?
- Can it be found?
- Is it clear?
- Does it behave?
- Does it hold together across sizes and themes?

What is found is fixed, or raised as an issue with the reason it was left. A
change that moves, adds or renames anything also updates "Where things live"
in UX.md.

### The Android app

Its native screens get the same review. On every change the `Android`
workflow builds the app, runs it in an emulator against a real server, checks
that a fic shared to it reaches the hoard, reads a sample fic in the
reader view (hoarding it, reaching the end of a chapter, Undo, the "Adjust text"
settings, the site's page and back, and a listing), unhoards a fic,
and keeps a screenshot of each screen. Those screenshots are looked at before a release.

What is and is not covered by automatic tests, and the checks done by hand
before a release, are listed in [TESTING.md](TESTING.md).

## Release steps

1. `npm test` and `npm run typecheck` pass.
2. The UI and UX check above passes, and the review has been done.
3. `docs/` and the README match what was built.
4. Set the version in the four `package.json` files and add the release to `CHANGELOG.md`.
5. Do the by-hand checks in [TESTING.md](TESTING.md#by-hand-before-a-release).
6. Tag `vX.Y.Z`. The release workflow publishes the release with that changelog section as its notes, and attaches the browser script and the signed Android app.

The release workflow has three jobs. `build` runs everything that comes
from npm, with no secret in reach. `android` holds the signing key, runs
nothing from npm, and refuses an app whose signing certificate is not the
project's own (by its SHA-256 fingerprint). `publish` is the only job that
may write to the repository. Every action is named by the commit it was
read at.
