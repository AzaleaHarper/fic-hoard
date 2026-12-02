/** Collapse whitespace and trim. */
export function clean(s: string | null | undefined): string {
  return (s ?? '').replace(/\s+/g, ' ').trim();
}

/** "12,345" / "12 345" / "12.345" (thousands) -> 12345. Undefined when no digits. */
export function parseCount(s: string | null | undefined): number | undefined {
  const digits = (s ?? '').replace(/[^\d]/g, '');
  return digits ? Number(digits) : undefined;
}

/** Text of every element matching `selector` under `root`, cleaned, without blanks or repeats. */
export function texts(root: ParentNode, selector: string): string[] {
  const out: string[] = [];
  for (const el of ownAll(root, selector)) {
    const t = clean(el.textContent);
    if (t && !out.includes(t)) out.push(t);
  }
  return out;
}

const MONTHS = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

/** "04 Mar 2024" -> "2024-03-04"; an ISO date passes through. Undefined when unparseable. */
export function toIsoDate(s: string | null | undefined): string | undefined {
  const t = clean(s);
  const iso = /^(\d{4})-(\d{2})-(\d{2})/.exec(t);
  if (iso) return realDay(`${iso[1]}-${iso[2]}-${iso[3]}`);
  const dmy = /^(\d{1,2}) ([A-Za-z]{3})[a-z]* (\d{4})$/.exec(t);
  if (dmy) {
    const m = MONTHS.indexOf(dmy[2]!.toLowerCase());
    if (m >= 0) return realDay(`${dmy[3]}-${String(m + 1).padStart(2, '0')}-${dmy[1]!.padStart(2, '0')}`);
  }
  return undefined;
}

/** A date only if the calendar has it: "2024-13-45" is nothing. */
function realDay(day: string): string | undefined {
  const t = Date.parse(`${day}T00:00:00Z`);
  return Number.isFinite(t) && new Date(t).toISOString().slice(0, 10) === day ? day : undefined;
}

/** Unix seconds -> "YYYY-MM-DD" (UTC). Undefined for a number that is not a moment in a four-digit year. */
export function unixToIsoDate(seconds: number): string | undefined {
  const d = new Date(seconds * 1000);
  const year = d.getUTCFullYear();
  return Number.isFinite(year) && year >= 1970 && year <= 9999 ? d.toISOString().slice(0, 10) : undefined;
}

/** The first element under `root` matching `selector` that is the site's own: not inside text a writer typed. */
export function own(root: ParentNode, selector: string): Element | null {
  for (const el of root.querySelectorAll(selector)) if (isOwn(root, el)) return el;
  return null;
}

/** Every such element. */
export function ownAll(root: ParentNode, selector: string): Element[] {
  return [...root.querySelectorAll(selector)].filter((el) => isOwn(root, el));
}

/**
 * Sites let writers use some HTML, with class names, in their text, notes and summaries
 * (all of it inside a box with the class "userstuff"). Anything found in there is the writer's,
 * however much it looks like part of the page.
 */
function isOwn(root: ParentNode, el: Element): boolean {
  // (The box itself is the site's; what is inside it is the writer's.)
  const box = el.parentElement?.closest('.userstuff');
  return !box || box === root || ((root as Node).nodeType !== 9 && box.contains(root as Node));
}

/** "3/?" -> {posted: 3, planned: null}; "12/12" -> {posted: 12, planned: 12}. */
export function parseChapters(s: string | null | undefined): { posted?: number; planned?: number | null } {
  const m = /([\d,]+)\s*\/\s*([\d,]+|\?)/.exec(clean(s));
  if (!m) return {};
  return { posted: parseCount(m[1]), planned: m[2] === '?' ? null : parseCount(m[2]) };
}

/** Resolve a possibly relative href against the page URL. */
export function absUrl(href: string | null | undefined, base: string): string | undefined {
  if (!href) return undefined;
  try {
    return new URL(href, base).toString();
  } catch {
    return undefined;
  }
}

const BLOCKS = new Set(['p', 'div', 'li', 'blockquote', 'ul', 'ol', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'hr']);

/**
 * An author's summary as plain text. Paragraphs become blank lines and line breaks stay;
 * all markup is dropped. `skip` leaves out matching elements (a site's own additions inside
 * the same box). Long summaries are cut at `max` characters. Undefined when there is nothing.
 */
export function prose(el: Element | null | undefined, opts: { skip?: string; max?: number } = {}): string | undefined {
  if (!el) return undefined;
  const parts: string[] = [];
  const walk = (node: Node): void => {
    for (const child of node.childNodes) {
      if (child.nodeType === 3) parts.push((child.textContent ?? '').replace(/\s+/g, ' '));
      else if (child.nodeType === 1) {
        const e = child as Element;
        const tag = e.tagName.toLowerCase();
        if (opts.skip && e.matches(opts.skip)) continue;
        if (tag === 'br') parts.push('\n');
        else {
          const block = BLOCKS.has(tag);
          if (block) parts.push('\n\n');
          walk(e);
          if (block) parts.push('\n\n');
        }
      }
    }
  };
  walk(el);
  const text = parts.join('').replace(/ *\n */g, '\n').replace(/\n{3,}/g, '\n\n').replace(/ {2,}/g, ' ').trim();
  const max = opts.max ?? 3000;
  return text ? (text.length > max ? `${text.slice(0, max - 1).trimEnd()}…` : text) : undefined;
}
