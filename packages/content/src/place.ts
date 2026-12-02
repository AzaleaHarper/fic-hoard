/**
 * Where a reader is inside a chapter's text, measured the same way wherever it is asked: by
 * the browser script, and by the page reader the Android app runs in a site's page.
 */

/**
 * How far through the text the screen is, 0 to 1: 0 with the start of the text at the top of
 * the screen, 1 with its end at the bottom. -1 when that cannot be said (no text, or not drawn).
 */
export function through(text: Element | null, view: Window): number {
  if (!text) return -1;
  const r = text.getBoundingClientRect();
  if (!r.height) return -1;
  const range = r.height - view.innerHeight;
  return range <= 0 ? 0 : Math.max(0, Math.min(1, -r.top / range));
}

/** Take the page to that far through the text. */
export function goTo(text: Element, view: Window, to: number): void {
  if (!(to >= 0 && to <= 1)) return;
  const r = text.getBoundingClientRect();
  view.scrollTo(0, view.scrollY + r.top + to * Math.max(0, r.height - view.innerHeight));
}
