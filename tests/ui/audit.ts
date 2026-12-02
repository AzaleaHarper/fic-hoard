/**
 * UX checks that run inside the page on every screen the suite visits.
 * `AUDIT` is source text evaluated in the browser; it returns a list of
 * problems, each a short sentence. An empty list means the screen passed.
 *
 * Checked:
 *  - stray text: "null", "undefined", "false", "NaN", "[object Object]" shown to the reader
 *  - sideways scrolling of the page (content wider than the screen)
 *  - controls without a name a screen reader can announce
 *  - tap targets smaller than 24 x 24 CSS pixels (WCAG 2.2 AA "Target Size")
 *  - text contrast below WCAG AA (4.5:1, or 3:1 for large text)
 *  - images without alt text (decorative images use alt="")
 *  - a one-line button narrower than its own words (text against or over its edge)
 */
export const AUDIT = String.raw`(() => {
  const issues = [];
  const visible = (el) => {
    if (!el.getClientRects().length) return false;
    for (let e = el; e; e = e.parentElement) {
      const s = getComputedStyle(e);
      if (s.visibility === 'hidden' || s.display === 'none' || Number(s.opacity) === 0) return false;
      if (e.tagName === 'DETAILS' && !e.open && el !== e && !el.closest('summary')) return false;
    }
    return true;
  };
  const describe = (el) => {
    const t = (el.getAttribute('aria-label') || el.textContent || el.getAttribute('placeholder') || '').trim().replace(/\s+/g, ' ').slice(0, 40);
    return '<' + el.tagName.toLowerCase() + (el.className && typeof el.className === 'string' ? '.' + el.className.split(' ')[0] : '') + '>' + (t ? ' "' + t + '"' : '');
  };

  // --- stray text ---------------------------------------------------------
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  const textNodes = [];
  for (let n; (n = walker.nextNode()); ) if (n.textContent.trim() && visible(n.parentElement)) textNodes.push(n);
  for (const n of textNodes) {
    const t = n.textContent.trim();
    if (/^(null|undefined|false|true|NaN|\[object Object\])$/.test(t) || /\b(undefined|NaN|\[object Object\])\b/.test(t)) issues.push('stray text "' + t.slice(0, 30) + '" in ' + describe(n.parentElement));
  }

  // --- sideways scrolling ----------------------------------------------------
  const doc = document.scrollingElement;
  if (doc.scrollWidth > doc.clientWidth + 1) issues.push('page scrolls sideways: content is ' + doc.scrollWidth + 'px wide on a ' + doc.clientWidth + 'px screen');

  // --- names and tap targets ---------------------------------------------------
  for (const el of document.querySelectorAll('button, a[href], input, select, textarea, summary')) {
    if (!visible(el)) continue;
    const labelled = el.getAttribute('aria-label') || el.getAttribute('title') || (el.id && document.querySelector('label[for="' + el.id + '"]')) || el.closest('label');
    const named = ['INPUT', 'SELECT', 'TEXTAREA'].includes(el.tagName) ? labelled : labelled || el.textContent.trim();
    if (!named) issues.push('no accessible name: ' + describe(el));
    const inlineLink = el.tagName === 'A' && getComputedStyle(el).display === 'inline' && el.parentElement.textContent.trim() !== el.textContent.trim();
    const r = el.getBoundingClientRect();
    if (!inlineLink && (r.width < 24 || r.height < 24)) issues.push('tap target ' + Math.round(r.width) + 'x' + Math.round(r.height) + 'px (minimum 24x24): ' + describe(el));
  }
  // --- words that do not fit their button ----------------------------------------
  // A one-line button squeezed by its row keeps its words (they do not wrap) and loses its
  // padding: the text ends up against the border or over it. Measured against a copy of the
  // button left to take the width it wants, in the same place, so the same rules apply to it.
  for (const el of document.querySelectorAll('button, a.button, .chip, nav a')) {
    if (!visible(el) || getComputedStyle(el).whiteSpace !== 'nowrap') continue;
    const copy = el.cloneNode(true);
    copy.removeAttribute('id');
    copy.style.cssText = 'position: absolute; visibility: hidden; flex: none; width: max-content; min-width: 0; max-width: none;';
    el.parentElement.appendChild(copy);
    const wants = copy.getBoundingClientRect().width;
    copy.remove();
    const has = el.getBoundingClientRect().width;
    if (wants > has + 1) issues.push('words do not fit: ' + describe(el) + ' is ' + Math.round(has) + 'px wide and needs ' + Math.round(wants) + 'px');
  }
  for (const img of document.querySelectorAll('img')) if (visible(img) && !img.hasAttribute('alt')) issues.push('image without alt text: ' + img.getAttribute('src'));

  // --- contrast ---------------------------------------------------------------
  const parse = (s) => {
    const m = /rgba?\(([^)]+)\)/.exec(s);
    if (!m) return null;
    const p = m[1].split(/[\s,\/]+/).filter(Boolean).map(Number);
    return { rgb: p.slice(0, 3), a: p.length > 3 ? p[3] : 1 };
  };
  const over = (top, a, under) => top.map((c, i) => c * a + under[i] * (1 - a));
  const background = (el) => {
    const layers = [];
    for (let e = el; e; e = e.parentElement) {
      const c = parse(getComputedStyle(e).backgroundColor);
      if (c && c.a > 0) {
        layers.push(c);
        if (c.a >= 1) break;
      }
    }
    let base = [255, 255, 255];
    for (const l of layers.reverse()) base = over(l.rgb, l.a, base);
    return base;
  };
  const lum = (rgb) => {
    const f = (c) => ((c /= 255) <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
    return 0.2126 * f(rgb[0]) + 0.7152 * f(rgb[1]) + 0.0722 * f(rgb[2]);
  };
  const seen = new Set();
  for (const n of textNodes) {
    const el = n.parentElement;
    if (seen.has(el) || el.closest('[disabled]')) continue;
    seen.add(el);
    const s = getComputedStyle(el);
    const fg = parse(s.color);
    if (!fg) continue;
    let alpha = fg.a;
    for (let e = el; e; e = e.parentElement) alpha *= Number(getComputedStyle(e).opacity);
    const bg = background(el);
    const colour = over(fg.rgb, alpha, bg);
    const [hi, lo] = [lum(colour), lum(bg)].sort((x, y) => y - x);
    const ratio = (hi + 0.05) / (lo + 0.05);
    const px = parseFloat(s.fontSize);
    const large = px >= 24 || (px >= 18.66 && Number(s.fontWeight) >= 700);
    const need = large ? 3 : 4.5;
    if (ratio < need - 0.05) issues.push('low contrast ' + ratio.toFixed(2) + ':1 (needs ' + need + ':1): ' + describe(el));
  }
  return issues;
})()`;
