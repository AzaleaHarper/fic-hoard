// What a site's page says a chapter is, made into the only thing the
// reader view draws. The page is not trusted, so nothing here leans on the
// page script having made the markup safe first.

// The markup here is written as a page has it: a space between two pieces
// of a string would be a space in what is read.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:convert';

import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/infrastructure/reader/chapter_reader.dart';
import 'package:flutter_test/flutter_test.dart';

final Uri _chapter = Uri.parse(
  'https://archiveofourown.org/works/1/chapters/2',
);

String _read(String markup) =>
    outline(blocksFrom(markup, base: _chapter)).trimRight();

String _answer({
  Object? site = 'ao3',
  Object? title = 'A Study in Rain',
  Object? authors = const ['someone'],
  Object? here = 3,
  Object? of = 12,
  Object? parts = const [
    {'title': 'Chapter 3: Rain', 'html': '<p>It rained.</p>'},
  ],
  Object? prev = 'https://archiveofourown.org/works/1/chapters/1',
  Object? next = 'https://archiveofourown.org/works/1/chapters/3',
}) => jsonEncode({
  'site': site,
  'title': title,
  'authors': authors,
  'here': here,
  'of': of,
  'parts': parts,
  'prev': prev,
  'next': next,
});

void main() {
  group('the writing in a chapter', () {
    test('what the page script hands over comes out as written', () {
      // The page script's own answer for its unsafe sample page: the
      // expected string of 'the reader view's text is made safe' in
      // packages/core/test/adapters.test.ts.
      const markup =
          '<p style="color:red">Plain &amp; <em>stressed</em> and '
          '<strong>strong</strong>.</p>'
          '<p class="ta-center">* * *</p>'
          '<div class="ta-center">centred the old way</div>'
          '<p>A <a href="https://archiveofourown.org/works/9">relative '
          'link</a>, a bad link, <img src="https://example.org/a.png" '
          'alt="a picture" loading="lazy">, <img '
          'src="https://example.org/lazy.jpg" alt="lazy" loading="lazy"> and '
          'a plain picture name.</p>'
          '<p class="embed"><a href="https://www.example.org/embed/1">'
          'example.org</a></p>'
          '<h3>A heading</h3>'
          '<blockquote><p>quoted</p></blockquote>'
          '<span style="color:#00aa00;font-size:1.5em"><p>shown text</p>'
          '</span>'
          '<p><span style="font-size:1.5em;text-decoration:underline;'
          'font-weight:bold">big underlined</span> <span title="a '
          'translation">mot</span> <u>u</u> <s>s</s></p>';

      expect(_read(markup), '''
p: {#ff0000: Plain & }{i #ff0000: stressed}{#ff0000:  and }{b #ff0000: strong}{#ff0000: .}
p(centre): * * *
line(centre): centred the old way
p: A {-> https://archiveofourown.org/works/9: relative link}, a bad link, [picture https://example.org/a.png "a picture"], [picture https://example.org/lazy.jpg "lazy"] and a plain picture name.
elsewhere https://www.example.org/embed/1
h3: A heading
quote
  p: quoted
p: {x1.5 #00aa00: shown text}
p: {w700 u x1.5: big underlined} {= a translation: mot} {u: u} {s: s}''');
    });

    test('spaces run together as a browser runs them, and the ones a writer '
        'kept stay', () {
      expect(
        _read('<p>  one\n   two <em> three </em>  four  </p>'),
        'p: one two {i: three }four',
      );
      expect(_read('<p>a&nbsp;&nbsp;b</p>'), 'p: a  b');
      expect(_read('<p>\n</p>\n<p> </p>'), '');
    });

    test('a line end ends the line; one at the very end adds nothing; a '
        'paragraph of nothing else is the empty line it was meant as', () {
      expect(_read('<p>one<br>two<br></p>'), 'p: one⏎two');
      expect(outline(blocksFrom('<p><br></p>', base: _chapter)), 'p: \u00A0\n');
    });

    test('words with nothing around them are paragraphs of their own', () {
      expect(
        _read('loose <b>words</b><p>a paragraph</p>more<div>boxed</div>'),
        'line: loose {b: words}\np: a paragraph\nline: more\nline: boxed',
      );
    });

    test('where a block says its lines sit, what is inside it sits there '
        'too', () {
      expect(
        _read(
          '<div class="ta-right"><p>one</p><p class="ta-center">two</p>'
          'three</div><p>four</p>',
        ),
        'p(right): one\np(centre): two\nline(right): three\np: four',
      );
      expect(_read('<center>old</center>'), 'line(centre): old');
      expect(_read('<p class="ta-justify">j</p>'), 'p(justified): j');
    });

    test("the writing's own direction is kept; left to the words, it is "
        'that of the first letter', () {
      expect(
        _read(
          '<p dir="rtl">שלום</p><p dir="LTR">a</p><p dir="auto">b</p>'
          '<p dir="auto">“שלום” a</p><p dir="auto">12 — 34</p>',
        ),
        'p(rtl): שלום\np(ltr): a\np(ltr): b\np(rtl): “שלום” a\np: 12 — 34',
      );
    });

    test('a direction given to a list, a table or a box is that of '
        'everything in it', () {
      expect(
        _read(
          '<ul dir="rtl"><li>אחת</li></ul>'
          '<div dir="rtl">שלום<blockquote>ציטוט</blockquote></div>'
          '<table dir="rtl" class="ta-right"><tr><td>א</td></tr></table>',
        ),
        'group(rtl)\n  •\n    line(rtl): אחת\n'
        'group(rtl)\n  line(rtl): שלום\n  quote\n    line(rtl): ציטוט\n'
        'group(rtl)\n  grid\n    row\n      cell\n'
        '        line(right rtl): א',
      );
    });

    test('words in a line that run their own way are kept together', () {
      final read = blocksFrom(
        '<p>the word <span dir="rtl">שלום!</span> means peace, '
        '<span dir="auto">and</span> <bdo dir="ltr">so</bdo></p>',
        base: _chapter,
      );
      final text = (read.single as Paragraph).text
          .map((piece) => (piece as Words).text)
          .join();
      expect(text.runes.map((rune) => rune.toRadixString(16)), [
        ...'the word '.runes.map((rune) => rune.toRadixString(16)),
        '2067',
        ...'שלום!'.runes.map((rune) => rune.toRadixString(16)),
        '2069',
        ...' means peace, '.runes.map((rune) => rune.toRadixString(16)),
        '2068',
        ...'and'.runes.map((rune) => rune.toRadixString(16)),
        '2069',
        ...' '.runes.map((rune) => rune.toRadixString(16)),
        '2066',
        ...'so'.runes.map((rune) => rune.toRadixString(16)),
        '2069',
      ]);
      // Only which way words would run, and no words: nothing.
      expect(_read('<span dir="rtl"><p>שלום</p></span>'), 'p: שלום');
    });

    test('every way of setting words', () {
      expect(
        _read(
          '<p><i>i</i><cite>c</cite><b>b</b><ins>n</ins><del>d</del>'
          '<strike>k</strike><small>s</small><big>g</big><sub>l</sub>'
          '<sup>r</sup><code>c</code><tt>t</tt><kbd>k</kbd><mark>m</mark>'
          '<abbr title="  for   example ">e.g.</abbr></p>',
        ),
        'p: {i: i}{i: c}{b: b}{u: n}{s: d}{s: k}{x0.85: s}{x1.2: g}{sub: l}'
        '{sup: r}{code: c}{code: t}{code: k}{mark: m}{= for example: e.g.}',
      );
    });

    test('what a style says is kept where it is one of the few things a '
        'writer may say', () {
      expect(
        _read(
          '<p><span style="font-style:italic">a</span>'
          '<span style="font-weight:700">b</span>'
          '<span style="text-decoration:underline line-through">c</span>'
          '<span style="text-decoration:overline">d</span>'
          '<span style="font-variant:small-caps">e</span>'
          '<span style="background-color:#ff0">f</span>'
          '<span style="COLOR: RGB(0, 128, 255) !important">g</span>'
          '<span style="color:hsl(120, 100%, 25%)">h</span>'
          '<span style="color:rebeccapurple">i</span>'
          '<b><span style="font-weight:normal">j</span></b>'
          '<i><span style="font-style:normal">k</span></i></p>',
        ),
        'p: {i: a}{w700: b}{u s: c}{o: d}{sc: e}{on#ffff00: f}{#0080ff: g}'
        '{#008000: h}{#663399: i}{w400: j}k',
      );
    });

    test('how heavy letters are: a number is that number, "bolder" a step '
        'up from what is around it, and what a style says is in place of '
        'what the thing is of itself', () {
      expect(
        _read(
          '<p><span style="font-weight:300">a<b>b</b></span>'
          '<span style="font-weight:500">c</span>'
          '<span style="font-weight:900">d</span>'
          '<b>e<b>f</b></b>'
          '<span style="font-weight:bolder">g</span>'
          '<b style="font-weight:bolder">h</b>'
          '<span style="font-weight:lighter">i</span>'
          '<span style="font-weight:950">j</span></p>',
        ),
        'p: {w300: a}{w300 b: b}{w500: c}{w900: d}{b: e}{b2: f}{b: g}{b: h}ij',
      );
      const how = How(weight: 300, bolder: 1);
      expect(how.weightIn(400), 400);
      expect(const How(bolder: 1).weightIn(300), 400);
      expect(const How(bolder: 1).weightIn(400), 700);
      expect(const How(bolder: 1).weightIn(500), 700);
      expect(const How(bolder: 1).weightIn(700), 900);
      expect(const How(bolder: 2).weightIn(300), 700);
      expect(const How(weight: 400).weightIn(700), 400);
      expect(const How().weightIn(500), 500);
    });

    test('a line said not to be there is taken from under a link, from '
        'under and through what has one of itself; lines from what is '
        'around stay', () {
      expect(
        _read(
          '<p><a href="https://example.org/a" style="text-decoration:none">a'
          '</a><a href="https://example.org/b">b<span '
          'style="text-decoration:none">c</span></a>'
          '<u style="text-decoration:none">d</u>'
          '<s style="text-decoration:overline">e</s>'
          '<u>f<span style="text-decoration:none">g</span></u>'
          '<a href="https://example.org/h" '
          'style="text-decoration:underline">h</a></p>',
        ),
        'p: {-> https://example.org/a bare: a}{-> https://example.org/b: b}'
        '{-> https://example.org/b: c}'
        'd{o: e}{u: f}{u: g}{u -> https://example.org/h bare: h}',
      );
    });

    test('and nothing else it says is', () {
      expect(
        _read(
          '<p><span style="position:fixed;top:0;font-size:900px;'
          'color:rgba(0,0,0,0);background-color:transparent;'
          'background:url(https://tracker.example/x.png);'
          'color:expression(alert(1));font-size:1e9em;font-size:-2em;'
          'font-family:Evil;display:none;opacity:0">plain</span></p>',
        ),
        'p: plain',
      );
    });

    test('a size is against the text around it, and never past how small or '
        'large text may be', () {
      expect(
        _read(
          '<p><span style="font-size:2em">a<small>b</small></span>'
          '<span style="font-size:99em">c</span>'
          '<span style="font-size:0.1em">d</span>'
          '<span style="font-size:1em">e</span></p>',
        ),
        'p: {x2.0: a}{x1.7: b}{x3.0: c}{x0.6: d}e',
      );
    });

    test('headings are never larger than the chapter title above them', () {
      expect(
        _read('<h1>a</h1><h2>b</h2><h4 class="ta-center">c</h4><h6>d</h6>'),
        'h3: a\nh3: b\nh4(centre): c\nh6: d',
      );
    });

    test('lists, with where a numbered one starts', () {
      expect(
        _read(
          '<ul><li>one</li><li><p>two</p><ul><li>inner</li></ul></li></ul>'
          '<ol start="4"><li>four</li><li>five</li></ol>'
          '<ol start="-3"><li>bad start</li></ol><ul> </ul>',
        ),
        '•\n  line: one\n•\n  p: two\n  •\n    line: inner\n'
        '4.\n  line: four\n5.\n  line: five\n1.\n  line: bad start',
      );
    });

    test('a list written between the items of a list (and anything else '
        'that is) is set in with them, with no mark or number; an item '
        'with nothing in it still has its number', () {
      expect(
        _read(
          '<ol><li>one</li><ol><li>inner</li></ol>between<li></li>'
          '<li>three</li></ol>',
        ),
        '1.\n  line: one\n-\n  1.\n    line: inner\n  line: between\n'
        '2.\n3.\n  line: three',
      );
    });

    test('terms and their meanings', () {
      expect(
        _read('<dl><dt>Term</dt><dd>What it means.</dd></dl>'),
        'group(apart)\n  line: Term\n  inset\n    line: What it means.',
      );
    });

    test('text set as typed keeps its spaces and line ends', () {
      expect(
        _read('<pre>  one\n    two\n</pre><pre>\n \n</pre>'),
        'verbatim: {code:   one⏎    two}',
      );
    });

    test('and how its words were set, its links, its pictures and its '
        'line ends', () {
      expect(
        _read(
          '<pre>if <b>x</b>:\n    <a href="https://example.org/go">go</a>'
          '<br>  <img src="https://example.org/p.png" alt="p">\n</pre>',
        ),
        'verbatim: {code: if }{b code: x}{code: :⏎    }'
        '{code -> https://example.org/go: go}⏎{code:   }'
        '[picture https://example.org/p.png "p"]',
      );
    });

    test('a picture on lines of its own stands apart; one among words stays '
        'among them', () {
      expect(
        _read(
          '<p> <img src="https://example.org/map.png" alt="A map"> </p>'
          '<p>see <img src="https://example.org/i.png"> here</p>',
        ),
        'picture https://example.org/map.png "A map"\n'
        'p: see [picture https://example.org/i.png ""] here',
      );
    });

    test('a picture with an empty description is an ornament; one with '
        'none at all is a picture nobody described', () {
      expect(
        _read(
          '<p><img src="https://example.org/line.png" alt=""></p>'
          '<p>a <img src="https://example.org/leaf.png" alt="  "> b</p>'
          '<p><img src="https://example.org/art.png"></p>'
          '<div><a href="https://example.org/x"><img '
          'src="https://example.org/arrow.png" alt=""></a></div>',
        ),
        'picture(ornament) https://example.org/line.png ""\n'
        'p: a [picture(ornament) https://example.org/leaf.png ""] b\n'
        'picture https://example.org/art.png ""\n'
        'picture(loose)(ornament) https://example.org/arrow.png "" -> '
        'https://example.org/x',
      );
    });

    test('a picture inside a link leads where the link leads', () {
      expect(
        _read(
          '<p><a href="https://example.org/full.png"><img '
          'src="https://example.org/small.png" alt="A map"></a></p>'
          '<div>see <a href="/works/9"><img src="https://example.org/i.png">'
          ' it</a></div>'
          '<div><a href="https://example.org/x"><img '
          'src="https://example.org/alone.png"></a></div>',
        ),
        'picture https://example.org/small.png "A map" -> '
        'https://example.org/full.png\n'
        'line: see [picture https://example.org/i.png "" -> '
        'https://archiveofourown.org/works/9]'
        '{-> https://archiveofourown.org/works/9:  it}\n'
        'picture(loose) https://example.org/alone.png "" -> '
        'https://example.org/x',
      );
    });

    test('a picture with what is said under it stands apart, the words '
        'under it quieter', () {
      expect(
        _read(
          '<figure><img src="https://example.org/map.png" alt="A map">'
          '<figcaption>The <i>coast</i></figcaption></figure>',
        ),
        'group(apart)\n  picture(loose) https://example.org/map.png "A map"\n'
        '  line: {quiet x0.9: The }{i quiet x0.9: coast}',
      );
    });

    test('what is said to be behind a box is behind all of it; behind '
        'words in a line, behind those words', () {
      expect(
        _read(
          '<div style="background-color:#ff0;color:#000"><p>one</p>two</div>'
          '<p style="background-color:rgb(0,0,255)">three '
          '<span style="background-color:#0f0">four</span></p>'
          '<blockquote style="background-color:#eee">five</blockquote>'
          '<ul><li style="background-color:#f00">six</li></ul>'
          '<h3 style="background-color:#000">seven</h3>'
          '<span style="background-color:#abc"><p>eight</p></span>',
        ),
        'group(on#ffff00)\n  p: {#000000: one}\n  line: {#000000: two}\n'
        'group(on#0000ff)\n  p: three {on#00ff00: four}\n'
        'group(on#eeeeee)\n  quote\n    line: five\n'
        '•\n  group(on#ff0000)\n    line: six\n'
        'group(on#000000)\n  h3: seven\n'
        'p: {on#aabbcc: eight}',
      );
    });

    test('a table, its heading cells and the ones across several columns', () {
      expect(
        _read(
          '<table><caption>Stats</caption><thead><tr><th colspan="2">Hero'
          '</th></tr></thead><tbody><tr><td>STR</td><td>12</td></tr>'
          '<tr><td colspan="99">bad span</td></tr></tbody></table>'
          '<table><tr><td> </td></tr></table>',
        ),
        'grid: Stats\n'
        '  row\n    heading cell across 2\n'
        '      line(centre): {w700: Hero}\n'
        '  row\n    cell\n      line: STR\n    cell\n      line: 12\n'
        '  row\n    cell\n      line: bad span',
      );
    });

    test('cells down several rows, what is behind a cell or its row, and '
        'where a table says its lines sit', () {
      expect(
        _read(
          '<table class="ta-right"><tr style="background-color:#eee">'
          '<td rowspan="2">tall</td><th class="ta-right">a</th></tr>'
          '<tr><td style="background-color:#fff" rowspan="0">b</td></tr>'
          '<tr class="ta-center"><td colspan="2"><p>c</p></td></tr></table>',
        ),
        'grid\n'
        '  row\n    cell down 2 on#eeeeee\n      line(right): tall\n'
        '    heading cell on#eeeeee\n      line(right): {w700: a}\n'
        '  row\n    cell on#ffffff\n      line(right): b\n'
        '  row\n    cell across 2\n      p(centre): c',
      );
    });

    test('something folded away, with the line that opens it', () {
      expect(
        _read(
          '<details><summary>Content <b>notes</b></summary><p>Rain.</p>'
          'More.</details><details><p>bare</p></details>',
        ),
        'fold: Content {b: notes}\n  p: Rain.\n  line: More.\n'
        'fold: \n  p: bare',
      );
    });

    test('a quotation gets its marks, and one inside it the other ones', () {
      expect(
        _read('<p><q>so <q>she <q>said</q></q>, then</q> <q>no</q></p>'),
        'p: “so ‘she “said”’, then” “no”',
      );
    });

    test('small words written over a word stay over it, each over its '
        'own', () {
      expect(
        _read(
          '<p>read <ruby>漢<rp>(</rp><rt>kan</rt><rp>)</rp>字<rt><b>ji</b>'
          '</rt></ruby> so, <ruby>bare</ruby><ruby><rt>alone</rt></ruby></p>',
        ),
        'p: read [漢 ^ kan][字 ^ {b: ji}] so, barealone',
      );
    });

    test('words inside something inline that holds whole blocks keep how '
        'they were set', () {
      expect(
        _read('<em><p>one</p><blockquote>two</blockquote></em>'),
        'p: {i: one}\nquote\n  line: {i: two}',
      );
    });
  });

  group('a page that is not to be trusted', () {
    test('nothing that runs, asks, frames or tracks comes through, with or '
        'without what is inside it', () {
      expect(
        _read(
          '<p>before</p><script>alert(1)</script><style>p{display:none}'
          '</style><iframe src="https://evil.example/"></iframe>'
          '<form action="https://evil.example/"><input name="password">'
          '<button>Sign in</button></form><object data="x"></object>'
          '<embed src="x"><svg><text>svg words</text></svg>'
          '<math><mi>x</mi></math><video src="https://evil.example/v.mp4">'
          'video words</video><audio>audio words</audio>'
          '<template><p>template words</p></template>'
          '<noscript>noscript words</noscript><link rel="stylesheet" '
          'href="https://evil.example/x.css"><meta http-equiv="refresh" '
          'content="0;url=https://evil.example/"><base href="https://'
          'evil.example/"><canvas>canvas words</canvas><p onclick="x()" '
          'onerror="y()" id="feedback" class="x">after</p>',
        ),
        'p: before\np: after',
      );
    });

    test('a link leads onto the web or it is only its words', () {
      for (final bad in [
        'javascript:alert(1)',
        ' JaVaScRiPt:alert(1)',
        'data:text/html,<script>alert(1)</script>',
        'file:///etc/passwd',
        'intent://evil#Intent;scheme=https;end',
        'fichoard://chapter/next',
        'market://details?id=evil',
        'content://evil',
        'mailto:someone@example.org',
        'https://',
        'https:///nowhere',
        'http://[bad',
        '',
        '   ',
        '#note-1',
      ]) {
        expect(
          _read('<p><a href="$bad">words</a></p>'),
          'p: words',
          reason: bad,
        );
      }
      expect(_read('<p><a href="${'x' * 5000}">words</a></p>'), 'p: words');
      expect(
        _read(
          '<p><a href="/works/9">a</a><a href="http://example.org/x">b</a>'
          '<a href="//example.org/y">c</a></p>',
        ),
        'p: {-> https://archiveofourown.org/works/9: a}'
        '{-> http://example.org/x: b}{-> https://example.org/y: c}',
      );
    });

    test('a picture comes over https or it is only what it is of', () {
      expect(
        _read(
          '<p><img src="http://example.org/a.png" alt="insecure">'
          '<img src="data:image/png;base64,AAAA" alt="inline">'
          '<img src="javascript:alert(1)"><img src="file:///x" alt="file">'
          '<img alt="none"><img src="/local.png" alt="relative"></p>',
        ),
        'p: insecureinlinefilenone'
        '[picture https://archiveofourown.org/local.png "relative"]',
      );
    });

    test('something from elsewhere is a link to it, or nothing', () {
      expect(
        _read(
          '<p class="embed"><a href="javascript:alert(1)">evil</a></p>'
          '<p class="embed">no link</p>',
        ),
        '',
      );
    });

    test('markup nested past all reason is still read, as plain words', () {
      final deep = '${'<div><b>' * 500}deep${'</b></div>' * 500}';

      final read = blocksFrom(deep, base: _chapter);

      expect(outline(read), contains('deep'));
    });

    test('markup far longer than any chapter is not read at all', () {
      final huge = '<p>${'a' * (13 * 1024 * 1024)}</p>';

      expect(blocksFrom(huge, base: _chapter), isEmpty);
    });

    test('what is not markup at all is nothing', () {
      expect(blocksFrom(null, base: _chapter), isEmpty);
      expect(blocksFrom(42, base: _chapter), isEmpty);
      expect(blocksFrom(const ['<p>x</p>'], base: _chapter), isEmpty);
      expect(blocksFrom('', base: _chapter), isEmpty);
    });
  });

  group("a page's account of its chapter", () {
    test('is the chapter: whose, which, its parts and the chapters either '
        'side', () {
      final chapter = chapterFrom(
        _answer(
          parts: [
            {
              'title': ' Chapter 3:\n Rain ',
              'before': [
                {'label': 'Summary', 'html': '<p>It rains.</p>'},
                {'label': 'Notes', 'html': '<p>Hello.</p>'},
                {'label': 'Notes', 'html': ' '},
              ],
              'html': '<p>It rained.</p>',
              'after': [
                {'label': 'Notes', 'html': '<p>Bye.</p>'},
              ],
            },
          ],
        ),
        address: _chapter,
      )!;

      expect(chapter.site, 'ao3');
      expect(chapter.title, 'A Study in Rain');
      expect(chapter.authors, ['someone']);
      expect((chapter.here, chapter.of, chapter.whole), (3, 12, false));
      expect(
        chapter.previous,
        Uri.parse('https://archiveofourown.org/works/1/chapters/1'),
      );
      expect(
        chapter.next,
        Uri.parse('https://archiveofourown.org/works/1/chapters/3'),
      );
      final part = chapter.parts.single;
      expect(part.title, 'Chapter 3: Rain');
      expect(part.before.map((note) => note.kind), [
        NoteKind.summary,
        NoteKind.notes,
      ]);
      expect(outline(part.before.first.text), 'p: It rains.\n');
      expect(outline(part.text), 'p: It rained.\n');
      expect(outline(part.after.single.text), 'p: Bye.\n');
    });

    test('a page with more in it than is drawn here is no chapter (the '
        "site's own page shows it): nothing is left out without a word "
        'said', () {
      final address = Uri.parse('https://archiveofourown.org/works/1');
      expect(
        chapterFrom(
          _answer(
            parts: [
              {'title': 'One', 'html': '<p>${'<i>a</i>' * 260000}</p>'},
            ],
          ),
          address: address,
        ),
        isNull,
      );
      expect(
        chapterFrom(
          _answer(
            parts: [
              {
                'title': 'One',
                'html': '<p>1</p>',
                'before': [
                  for (var note = 0; note < 21; note++)
                    {'label': 'Notes', 'html': '<p>n</p>'},
                ],
              },
            ],
          ),
          address: address,
        ),
        isNull,
      );
      expect(
        chapterFrom(
          _answer(
            parts: [
              for (var part = 0; part < 5001; part++)
                {'title': 'One', 'html': '<p>1</p>'},
            ],
          ),
          address: address,
        ),
        isNull,
      );
    });

    test('a whole fic on one page is every chapter; a part with nothing '
        'at all in it is left out, one with only its title or only what '
        'its writer says beside it is not', () {
      final chapter = chapterFrom(
        _answer(
          of: null,
          prev: null,
          next: null,
          parts: [
            {'title': 'One', 'html': '<p>1</p>'},
            {'html': '<script>x</script>'},
            {'title': 'A note to you all', 'html': '<script>x</script>'},
            {
              'html': '',
              'after': [
                {'label': 'Notes', 'html': '<p>Back next week.</p>'},
              ],
            },
            {'title': 'Two', 'html': '<p>2</p>'},
            'not a part',
          ],
        ),
        address: Uri.parse('https://archiveofourown.org/works/1'),
      )!;

      expect(chapter.whole, isTrue);
      expect(chapter.of, isNull);
      expect(chapter.parts.map((part) => part.title), [
        'One',
        'A note to you all',
        null,
        'Two',
      ]);
      expect(chapter.parts[1].text, isEmpty);
      expect(
        outline(chapter.parts[2].after.single.text),
        'p: Back next week.\n',
      );
      expect((chapter.previous, chapter.next), (null, null));
    });

    test('the chapters either side are on the same site and of the same '
        'fic, or there are none', () {
      for (final elsewhere in [
        'https://evil.example/works/1/chapters/3',
        'http://archiveofourown.org/works/1/chapters/3',
        'https://archiveofourown.org/works/2/chapters/3',
        'https://www.fanfiction.net/s/1/3/',
        'https://archiveofourown.org.evil.example/works/1/chapters/3',
        'https://user@archiveofourown.org/works/1/chapters/3',
        'https://archiveofourown.org:8443/works/1/chapters/3',
        'javascript:alert(1)',
        'https://archiveofourown.org/users/login',
        42,
      ]) {
        final chapter = chapterFrom(
          _answer(prev: elsewhere, next: elsewhere),
          address: _chapter,
        )!;

        expect(
          (chapter.previous, chapter.next),
          (null, null),
          reason: '$elsewhere',
        );
      }
    });

    test('on FanFiction.Net the chapters either side are its own', () {
      final chapter = chapterFrom(
        _answer(
          site: 'ffn',
          prev: 'https://www.fanfiction.net/s/7/3/',
          next: 'https://www.fanfiction.net/s/7/5/',
        ),
        address: Uri.parse('https://m.fanfiction.net/s/7/4/'),
      )!;

      expect(chapter.previous, Uri.parse('https://www.fanfiction.net/s/7/3/'));
      expect(chapter.next, Uri.parse('https://www.fanfiction.net/s/7/5/'));
    });

    test('is nothing when it is not one', () {
      for (final (why, answer, address) in [
        ('empty', '', _chapter),
        ('not JSON', '<html>', _chapter),
        ('not a thing', '[1]', _chapter),
        ('another site', _answer(site: 'ffn'), _chapter),
        ('no site', _answer(site: null), _chapter),
        ('chapter 0', _answer(here: 0), _chapter),
        ('no chapter', _answer(here: '3'), _chapter),
        ('an absurd chapter', _answer(here: 100001), _chapter),
        ('no parts', _answer(parts: const <Object>[]), _chapter),
        ('parts not a list', _answer(parts: 'x'), _chapter),
        (
          'nothing written',
          _answer(
            parts: const [
              {'html': '  '},
            ],
          ),
          _chapter,
        ),
        (
          'not a fic site',
          _answer(),
          Uri.parse('https://evil.example/works/1'),
        ),
        ('far too long', '{"x":"${'a' * (13 * 1024 * 1024)}"}', _chapter),
      ]) {
        expect(chapterFrom(answer, address: address), isNull, reason: why);
      }
    });

    test('what is odd in it but harmless is put right', () {
      final chapter = chapterFrom(
        _answer(title: 7, authors: ['  one ', 2, '', 'two'], of: 0),
        address: _chapter,
      )!;

      expect(chapter.title, '');
      expect(chapter.authors, ['one', 'two']);
      expect(chapter.of, isNull);
    });
  });
}
