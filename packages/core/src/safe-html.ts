/**
 * A chapter's text, made safe to show in a reader's own view.
 *
 * What comes back is formatting and nothing else: paragraphs, emphasis, quotes, lists,
 * headings, rules, tables, pictures and links, and the things writers do with a site's
 * formatting buttons: coloured, larger or smaller, underlined, struck-through, centred text.
 * Scripts, style sheets, forms, frames and every attribute or style that is not on the short
 * lists below are left behind, so the text can be laid out in the reader's chosen type and
 * colours, and so that nothing in it can act. Something embedded (a video) becomes a link to it.
 */

const KEEP = new Set([
  'p', 'br', 'hr', 'em', 'i', 'strong', 'b', 'u', 's', 'del', 'ins', 'strike', 'small', 'big', 'sub', 'sup', 'q', 'cite', 'abbr',
  'blockquote', 'pre', 'code', 'tt', 'kbd', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'ul', 'ol', 'li', 'dl', 'dt', 'dd',
  'table', 'thead', 'tbody', 'tfoot', 'tr', 'td', 'th', 'caption', 'details', 'summary', 'ruby', 'rt', 'rp', 'a', 'img', 'div', 'span', 'center', 'font', 'figure', 'figcaption', 'mark', 'acronym',
]);
/** Dropped with everything inside them. */
const DROP = new Set([
  'script', 'style', 'frame', 'object', 'embed', 'form', 'input', 'button', 'select', 'option', 'textarea', 'noscript',
  'svg', 'math', 'source', 'track', 'link', 'meta', 'template', 'canvas', 'head', 'title', 'base',
]);
const VOID = new Set(['br', 'hr', 'img']);
/** Chapter text uses h1-h6 for its own headings; in a reader view they sit under the chapter's title. */
const HEADING: Record<string, string> = { h1: 'h3', h2: 'h3', h3: 'h3', h4: 'h4', h5: 'h5', h6: 'h6' };

const escapeText = (s: string): string => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const clean1 = (s: string | null | undefined): string => (s ?? '').replace(/\s+/g, ' ').trim();
const escapeAttr = (s: string): string => escapeText(s).replace(/"/g, '&quot;');

function link(href: string | null, base: string, schemes: string[]): string | null {
  if (!href) return null;
  try {
    const u = new URL(href.trim(), base);
    return schemes.includes(u.protocol) ? u.toString() : null;
  } catch {
    return null;
  }
}

/** A colour that can be seen: no way of writing "see-through" is on the list. */
const COLOUR = /^(#[0-9a-f]{3}|#[0-9a-f]{6}|rgb\(\s*[\d.]+%?\s*[,\s]\s*[\d.]+%?\s*[,\s]\s*[\d.]+%?\s*\)|hsl\(\s*[\d.]+(deg)?\s*[,\s]\s*[\d.]+%\s*[,\s]\s*[\d.]+%\s*\)|[a-z]{3,20})$/i;
const NOT_A_COLOUR = /^(inherit|initial|unset|revert|transparent|currentcolor|canvas|canvastext|field|fieldtext|buttonface|buttontext|linktext|visitedtext|activetext|highlight|highlighttext|graytext|mark|marktext|selecteditem|selecteditemtext|accentcolor|accentcolortext)$/i;
/** <font size="1".."7">, as browsers draw them. */
const FONT_SIZES = ['0.63em', '0.82em', '1em', '1.13em', '1.5em', '2em', '3em'];

/** A size a writer chose, kept relative to the reader's own size and within reason. */
function size(value: string): string | null {
  const v = value.trim().toLowerCase();
  const named: Record<string, string> = { 'xx-small': '0.6em', 'x-small': '0.7em', small: '0.85em', smaller: '0.85em', medium: '1em', large: '1.2em', larger: '1.2em', 'x-large': '1.5em', 'xx-large': '2em' };
  if (named[v]) return named[v]!;
  const m = /^([\d.]+)(px|pt|em|rem|%)$/.exec(v);
  if (!m) return null;
  const n = Number(m[1]);
  // Sites set their text at about 16px / 12pt: a writer's "24px" means half as big again.
  const em = m[2] === 'px' ? n / 16 : m[2] === 'pt' ? n / 12 : m[2] === '%' ? n / 100 : n;
  return Number.isFinite(em) && em > 0 ? `${Math.min(3, Math.max(0.6, Math.round(em * 100) / 100))}em` : null;
}

/**
 * The few things a writer's own styling may say. Everything else in a style is dropped.
 * `sized` says something around this already changed the size: sizes are relative, so one
 * inside another would multiply, and the limit on each would be no limit at all.
 */
function styling(el: Element, sized: boolean): string {
  const out: string[] = [];
  const colour = (prop: string, value: string | null | undefined) => {
    const v = (value ?? '').trim();
    if (v && COLOUR.test(v) && !NOT_A_COLOUR.test(v)) out.push(`${prop}:${v.toLowerCase()}`);
  };
  const fontSize = (s: string | null | undefined) => {
    if (s && !sized && !out.some((d) => d.startsWith('font-size:'))) out.push(`font-size:${s}`);
  };
  if (el.tagName.toLowerCase() === 'font') {
    colour('color', el.getAttribute('color'));
    // size="5" is a size; size="+2" and "-1" are steps from the usual one (3).
    const said = /^([+-]?)(\d)$/.exec((el.getAttribute('size') ?? '').trim());
    if (said) fontSize(FONT_SIZES[Math.min(7, Math.max(1, said[1] ? 3 + Number(said[1] + said[2]) : Number(said[2]))) - 1]);
  }
  for (const decl of (el.getAttribute('style') ?? '').split(';')) {
    const at = decl.indexOf(':');
    if (at < 0) continue;
    const prop = decl.slice(0, at).trim().toLowerCase();
    const value = decl.slice(at + 1).replace(/!important/i, '').trim();
    if (prop === 'color' || prop === 'background-color') colour(prop, value);
    else if (prop === 'font-size') fontSize(size(value));
    else if (prop === 'font-weight' && /^(bold|bolder|normal|[1-9]00)$/i.test(value)) out.push(`font-weight:${value.toLowerCase()}`);
    else if (prop === 'font-style' && /^(italic|normal|oblique)$/i.test(value)) out.push(`font-style:${value.toLowerCase()}`);
    else if ((prop === 'text-decoration' || prop === 'text-decoration-line') && /^(underline|line-through|none|overline)( (underline|line-through|overline))?$/i.test(value)) out.push(`text-decoration:${value.toLowerCase()}`);
    else if (prop === 'font-variant' && /^small-caps$/i.test(value)) out.push('font-variant:small-caps');
  }
  return out.join(';');
}

/** Centred or right-aligned text is part of how a fic is written (scene breaks, letters, verse). */
function alignment(el: Element): string | null {
  const said = (el.getAttribute('align') ?? /text-align\s*:\s*([a-z]+)/i.exec(el.getAttribute('style') ?? '')?.[1] ?? '').toLowerCase();
  if (el.tagName.toLowerCase() === 'center') return 'center';
  return said === 'center' || said === 'right' || said === 'justify' ? said : null;
}

export interface SafeHtmlOptions {
  /** Elements matching this selector are left out, with everything inside them. */
  skip?: string;
}

/** Hosts that serve advertisements into a page, not something a writer embedded. */
const ADVERT = /(^|\.)(googlesyndication\.com|doubleclick\.net|googleadservices\.com|google-analytics\.com|adnxs\.com|amazon-adsystem\.com|taboola\.com|outbrain\.com|criteo\.(com|net)|pubmatic\.com|rubiconproject\.com|adsrvr\.org)$/i;

/** The inside of `root` as safe HTML text. `base` is the page's address, for links and pictures. */
export function safeHtml(root: Element | null | undefined, base: string, options: SafeHtmlOptions = {}): string {
  if (!root) return '';
  const walk = (node: Node, sized = false): string => {
    if (node.nodeType === 3) return escapeText(node.textContent ?? '');
    if (node.nodeType !== 1) return '';
    const el = node as Element;
    const tag = el.tagName.toLowerCase();
    if (DROP.has(tag) || (options.skip && el.matches(options.skip))) return '';
    let within = sized;
    const inside = (): string => [...el.childNodes].map((c) => walk(c, within)).join('');
    if (tag === 'iframe' || tag === 'video' || tag === 'audio') {
      // Something embedded cannot be shown in a view that runs nothing; the way to it can.
      const src = link(el.getAttribute('src') ?? el.querySelector('source')?.getAttribute('src') ?? null, base, ['https:', 'http:']);
      // An advertisement the site slipped between two paragraphs is not part of the fic.
      if (!src || ADVERT.test(new URL(src).hostname)) return '';
      return `<p class="embed"><a href="${escapeAttr(src)}">${escapeText(new URL(src).hostname.replace(/^www\./, ''))}</a></p>`;
    }
    if (!KEEP.has(tag)) return inside();
    if (tag === 'img') {
      // Sites often hold the real address back until the picture scrolls into view.
      const src = [el.getAttribute('data-src'), el.getAttribute('data-original'), el.getAttribute('data-url'), el.getAttribute('src')]
        .map((v) => link(v, base, ['https:', 'http:'])).find(Boolean)?.replace(/^http:/, 'https:');
      return src ? `<img src="${escapeAttr(src)}" alt="${escapeAttr(el.getAttribute('alt') ?? '')}" loading="lazy">` : escapeText(el.getAttribute('alt') ?? '');
    }
    if (tag === 'a') {
      // A link to another place in the same chapter (a footnote and its way back) has nowhere to
      // go in a view that is not the page: its words stay, as words.
      const said = (el.getAttribute('href') ?? '').trim();
      const href = said.startsWith('#') ? null : link(said, base, ['https:', 'http:']);
      return href ? `<a href="${escapeAttr(href)}">${inside()}</a>` : inside();
    }
    const out = tag === 'center' ? 'div' : tag === 'font' ? 'span' : tag === 'acronym' ? 'abbr' : (HEADING[tag] ?? tag);
    const align = alignment(el);
    const style = styling(el, sized);
    if (style.includes('font-size:')) within = true;
    // A word the writer explains when it is pointed at (a translation, usually): kept, and shown beside it.
    const title = out === 'span' || out === 'abbr' ? clean1(el.getAttribute('title')) : '';
    const dir = /^(rtl|ltr|auto)$/i.exec(el.getAttribute('dir') ?? '')?.[0].toLowerCase();
    // A list that starts at 4, a cell across two columns: small whole numbers, and nothing else.
    const count = (name: string, max: number): string => {
      const n = Number(el.getAttribute(name));
      return Number.isInteger(n) && n >= 1 && n <= max ? ` ${name}="${n}"` : '';
    };
    const numbers = out === 'ol' ? count('start', 100_000) : out === 'td' || out === 'th' ? count('colspan', 50) + count('rowspan', 50) : '';
    const open = `<${out}${align ? ` class="ta-${align}"` : ''}${style ? ` style="${escapeAttr(style)}"` : ''}${title ? ` title="${escapeAttr(title)}"` : ''}${dir ? ` dir="${dir}"` : ''}${numbers}>`;
    if (VOID.has(tag)) return open;
    const held = inside();
    // A box left with nothing in it (it held an advertisement, usually) would only be a gap in the
    // text. But a span holding a space is the space between two words, and a box holding a
    // non-breaking space is a gap the writer made.
    const hollow = out === 'span' ? held === '' : out === 'div' && /^[ \t\n\r\f]*$/.test(held);
    return hollow ? '' : `${open}${held}</${out}>`;
  };
  return [...root.childNodes].map((c) => walk(c)).join('').trim();
}
