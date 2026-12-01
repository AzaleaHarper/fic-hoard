/**
 * The small panel the script shows in a corner of a story site. It lives in a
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
button.x { min-width: 36px; padding: 0; border-color: transparent; font-size: 18px; }
input { font: inherit; width: 100%; box-sizing: border-box; margin-top: 8px; padding: 8px; border-radius: 8px; border: 1px solid #ffffff66; background: #ffffff; color: #1f1a2e; }
button:focus-visible, input:focus-visible { outline: 3px solid #f2b441; outline-offset: 2px; }
`;

export class Panel {
  private box: HTMLElement;
  private msg: HTMLElement;
  private row: HTMLElement;
  private extra: HTMLElement;

  constructor(doc: Document) {
    const host = doc.createElement('div');
    host.id = 'fichoard-panel';
    const root = host.attachShadow({ mode: 'open' });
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
    close.textContent = '×';
    close.setAttribute('aria-label', 'Hide Fic Hoard on this page');
    close.addEventListener('click', () => host.remove());
    head.append(title, close);
    this.msg = doc.createElement('div');
    this.msg.className = 'msg';
    this.extra = doc.createElement('div');
    this.row = doc.createElement('div');
    this.row.className = 'row';
    this.box.append(head, this.msg, this.extra, this.row);
    root.append(style, this.box);
    doc.documentElement.append(host);
  }

  /** Show a message and, optionally, the actions that go with it. */
  show(message: string, actions: Action[] = []): void {
    this.msg.textContent = message;
    this.extra.replaceChildren();
    this.setActions(actions);
  }

  /** Ask for one line of text (the connection code). */
  ask(message: string, label: string, submitLabel: string, onSubmit: (value: string) => void): void {
    this.msg.textContent = message;
    const input = this.box.ownerDocument.createElement('input');
    input.placeholder = label;
    input.setAttribute('aria-label', label);
    input.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter') onSubmit(input.value);
    });
    this.extra.replaceChildren(input);
    this.setActions([{ label: submitLabel, primary: true, run: () => onSubmit(input.value) }]);
    input.focus();
  }

  private setActions(actions: Action[]): void {
    this.row.replaceChildren(
      ...actions.map((a) => {
        const b = this.box.ownerDocument.createElement('button');
        b.textContent = a.label;
        if (a.primary) b.className = 'primary';
        b.addEventListener('click', () => void a.run());
        return b;
      }),
    );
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
