/**
 * The small panel the script shows in a corner of a fic site. It lives in a
 * shadow root so the site's styles and ours cannot affect each other.
 */

export interface Action {
  label: string;
  run: () => void | Promise<void>;
  primary?: boolean;
}

const CSS = `
:host { all: initial; }
.box { position: fixed; right: 14px; bottom: 14px; z-index: 2147483000; max-width: min(340px, calc(100vw - 28px));
  font: 14px/1.4 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; color: #ffffff; background: #2a1f45;
  border: 1px solid #ffffff40; border-radius: 12px; box-shadow: 0 6px 24px #0007; padding: 10px 12px; }
.head { display: flex; align-items: center; gap: 8px; font-weight: 700; }
.head span { flex: 1; }
.msg { margin-top: 4px; overflow-wrap: anywhere; }
.row { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 8px; }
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
    this.box.setAttribute('role', 'status');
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
    // (Somewhere for the keyboard to stay when there is nothing left to press.)
    this.msg.tabIndex = -1;
    this.row = doc.createElement('div');
    this.row.className = 'row';
    this.box.append(head, this.msg, this.row);
    this.real = (ev) => ev.isTrusted;
    root.append(style, this.box);
    doc.documentElement.append(host);
  }

  /** A press by the reader, not one a script on the page made up. */
  private real: (ev: Event) => boolean;

  /** Show a message and, optionally, the actions that go with it. */
  show(message: string, actions: Action[] = []): void {
    // The keyboard on a button of the panel, which is about to go: it stays in the panel, on the first of what comes
    // instead (or on the message), not dropped back to the top of the page.
    const on = this.root.activeElement;
    const keep = on !== null && this.row.contains(on);
    this.msg.textContent = message;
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
            // Whatever went wrong is said, and the same buttons are there to press again.
            this.show(`That did not work: ${(e as Error).message}`, actions);
          }
          b.disabled = false;
        });
        return b;
      }),
    );
    if (keep) ((this.row.firstElementChild as HTMLElement | null) ?? this.msg).focus();
  }
}

/** Styles for the marks added next to titles on listing pages (these sit in the page itself). */
export const MARK_CSS = `
.fichoard-mark { display: inline-block; margin-left: 8px; padding: 3px 10px; min-height: 26px; box-sizing: border-box; border-radius: 999px; font: 600 12px/1.5 system-ui, sans-serif;
  background: #2a1f45; color: #ffffff; border: 1px solid #2a1f45; vertical-align: middle; white-space: nowrap; text-decoration: none; }
button.fichoard-mark { cursor: pointer; background: #ffffff; color: #2a1f45; }
button.fichoard-mark:focus-visible { outline: 3px solid #f2b441; outline-offset: 2px; }
.fichoard-mark.new { background: #237a52; border-color: #237a52; }
`;
