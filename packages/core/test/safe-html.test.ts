// The reader view's text cleaner (src/safe-html.ts), decision by decision: what it keeps, what
// it leaves behind, and where each line is drawn. A site's page goes in; only formatting comes
// out. (The pages a site really serves are tried in adapters.test.ts.)
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { parseHTML } from 'linkedom';
import { safeHtml } from '../src/index.ts';

const base = 'https://archiveofourown.org/works/1/chapters/2';

function page(html: string): Document {
  return parseHTML(`<!doctype html><html><head></head><body>${html}</body></html>`).document as unknown as Document;
}
/** `html` as a chapter's text, cleaned. */
const safe = (html: string): string => safeHtml(page(`<div id="t">${html}</div>`).querySelector('#t'), base);
/** A span with this style, cleaned: what is left of the style. */
const styled = (style: string): string => /^<span(?: style="([^"]*)")?>x<\/span>$/.exec(safe(`<span style="${style}">x</span>`))?.[1] ?? '';

test('cleaner: every kind of formatting a chapter is written in comes through as it is', () => {
  const kept = [
    'p', 'em', 'i', 'strong', 'b', 'u', 's', 'del', 'ins', 'strike', 'small', 'big', 'sub', 'sup', 'q', 'cite', 'abbr',
    'blockquote', 'pre', 'code', 'tt', 'kbd', 'ul', 'ol', 'li', 'dl', 'dt', 'dd',
    'table', 'thead', 'tbody', 'tfoot', 'tr', 'td', 'th', 'caption', 'details', 'summary', 'ruby', 'rt', 'rp', 'div', 'span', 'figure', 'figcaption', 'mark',
  ];
  for (const tag of kept) {
    const d = page('<div id="t"></div>');
    const root = d.querySelector('#t')!;
    const el = root.appendChild(d.createElement(tag));
    el.appendChild(d.createTextNode('x'));
    assert.equal(safeHtml(root, base), `<${tag}>x</${tag}>`, tag);
  }
  // As a page writes them, one inside another.
  assert.equal(
    safe('<ul><li>one <b>bold</b> <i>slanted</i></li></ul><dl><dt>term</dt><dd>meaning</dd></dl><pre><code>x = 1</code></pre><p>H<sub>2</sub>O, x<sup>2</sup>, <del>old</del> <ins>new</ins>, <q>said</q> <cite>a book</cite> <kbd>Enter</kbd> <tt>tt</tt> <small>small</small> <big>big</big> <strike>struck</strike> <mark>marked</mark></p><details><summary>More</summary><p>inside</p></details><ruby>漢<rp>(</rp><rt>kan</rt><rp>)</rp></ruby><figure><figcaption>a caption</figcaption></figure>'),
    '<ul><li>one <b>bold</b> <i>slanted</i></li></ul><dl><dt>term</dt><dd>meaning</dd></dl><pre><code>x = 1</code></pre><p>H<sub>2</sub>O, x<sup>2</sup>, <del>old</del> <ins>new</ins>, <q>said</q> <cite>a book</cite> <kbd>Enter</kbd> <tt>tt</tt> <small>small</small> <big>big</big> <strike>struck</strike> <mark>marked</mark></p><details><summary>More</summary><p>inside</p></details><ruby>漢<rp>(</rp><rt>kan</rt><rp>)</rp></ruby><figure><figcaption>a caption</figcaption></figure>',
  );
  assert.equal(
    safe('<table><caption>A table</caption><thead><tr><th>h</th></tr></thead><tbody><tr><td>c</td></tr></tbody><tfoot><tr><td>f</td></tr></tfoot></table>'),
    '<table><caption>A table</caption><thead><tr><th>h</th></tr></thead><tbody><tr><td>c</td></tr></tbody><tfoot><tr><td>f</td></tr></tfoot></table>',
  );
});

test('cleaner: a line break and a rule are written once, with nothing to close', () => {
  assert.equal(safe('<p>one<br>two</p><hr><p>three</p>'), '<p>one<br>two</p><hr><p>three</p>');
});

test('cleaner: a chapter’s own headings sit under the chapter’s title', () => {
  assert.equal(safe('<h1>a</h1><h2>b</h2><h3>c</h3><h4>d</h4><h5>e</h5><h6>f</h6>'), '<h3>a</h3><h3>b</h3><h3>c</h3><h4>d</h4><h5>e</h5><h6>f</h6>');
});

test('cleaner: what is not formatting loses its wrapping and keeps its words', () => {
  assert.equal(safe('<section><article><p>one</p></article></section><nav>two</nav><custom-thing>three</custom-thing><label>four</label>'), '<p>one</p>twothreefour');
});

test('cleaner: what can act, or is no part of the text, is left out with everything inside it', () => {
  const dropped = [
    'script', 'style', 'frame', 'object', 'embed', 'form', 'input', 'button', 'select', 'option', 'textarea', 'noscript',
    'svg', 'math', 'source', 'track', 'link', 'meta', 'template', 'canvas', 'head', 'title', 'base',
  ];
  for (const tag of dropped) {
    // (Made by hand, not read from a page: some of these hold nothing when a page is read, and
    // one a script filled afterwards is to be left out all the same.)
    const d = page('<div id="t"><p>before</p><p>after</p></div>');
    const root = d.querySelector('#t')!;
    const el = d.createElement(tag);
    el.appendChild(d.createElement('p')).appendChild(d.createTextNode('gone'));
    root.insertBefore(el, root.lastChild);
    assert.equal(safeHtml(root, base), '<p>before</p><p>after</p>', tag);
  }
  assert.equal(safe('<p>a</p><form action="/x"><p>typed <input name="n" value="v"> <button>Send</button></p></form><object data="/o"><p>fallback</p></object><p>b</p>'), '<p>a</p><p>b</p>');
});

test('cleaner: nothing to clean is no text, and what is around the text is trimmed', () => {
  assert.equal(safeHtml(null, base), '');
  assert.equal(safeHtml(undefined, base), '');
  assert.equal(safe('\n   <p>x</p>\n   '), '<p>x</p>');
  // A note the page's writer left in its source is no part of the text.
  assert.equal(safe('<p>a<!-- not shown -->b</p><!-- nor this -->'), '<p>ab</p>');
});

test('cleaner: text is text, whatever it looks like', () => {
  assert.equal(safe('<p>1 &lt; 2 &gt; 1 &amp; so on: &lt;script&gt;alert(1)&lt;/script&gt;</p>'), '<p>1 &lt; 2 &gt; 1 &amp; so on: &lt;script&gt;alert(1)&lt;/script&gt;</p>');
  assert.equal(safe('<img src="/a.png" alt=\'the "quoted" &lt;one&gt; &amp; co\'>'), '<img src="https://archiveofourown.org/a.png" alt="the &quot;quoted&quot; &lt;one&gt; &amp; co" loading="lazy">');
  assert.equal(safe('<span title=\'a "b" &lt;c&gt;\'>x</span>'), '<span title="a &quot;b&quot; &lt;c&gt;">x</span>');
  // A picture that cannot be shown leaves its description, as text.
  assert.equal(safe('<p><img alt="a &lt;b&gt; picture"></p>'), '<p>a &lt;b&gt; picture</p>');
});

test('cleaner: a word explained when pointed at keeps its explanation, in one line; nothing else has one', () => {
  assert.equal(safe('<span title="  one \n\t  two   three ">x</span>'), '<span title="one two three">x</span>');
  assert.equal(safe('<abbr title="as soon as possible">ASAP</abbr><font title="t">f</font>'), '<abbr title="as soon as possible">ASAP</abbr><span title="t">f</span>');
  assert.equal(safe('<p title="t">x</p><em title="t">y</em><div title="t">z</div><td title="t">c</td>'), '<p>x</p><em>y</em><div>z</div><td>c</td>');
  assert.equal(safe('<span title="   ">x</span>'), '<span>x</span>');
});

test('cleaner: a link leads where the page’s would, by http or https, or is its words alone', () => {
  assert.equal(safe('<a href="/works/9">r</a>'), '<a href="https://archiveofourown.org/works/9">r</a>');
  assert.equal(safe('<a href="http://example.org/x?a=1&amp;b=2">h</a>'), '<a href="http://example.org/x?a=1&amp;b=2">h</a>');
  assert.equal(safe('<a href="  https://example.org/x  "><em>e</em></a>'), '<a href="https://example.org/x"><em>e</em></a>');
  // No address, an empty one, a place in the same page (however it is spaced), no address at all.
  for (const none of ['<a>t</a>', '<a name="n1">t</a>', '<a href="">t</a>', '<a href="#n1">t</a>', '<a href="  #n1">t</a>', '<a href="https://[not an address">t</a>', '<a href="mailto:someone@example.org">t</a>']) assert.equal(safe(none), 't', none);
});

test('cleaner: a picture is shown from where the page holds its address, by https', () => {
  assert.equal(safe('<img data-original="/o.png" src="/blank.gif" alt="o">'), '<img src="https://archiveofourown.org/o.png" alt="o" loading="lazy">');
  assert.equal(safe('<img data-url="/u.png" src="/blank.gif" alt="u">'), '<img src="https://archiveofourown.org/u.png" alt="u" loading="lazy">');
  assert.equal(safe('<img data-src="/s.png" data-original="/o.png" data-url="/u.png" src="/blank.gif" alt="s">'), '<img src="https://archiveofourown.org/s.png" alt="s" loading="lazy">');
  // An address held back that is empty is none: the next one is the picture's.
  assert.equal(safe('<img data-src="" src="/real.png" alt="r">'), '<img src="https://archiveofourown.org/real.png" alt="r" loading="lazy">');
  // Only the way to the picture is made https: an address inside its address is left as written.
  assert.equal(safe('<img src="http://example.org/a.png?from=http://example.org/b" alt="a">'), '<img src="https://example.org/a.png?from=http://example.org/b" alt="a" loading="lazy">');
  assert.equal(safe('<img src="https://example.org/a.png?from=http://example.org/b" alt="a">'), '<img src="https://example.org/a.png?from=http://example.org/b" alt="a" loading="lazy">');
  // A space of any kind around an address is no part of it.
  assert.equal(safe('<img src="&nbsp;https://example.org/p.png&nbsp;" alt="p">'), '<img src="https://example.org/p.png" alt="p" loading="lazy">');
  // Nobody described it; nothing to show and nothing said of it.
  assert.equal(safe('<img src="/a.png">'), '<img src="https://archiveofourown.org/a.png" alt="" loading="lazy">');
  assert.equal(safe('<p>a<img>b<img src="https://[not an address" alt="pic">c<img src="data:image/png;base64,AAAA">d</p>'), '<p>abpiccd</p>');
});

test('cleaner: something embedded becomes the way to it; an advertisement becomes nothing', () => {
  assert.equal(safe('<iframe src="http://www.example.org/v/1"></iframe>'), '<p class="embed"><a href="http://www.example.org/v/1">example.org</a></p>');
  assert.equal(safe('<video src="https://videos.example.org/a.mp4?x=1&amp;y=2">not shown</video>'), '<p class="embed"><a href="https://videos.example.org/a.mp4?x=1&amp;y=2">videos.example.org</a></p>');
  assert.equal(safe('<audio controls><source src="/sounds/a.ogg" type="audio/ogg">not played</audio>'), '<p class="embed"><a href="https://archiveofourown.org/sounds/a.ogg">archiveofourown.org</a></p>');
  // "www." is left off the front of a name, and is part of it anywhere else.
  assert.equal(safe('<iframe src="https://media.www.example.org/x"></iframe>'), '<p class="embed"><a href="https://media.www.example.org/x">media.www.example.org</a></p>');
  // Nothing it could lead to: nothing, with what was inside it.
  for (const none of ['<video>no address</video>', '<audio><p>no source</p></audio>', '<iframe src="javascript:alert(1)"></iframe>', '<iframe src="data:text/html,x"></iframe>', '<iframe></iframe>']) assert.equal(safe(`<p>a</p>${none}<p>b</p>`), '<p>a</p><p>b</p>', none);
  // An advertiser's machine, by its name or under its name; not a name that only looks like it.
  for (const advert of ['https://doubleclick.net/x', 'https://ad.doubleclick.net/x', 'https://pagead2.googlesyndication.com/x', 'https://static.criteo.net/x', 'https://CRITEO.COM/x']) assert.equal(safe(`<iframe src="${advert}"></iframe>`), '', advert);
  assert.equal(safe('<iframe src="https://doubleclick.net.example.org/x"></iframe>'), '<p class="embed"><a href="https://doubleclick.net.example.org/x">doubleclick.net.example.org</a></p>');
  assert.equal(safe('<iframe src="https://notdoubleclick.net/x"></iframe>'), '<p class="embed"><a href="https://notdoubleclick.net/x">notdoubleclick.net</a></p>');
});

test('cleaner: a colour is one that can be seen, written one of the ways a site writes it', () => {
  for (const seen of [
    '#abc', '#a1b2c3', 'red', 'rebeccapurple',
    'rgb(10,20,30)', 'rgb( 10 , 20 , 30 )', 'rgb(1 2 3)', 'rgb(10%, 20%, 30%)', 'rgb(12.5, 0.5, 255)',
    'hsl(120,50%,50%)', 'hsl( 120 , 50% , 50% )', 'hsl(1 5% 5%)', 'hsl(120deg, 50%, 50%)', 'hsl(12.5, 0.5%, 100%)',
  ]) assert.equal(styled(`color:${seen}`), `color:${seen}`, seen);
  assert.equal(styled('color: #ABCDEF'), 'color:#abcdef');
  assert.equal(styled('COLOR: RGB(1, 2, 3)'), 'color:rgb(1, 2, 3)');
  assert.equal(styled('background-color: #FFEEDD'), 'background-color:#ffeedd');
  assert.equal(styled('color: red !important'), 'color:red');
  assert.equal(styled('color: red !IMPORTANT;background-color:blue!important'), 'color:red;background-color:blue');
  for (const not of [
    // Not all of it is a colour.
    'x#abc', '#abcd', '#ab', '#abcdefg', 'url(x)red', 'rgb(1,2)', 'rgb(1,2,3,4)', 'rgb(a,b,c)', 'hsl(1,2,3)', 'hsl(120,50,50%)', 'expression(alert(1))', 'ab', 'averyveryverylongwordindeed', 'red blue', '',
    // A way of saying "no colour", or "whatever is there".
    'inherit', 'initial', 'unset', 'revert', 'transparent', 'currentcolor', 'CurrentColor', 'canvas', 'canvastext', 'field', 'fieldtext', 'buttonface', 'buttontext', 'linktext', 'visitedtext', 'activetext', 'highlight', 'highlighttext', 'graytext', 'mark', 'marktext', 'selecteditem', 'selecteditemtext', 'accentcolor', 'accentcolortext',
  ]) assert.equal(styled(`color:${not}`), '', not);
  // Only those words themselves: a word that begins or ends as one of them is a word of its own.
  assert.equal(styled('color:fieldmouse'), 'color:fieldmouse');
  assert.equal(styled('color:bookmark'), 'color:bookmark');
  // <font color>, with space around it; and only <font> has one.
  assert.equal(safe('<font color=" Red ">x</font><font color="transparent">y</font><font>z</font>'), '<span style="color:red">x</span><span>y</span><span>z</span>');
  assert.equal(safe('<span color="red" size="5">x</span><p color="red" size="7">y</p>'), '<span>x</span><p>y</p>');
});

test('cleaner: a size is kept as so many times the reader’s own, between 0.6 and 3', () => {
  for (const [said, kept] of [
    ['xx-small', '0.6em'], ['x-small', '0.7em'], ['small', '0.85em'], ['smaller', '0.85em'], ['medium', '1em'], ['large', '1.2em'], ['larger', '1.2em'], ['x-large', '1.5em'], ['xx-large', '2em'], ['X-Large', '1.5em'],
    ['24px', '1.5em'], ['18pt', '1.5em'], ['150%', '1.5em'], ['1.5em', '1.5em'], ['1.5rem', '1.5em'], ['24PX', '1.5em'], ['13px', '0.81em'], ['12.5pt', '1.04em'],
    // No smaller than 0.6 and no larger than 3.
    ['1px', '0.6em'], ['9.6px', '0.6em'], ['0.004em', '0.6em'], ['48px', '3em'], ['100px', '3em'], ['1000%', '3em'],
  ] as const) assert.equal(styled(`font-size: ${said}`), `font-size:${kept}`, said);
  for (const not of ['0px', '0', '..px', 'huge', '12', 'x12px', '12pxx', '12 px', '1e3px', '-12px', '12vw', 'calc(100px)']) assert.equal(styled(`font-size:${not}`), '', not);
  assert.equal(styled('font-size: 24px !important'), 'font-size:1.5em');
  // <font size>: 1 to 7 as browsers draw them, or steps from the usual 3; nothing else.
  const font = (size: string) => safe(`<font size="${size}">x</font>`);
  for (const [size, kept] of [['1', '0.63em'], ['2', '0.82em'], ['3', '1em'], ['4', '1.13em'], ['5', '1.5em'], ['6', '2em'], ['7', '3em'], ['+1', '1.13em'], ['-2', '0.63em'], ['+9', '3em'], ['-9', '0.63em'], ['0', '0.63em'], ['9', '3em'], [' 5 ', '1.5em']] as const) {
    assert.equal(font(size), `<span style="font-size:${kept}">x</span>`, size);
  }
  for (const not of ['55', 'a5', '5a', '+', '', 'five', '1.5']) assert.equal(font(not), '<span>x</span>', not);
  // One size to a thing: the first that is said.
  assert.equal(safe('<font size="5" style="font-size: 10px">x</font>'), '<span style="font-size:1.5em">x</span>');
  assert.equal(styled('font-size: 24px; font-size: 48px'), 'font-size:1.5em');
});

test('cleaner: weight, slant, lines and small capitals are kept; every other style is left behind', () => {
  for (const weight of ['bold', 'bolder', 'normal', '100', '400', '700', '900']) assert.equal(styled(`font-weight:${weight}`), `font-weight:${weight}`, weight);
  assert.equal(styled('FONT-WEIGHT: BOLD'), 'font-weight:bold');
  for (const not of ['950', '1000', '000', 'a00', '70', 'xbold', 'boldx', 'lighter', 'bold bold']) assert.equal(styled(`font-weight:${not}`), '', not);
  for (const slant of ['italic', 'normal', 'oblique']) assert.equal(styled(`font-style:${slant}`), `font-style:${slant}`, slant);
  assert.equal(styled('Font-Style: ITALIC'), 'font-style:italic');
  for (const not of ['xitalic', 'italicx', 'fancy', 'oblique 10deg', '700']) assert.equal(styled(`font-style:${not}`), '', not);
  for (const line of ['underline', 'line-through', 'none', 'overline', 'underline line-through', 'overline underline', 'line-through overline']) assert.equal(styled(`text-decoration:${line}`), `text-decoration:${line}`, line);
  assert.equal(styled('text-decoration-line: UNDERLINE'), 'text-decoration:underline');
  for (const not of ['blink', 'xunderline', 'underlinex', 'underline blink', 'underline  overline', 'underline none', 'underline red']) assert.equal(styled(`text-decoration:${not}`), '', not);
  assert.equal(styled('font-variant: Small-Caps'), 'font-variant:small-caps');
  for (const not of ['xsmall-caps', 'small-capsx', 'normal', 'all-small-caps']) assert.equal(styled(`font-variant:${not}`), '', not);
  // What a value means depends on what it is said of: said of something else, it is nothing.
  for (const other of ['quotes: bold', 'quotes: 700', 'quotes: italic', 'quotes: underline', 'quotes: small-caps', 'quotes: red', 'quotes: 24px', 'font-variant: italic', 'font-weight: italic', 'font-style: bold', 'font-style: underline', 'text-decoration: small-caps', 'text-decoration-line: bold']) assert.equal(styled(other), '', other);
  // A part of a style that says nothing of anything is passed over, and the rest is read.
  assert.equal(styled('colorx'), '');
  assert.equal(styled('color'), '');
  assert.equal(styled(';;color:red;;'), 'color:red');
  assert.equal(styled(':red;color:blue'), 'color:blue');
  assert.equal(styled('position:fixed;color:red;top:0;font-weight:bold;background:url(x);font-style:italic;display:none;text-decoration:underline;opacity:0;font-variant:small-caps;font-size:2em;background-color:#fff'), 'color:red;font-weight:bold;font-style:italic;text-decoration:underline;font-variant:small-caps;font-size:2em;background-color:#fff');
});

test('cleaner: text set to the middle, to the right or to both edges stays so; the usual left is not said', () => {
  assert.equal(safe('<p align="RIGHT">r</p><p align="justify">j</p><p align="Center">c</p><p align="left">l</p><p align="">n</p>'), '<p class="ta-right">r</p><p class="ta-justify">j</p><p class="ta-center">c</p><p>l</p><p>n</p>');
  assert.equal(safe('<p style="text-align:center">c</p><p style="text-align: right">r</p><p style="color:red;TEXT-ALIGN : Justify">j</p><p style="text-align:left">l</p><p style="text-align:start">s</p>'), '<p class="ta-center">c</p><p class="ta-right">r</p><p class="ta-justify" style="color:red">j</p><p>l</p><p>s</p>');
  // What the element says of itself comes before what its style says.
  assert.equal(safe('<div align="center" style="text-align:right">x</div>'), '<div class="ta-center">x</div>');
  assert.equal(safe('<center>old <b>way</b></center><center style="text-align:right">still the middle</center>'), '<div class="ta-center">old <b>way</b></div><div class="ta-center">still the middle</div>');
});

test('cleaner: which way the letters run is kept, said one of three ways', () => {
  assert.equal(safe('<p dir="RTL">a</p><p dir="ltr">b</p><span dir="Auto">c</span><p>d</p>'), '<p dir="rtl">a</p><p dir="ltr">b</p><span dir="auto">c</span><p>d</p>');
  for (const not of ['rtlx', 'xrtl', 'right', '', 'rtl ltr']) assert.equal(safe(`<p dir="${not}">x</p>`), '<p>x</p>', not);
});

test('cleaner: where a list starts, and how far a cell reaches: small whole numbers, where they belong', () => {
  const ol = (start: string) => safe(`<ol start="${start}"><li>x</li></ol>`);
  for (const kept of ['1', '4', '100000']) assert.equal(ol(kept), `<ol start="${kept}"><li>x</li></ol>`, kept);
  for (const not of ['0', '-3', '1.5', '100001', 'four', '', '1e999']) assert.equal(ol(not), '<ol><li>x</li></ol>', not);
  assert.equal(safe('<ol><li>x</li></ol>'), '<ol><li>x</li></ol>');
  const cell = (tag: string, said: string) => safe(`<table><tr><${tag} ${said}>c</${tag}></tr></table>`).replace(/^<table><tr>|<\/tr><\/table>$/g, '');
  assert.equal(cell('td', 'colspan="2" rowspan="3"'), '<td colspan="2" rowspan="3">c</td>');
  assert.equal(cell('th', 'colspan="50" rowspan="1"'), '<th colspan="50" rowspan="1">c</th>');
  assert.equal(cell('td', 'rowspan="50"'), '<td rowspan="50">c</td>');
  assert.equal(cell('td', 'colspan="51" rowspan="0"'), '<td>c</td>');
  assert.equal(cell('th', 'colspan="2.5" rowspan="many"'), '<th>c</th>');
  assert.equal(cell('td', ''), '<td>c</td>');
  // Said of anything else, they are nothing.
  assert.equal(safe('<ul start="3"><li colspan="2" rowspan="2">x</li></ul><p start="3" colspan="2">y</p>'), '<ul><li>x</li></ul><p>y</p>');
  assert.equal(cell('td', 'start="3"'), '<td>c</td>');
  assert.equal(safe('<ol colspan="2" rowspan="2"><li>x</li></ol>'), '<ol><li>x</li></ol>');
});

test('cleaner: a box with nothing in it leaves no gap; nothing else is taken for empty', () => {
  assert.equal(safe('<p>a<span></span>b</p>'), '<p>ab</p>');
  assert.equal(safe('<p>a</p><div></div><div> \t\n\r\f </div><p>b</p>'), '<p>a</p><p>b</p>');
  assert.equal(safe('<p>a</p><div><span><script>x()</script></span></div><p>b</p>'), '<p>a</p><p>b</p>');
  // A paragraph holding a space, a quote holding nothing, an empty cell: each is as written.
  assert.equal(safe('<p> </p><blockquote></blockquote><table><tr><td></td><td>x</td></tr></table><p></p>'), '<p> </p><blockquote></blockquote><table><tr><td></td><td>x</td></tr></table><p></p>');
  assert.equal(safe('<div>x</div><div>&nbsp;</div><span> </span>'), '<div>x</div><div>\u00a0</div><span> </span>');
});
