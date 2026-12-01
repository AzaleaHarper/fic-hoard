# Releasing

## The UI and UX check

**Required for every change to anything a person sees or touches, and for
every release.** No UI change is merged, deployed or tagged without it. New
screens and controls get their checks in the same change that adds them.

The check has two halves. Both are required.

### 1. The automatic run

    npm run test:ui

It starts a real server with an empty database and drives the web app in a
real browser, as a reader would: sign-up, adding stories, reading progress,
updates, filters, settings, privacy, sign-out. Screens are visited at phone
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

### 2. Looking at the screens

The run saves a screenshot of every screen in `tests/ui/out/`. Someone looks
at them before the change goes out. The automatic checks cannot judge:

- wording: is each label, message and empty state clear to someone new?
- layout: is the most important thing on each screen the most visible? Is
  anything cut off, crowded or misaligned?
- flow: does each action lead where a reader would expect, with feedback?
- error states: are refusals explained in plain words, with a way forward?
- consistency between light and dark, phone and desktop.

Anything found is fixed, or written up as an issue, before release.

## Release steps

1. `npm test` and `npm run typecheck` pass.
2. The UI and UX check above passes, and the screenshots have been looked at.
3. `docs/` and the README match what was built.
4. Tag the release.
