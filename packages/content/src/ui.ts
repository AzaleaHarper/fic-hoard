/**
 * The small panel the script shows in a corner of a fic site. It lives in a
 * shadow root so the site's styles and ours cannot affect each other.
 */

export interface Action {
  label: string;
  run: () => void | Promise<void>;
  primary?: boolean;
}

/** A box to tick, shown between what the panel says and its buttons: something the buttons then also do. */
export interface Tick {
  label: string;
  /** Whether it is ticked: the reader's doing, and read when one of the buttons is pressed. */
  on: boolean;
}

const CSS = `
:host { all: initial; }
.box { position: fixed; right: 14px; bottom: 14px; z-index: 2147483000; max-width: min(340px, calc(100vw - 28px));
  max-height: min(40vh, calc(100vh - 28px)); overflow: auto; box-sizing: border-box;
  font: 14px/1.4 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; color: #ffffff; background: #2a1f45;
  border: 1px solid #ffffff40; border-radius: 12px; box-shadow: 0 6px 24px #0007; padding: 10px 12px; }
.head { display: flex; align-items: center; gap: 8px; font-weight: 700; }
.head span { flex: 1; }
.msg { margin-top: 4px; overflow-wrap: anywhere; }
.row { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 8px; }
.tick { display: flex; align-items: center; gap: 8px; min-height: 36px; margin-top: 6px; cursor: pointer; }
.tick[hidden] { display: none; }
.tick input { flex: none; width: 20px; height: 20px; margin: 0; accent-color: #f2b441; cursor: pointer; }
.tick input:focus-visible { outline: 3px solid #f2b441; outline-offset: 2px; }
button { font: inherit; min-height: 36px; padding: 6px 12px; border-radius: 9px; border: 1px solid #ffffff66; background: transparent; color: #ffffff; cursor: pointer; }
button.primary { background: #ffffff; color: #2a1f45; border-color: #ffffff; font-weight: 600; }
button.x { padding: 4px 10px; border-color: transparent; text-decoration: underline; }
button:disabled { opacity: 0.6; cursor: default; }
button:focus-visible { outline: 3px solid #f2b441; outline-offset: 2px; }
`;

export class Panel {
  private box: HTMLElement;
  private msg: HTMLElement;
  private row: HTMLElement;
  private tick: HTMLLabelElement;
  private root: ShadowRoot;

  /**
   * `open` is for tests, which need to look inside (they still have to press for real). In use the panel is closed to the page it
   * sits in: the site's scripts cannot read it or reach its buttons.
   */
  constructor(doc: Document, open = false) {
    doc.getElementById('fichoard-panel')?.remove();
    const host = doc.createElement('div');
    host.id = 'fichoard-panel';
    const root = host.attachShadow({ mode: open ? 'open' : 'closed' });
    this.root = root;
    const style = doc.createElement('style');
    style.textContent = CSS;
    this.box = doc.createElement('div');
    this.box.className = 'box';
    // A part of the page with a name, in English whatever the site's language is. Only what it says is told as it changes
    // (the message below): with the whole box told, every change read out its name and each of its buttons again.
    this.box.setAttribute('role', 'region');
    this.box.setAttribute('aria-label', 'Fic Hoard');
    this.box.lang = 'en';
    const head = doc.createElement('div');
    head.className = 'head';
    const title = doc.createElement('span');
    title.textContent = 'Fic Hoard';
    const close = doc.createElement('button');
    close.className = 'x';
    close.textContent = 'Hide';
    close.title = 'Hide Fic Hoard on this page. Your reading is still tracked.';
    close.addEventListener('click', (ev) => { if (ev.isTrusted) host.remove(); });
    head.append(title, close);
    this.msg = doc.createElement('div');
    this.msg.className = 'msg';
    this.msg.setAttribute('role', 'status');
    // (Somewhere for the keyboard to stay when there is nothing left to press.)
    this.msg.tabIndex = -1;
    this.tick = doc.createElement('label');
    this.tick.className = 'tick';
    this.tick.hidden = true;
    // (A press on its words ticks the box: not one a script on the page made up.)
    this.tick.addEventListener('click', (ev) => {
      if (!ev.isTrusted) ev.preventDefault();
    });
    this.row = doc.createElement('div');
    this.row.className = 'row';
    this.box.append(head, this.msg, this.tick, this.row);
    this.real = (ev) => ev.isTrusted;
    root.append(style, this.box);
    doc.documentElement.append(host);
  }

  /** A press by the reader, not one a script on the page made up. */
  private real: (ev: Event) => boolean;

  /** Show a message and, optionally, the actions that go with it, and a box to tick before choosing among them. */
  show(message: string, actions: Action[] = [], tick?: Tick): void {
    // The keyboard on a button of the panel, which is about to go: it stays in the panel, on the first of what comes
    // instead (or on the message), not dropped back to the top of the page.
    const on = this.root.activeElement;
    const keep = on !== null && (this.row.contains(on) || this.tick.contains(on));
    this.msg.textContent = message;
    this.tick.hidden = !tick;
    this.tick.replaceChildren();
    if (tick) {
      const doc = this.box.ownerDocument;
      const input = doc.createElement('input');
      input.type = 'checkbox';
      input.checked = tick.on;
      // Ticked by the reader only: a press a script on the page made up changes nothing.
      input.addEventListener('click', (ev) => {
        if (!this.real(ev)) return ev.preventDefault();
        tick.on = input.checked;
      });
      const text = doc.createElement('span');
      text.textContent = tick.label;
      this.tick.append(input, text);
    }
    this.row.replaceChildren(
      ...actions.map((a) => {
        const b = this.box.ownerDocument.createElement('button');
        b.textContent = a.label;
        if (a.primary) b.className = 'primary';
        b.addEventListener('click', async (ev) => {
          if (!this.real(ev) || b.disabled) return;
          b.disabled = true;
          try {
            await a.run();
          } catch (e) {
            // Whatever went wrong is said, and the same buttons are there to press again (with the box as it was ticked).
            this.show(`That did not work: ${(e as Error).message}`, actions, tick);
          }
          b.disabled = false;
        });
        return b;
      }),
    );
    if (keep) ((tick ? this.tick.querySelector('input') : null) ?? (this.row.firstElementChild as HTMLElement | null) ?? this.msg).focus();
  }
}

/**
 * A mark to put by a listed fic. What it says is in a shadow root of its own, closed to the page it sits in: the site's
 * scripts, and those of whoever advertises there, cannot read which shelf a fic is on or how far it has been read, and cannot
 * tell a fic that is hoarded from one that is not by anything written on the mark. What they can see is that a mark is there
 * and how much room it takes. (`open` is for tests, as with the panel.)
 */
export function makeMark(doc: Document, inner: HTMLElement, open = false): HTMLElement {
  const host = doc.createElement('span');
  host.className = 'fichoard-mark';
  const root = host.attachShadow({ mode: open ? 'open' : 'closed' });
  const style = doc.createElement('style');
  style.textContent = MARK_CSS;
  inner.classList.add('mark');
  // (In English, whatever the site's language is.)
  inner.lang = 'en';
  root.append(style, inner);
  return host;
}

/** The mark drawn by a listed fic before, if there is one: where [putMark] put it. */
export function markBy(anchor: Element): Element | null {
  const link = anchor.closest('a');
  if (!link) return anchor.querySelector('.fichoard-mark');
  // (One drawn inside the link, by an older script still on the page, counts too.)
  const next = link.nextElementSibling;
  return next?.classList.contains('fichoard-mark') ? next : link.querySelector('.fichoard-mark');
}

/**
 * Puts a mark by a listed fic, where the site's adapter says its title is. Where that is a link (FanFiction.Net's title is
 * one), the mark goes after the link, not into it: inside, a screen reader reads it as part of the title, and a button there
 * is a thing to press inside another, which nothing says which is meant.
 */
export function putMark(anchor: Element, mark: Element): void {
  const link = anchor.closest('a');
  if (link) link.after(mark);
  else anchor.append(mark);
}

/** The "+ Hoard" button's name, to a screen reader going from button to button: which fic it hoards. */
export const hoardName = (title: string | undefined): string => (title ? `+ Hoard: ${title}` : '+ Hoard');

/** Styles for the marks added next to titles on listing pages: each mark's own, the site's styles and these not touching. */
const MARK_CSS = `
:host { all: initial; display: inline-block; margin-left: 8px; vertical-align: middle; }
.mark { display: inline-block; margin: 0; padding: 3px 10px; min-height: 26px; box-sizing: border-box; border-radius: 999px; font: 600 12px/1.5 system-ui, sans-serif;
  background: #2a1f45; color: #ffffff; border: 1px solid #2a1f45; white-space: nowrap; text-decoration: none; }
button.mark { cursor: pointer; background: #ffffff; color: #2a1f45; }
button.mark:focus-visible { outline: 3px solid #f2b441; outline-offset: 2px; }
.mark.new { background: #237a52; border-color: #237a52; }
`;
