# Releasing

## The UI and UX check

**Required for every change to anything a person sees or touches, and for
every release.** No UI change is merged, deployed or tagged without it. New
screens and controls get their checks in the same change that adds them.

The check has two halves. Both are required.

### 1. The automatic run

    bash apps/app/tool/check.sh

It runs every test of the app. The app's screens are driven as a reader
would drive them, against a stand-in for the server that is held to the
real server's answers: first start and sign-up, adding fics, reading
progress, updates, suggestions, filters, account, privacy, sign-out, and the
reader. Then every screen is shown at phone size and in a wide window, in
light and in dark.

On every screen it fails the run if it finds:

- stray text shown to the reader (`null`, `NaN`, a value's own name);
- a control a screen reader cannot name;
- a tap target smaller than 48 x 48 (Android's guideline) or 44 x 44 (iOS's);
- text contrast below WCAG AA (4.5:1; 3:1 for large text);
- words that do not fit their button, chip or tab, or a short choice cut short;
- a picture of the app's own that is neither described nor marked as decoration;
- in what a screen reader is told: other things folded inside a progress bar, a
  switch or a picture (a browser then says nothing of them), something to
  press inside something else to press, words told before something they
  are drawn under (the titles of a form's parts as one name, ahead of the
  form), or a button or a link it is given no way to press (a fuller name
  put in place of all the button says takes its press with the rest);
- somewhere the keyboard stops that a screen reader is not told it can be,
  or that has no name: Tab moves on and nothing is said, and in a browser
  the keyboard is, to the browser, still where it was;
- a box to type into that is no name and no password, handed to whatever
  fills in forms (a phone's password manager is then asked about a search
  or a note, and a browser is left a form of the framework's in the page,
  with a "Submit" and a copy of the box), or a box for a name or a password
  outside a form that is done with once it has been used;
- a chip that is only ever pressed, told as the framework tells a chip: to
  a browser every chip is a tick box, ticked or not, and this one is never
  ticked (a button drawn as a chip says what it is itself);
- something on a card told to a screen reader before the card's title: the
  framework tells a card by where things lie on it, column by column, and
  a fic's squares, what is new on it and a button at its far edge came
  before the title that says which fic they are of;
- the same name on things to press on two cards: down a list every card
  has the same buttons, and someone going from button to button is told
  which fic each is of by its name alone ("More for The Long Way Round");
- anything laid out past the edge of what holds it.

And in a wide window, where cards lie two side by side, Tab is pressed all
the way round every screen. It fails the run if Tab does not come round to
where it started, does not move on from somewhere (a list builds only what
is near the screen: what Tab would go to next may no longer be there), or
leaves a card and comes back to it.

On every push GitHub runs it too, and with it: the app built for a browser
and used in one (`npm run test:web`; a test fails if the page throws or logs
an error, and one reads a fic's card as the browser itself hands it to a
screen reader), the browser script on sample fic pages (`npm run test:script`),
and the app on emulated phones (`apps/app/tool/device-test.sh`).

### 2. The review

The run saves a picture of every screen in `apps/app/build/screens/`, drawn
in the letters a phone has; GitHub attaches them to the run (`screens`),
with pictures of the browser script's panel (`script-pictures`) and what the
emulated phones showed. Passing the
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

### On a phone

On every change the app is built and run on emulated phones (Android 15, and
Android 8, the oldest it installs on) against a real server and invented
fic pages: first start and sign-in, a chapter read to its end in the reader
view, the site's page and back, a fic shared to the app, a fic link opened
with it, and the app installed over the one before it, as its update.

What is and is not covered by automatic tests, and the checks done by hand
before a release, are listed in [TESTING.md](TESTING.md).

## Release steps

1. `npm test` and `npm run typecheck` pass.
2. `node apps/server/tool/base-images.ts` says that each image the server's image is built on is as its tag is today. If one has moved on, the same with `--write` puts what it is now into the `Dockerfile`: commit that first, so that everything below is done on it.
3. The UI and UX check above passes, and the review has been done.
4. `docs/` and the README match what was built. (The README's pictures are held to it by the automatic run: it fails when a screen they show has changed, until `bash apps/app/tool/readme-pictures.sh` takes the new ones. Read again what the README says each one shows.)
5. Set the version in the four `package.json` files (the root, `apps/server`, `packages/core`, `packages/content`) and in `apps/app/pubspec.yaml` as `X.Y.Z+B`, where the build number B is X×10000 + Y×100 + Z (0.17.0+1700): phones compare it, so it must always grow. Add a `## X.Y.Z` section to `CHANGELOG.md`. A release that changes the database's layout (a new step in `MIGRATIONS`, `apps/server/src/db.ts`) says so there in a line that starts `- **Database:** layout N`, N being the number of steps: what the layout adds, that the server makes it on its first start, keeping a copy of the database as it was, and which release cannot open it after that (README, "Upgrading and going back"). `npm test` fails without the line, and so the release does. A step added between releases puts the line in a section above the last release's, `## Unreleased` until the version is set.
6. Do the by-hand checks in [TESTING.md](TESTING.md#by-hand-before-a-release).
7. Push to main and let CI pass (both the App and the Managers runs).
8. Tag that commit `vX.Y.Z`. The release workflow publishes the release with that changelog section as its notes, and attaches the browser script and the signed Android app: one file for each kind of processor, `fic-hoard-X.Y.Z-arm64-v8a.apk` (nearly every phone), `-armeabi-v7a.apk` (older, 32-bit phones) and `-x86_64.apk` (emulators and PCs), each with only the code its kind can run.

The release workflow has five jobs. `gate` comes first and stops the
release unless this commit's App and Managers runs ended in success (it
waits for runs still going; a run cancelled by a later push is not a pass;
where the monthly run, or one started by hand, came after the push's, it is
that one that counts),
and unless the version is the same in the tag, the app (build number
included), the four `package.json` files and `CHANGELOG.md`. `build` runs everything that comes
from npm, and `app` builds the Android app, a file for each kind of
processor; neither has a secret in reach
(no job's checkout keeps the token it was fetched with).
`android` holds the signing key, builds nothing, and signs every file of the
app (`apps/app/tool/sign-apks.sh`). It refuses a file whose signing
certificate is not the project's own (by its SHA-256 fingerprint), one that
holds the code of another kind of processor than its own, and one whose
version or build number is not the release's: every file has the same build
number, the one the version gives, because phones compare it. A kind that
was not built, or one built that the script does not know, fails the
release.
`publish` is the only job that may write to the repository, and attaches
every file of the app or fails (`.github/release-app.sh`). Every action is
named by the commit it was read at, with its release beside it (a test
refuses a tag alone). What a build fetches is held to what it
was when it was written down: packages to the lock files (`npm ci`,
`flutter pub get --enforce-lockfile`), Gradle to its checksum, and in the
server's image the images it is built on to their digests and Flutter to
the commit its version is (a version's tag that has been moved is
refused). The app is built with no Gradle cache, so nothing left behind by
other runs is built into it. On this repository a missing signing key fails
the release (a fork, with none, releases only the browser script).
