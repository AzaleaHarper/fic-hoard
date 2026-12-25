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

/// The words of the only line in [markup], as one string.
String _words(String markup) =>
    (blocksFrom(markup, base: _chapter).single as Paragraph).text
        .map((piece) => (piece as Words).text)
        .join();

/// [inside], with [around] opened and closed about it [times] over.
String _nested(String around, int times, String inside) =>
    '${'<$around>' * times}$inside${'</$around>' * times}';

/// Something [length] characters long, that shows where it was cut.
String _long(int length) => 'T${'x' * (length - 1)}';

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

  group('the writing in a chapter, line by line', () {
    test('a line starts after a line end, and after a mark of which way '
        'words run: a space there is none', () {
      expect(_read('<p>a<br> b</p>'), 'p: a⏎b');
      expect(_words('<p>a <span dir="rtl"> b</span></p>'), 'a \u2067b\u2069');
      expect(_words('<p><span dir="rtl"> b</span></p>'), '\u2067b\u2069');
    });

    test('the space a line ends with is no part of it, however its last '
        'words are set; a space its writer kept there is', () {
      expect(_read('<p>a <i>b </i></p>'), 'p: a {i: b}');
      expect(
        outline(blocksFrom('<p>a&nbsp;</p>', base: _chapter)),
        'p: a\u00A0\n',
      );
      expect(
        outline(blocksFrom('<p>&#x2067;&nbsp;</p>', base: _chapter)),
        'p: \u2067\u00A0\n',
      );
    });

    test('a space its writer kept at the start of a line is there: a line '
        'of nothing else is the empty line it was meant as, and words set '
        'in from the edge stay set in', () {
      expect(
        outline(
          blocksFrom('<p>one</p><p>&nbsp;</p><p>two</p>', base: _chapter),
        ),
        'p: one\np: \u00A0\np: two\n',
      );
      expect(
        outline(blocksFrom('<p>&nbsp; </p>', base: _chapter)),
        'p: \u00A0\n',
      );
      expect(
        outline(blocksFrom('<div>&nbsp;</div>', base: _chapter)),
        'line: \u00A0\n',
      );
      expect(
        _read('<p>&nbsp;&nbsp;&nbsp;Set in</p>'),
        'p: \u00A0\u00A0\u00A0Set in',
      );
      expect(_read('<p>\u3000\u3000全角</p>'), 'p: \u3000\u3000全角');
      expect(_read('<p>a<br>&nbsp;b</p>'), 'p: a⏎\u00A0b');
      expect(_read('<p>a <i>&nbsp;b</i></p>'), 'p: a {i: \u00A0b}');
      expect(
        outline(blocksFrom('<p>a\u2003 </p>', base: _chapter)),
        'p: a\u2003\n',
      );
      // The spaces a page's markup runs together are still no part of it.
      expect(_read('<p> \n\t one \n</p><p> \n </p>'), 'p: one');
    });

    test('words set the same way are one piece, whatever was between '
        'them', () {
      expect(_read('<p><i>a<span>b</span>c</i></p>'), 'p: {i: abc}');
    });

    test('in text set as typed a line end is one line end, however the page '
        'wrote it', () {
      expect(_read('<pre>a&#13;&#10;b&#13;c</pre>'), 'verbatim: {code: a⏎b⏎c}');
    });

    test('loose words at the very end are a line too', () {
      expect(_read('<p>a</p>loose'), 'p: a\nline: loose');
    });

    test('whatever stands apart starts on a line of its own', () {
      for (final (apart, read) in [
        ('<pre>x</pre>', 'verbatim: {code: x}'),
        ('<blockquote>x</blockquote>', 'quote\n  line: x'),
        ('<dd>x</dd>', 'inset\n  line: x'),
        ('<dl><dt>x</dt></dl>', 'group(apart)\n  line: x'),
        ('<figure>x</figure>', 'group(apart)\n  line: x'),
        ('<h3>x</h3>', 'h3: x'),
        ('<h5>x</h5>', 'h5: x'),
        ('<ul><li>x</li></ul>', '•\n  line: x'),
        (
          '<table><tr><td>x</td></tr></table>',
          'grid\n  row\n    cell\n      line: x',
        ),
        ('<details><summary>x</summary></details>', 'fold: x'),
        (
          '<p class="embed"><a href="https://example.org/v">v</a></p>',
          'elsewhere https://example.org/v',
        ),
        ('<hr>', 'rule'),
      ]) {
        expect(_read('before$apart'), 'line: before\n$read', reason: apart);
      }
    });

    test('the parts a page is divided into are on lines of their own', () {
      for (final tag in [
        'section', 'article', 'header', 'footer', 'aside', 'nav', 'main', //
        'address', 'summary', 'dt',
      ]) {
        expect(
          _read('x<$tag>a</$tag>y'),
          'line: x\nline: a\nline: y',
          reason: tag,
        );
      }
    });

    test('a box with nothing in it is nothing', () {
      for (final empty in [
        '<dl></dl>',
        '<figure></figure>',
        '<div style="background-color:#eee"></div>',
        '<blockquote></blockquote>',
        '<dd></dd>',
        '<ul><li></li><li> </li></ul>',
        '<details></details>',
        '<table></table>',
        '<table><tr></tr></table>',
      ]) {
        expect(_read('<p>a</p>$empty<p>b</p>'), 'p: a\np: b', reason: empty);
      }
    });

    test('a list as a page writes it, with line ends between its items; '
        'what follows its last item; where it says its lines sit', () {
      expect(
        _read('<ul>\n<li>one</li>\n<li>two</li>\n</ul>'),
        '•\n  line: one\n•\n  line: two',
      );
      expect(
        _read('<ul><li>a</li>after</ul>'),
        '•\n  line: a\n-\n  line: after',
      );
      expect(
        _read(
          '<ul class="ta-center"><li>x</li></ul>'
          '<ol class="ta-right"><li>y</li>z</ol>',
        ),
        '•\n  line(centre): x\n1.\n  line(right): y\n-\n  line(right): z',
      );
    });

    test('a numbered list starts where it says, from 1 to 100000, or at '
        '1', () {
      for (final (start, first) in [
        ('1', 1),
        ('7', 7),
        ('100000', 100000),
        ('0', 1),
        ('100001', 1),
        ('1000000', 1),
        ('four', 1),
        ('2.5', 1),
        ('', 1),
      ]) {
        final list =
            blocksFrom(
                  '<ol start="$start"><li>x</li></ol>',
                  base: _chapter,
                ).single
                as Items;

        expect(list.from, first, reason: start);
      }
    });

    test('which way a heading, an item or a paragraph runs is said of it, '
        'and not once more of a box around it', () {
      expect(_read('<h3 dir="rtl">שלום</h3>'), 'h3(rtl): שלום');
      expect(_read('<ul><li dir="rtl">שלום</li></ul>'), '•\n  line(rtl): שלום');
      expect(
        _read('<p dir="rtl" style="background-color:#eee">שלום</p>'),
        'group(on#eeeeee)\n  p(rtl): שלום',
      );
    });

    test('what a box says of its words is said once', () {
      expect(
        _read('<blockquote style="font-size:1.5em">x</blockquote>'),
        'quote\n  line: {x1.5: x}',
      );
    });

    test('something folded away opens with its first line that opens it; '
        'one with only that line is still there; where it says its lines '
        'sit and run', () {
      expect(
        _read('<details><summary>a</summary><summary>b</summary>x</details>'),
        'fold: a\n  line: b\n  line: x',
      );
      expect(_read('<details><summary>only</summary></details>'), 'fold: only');
      expect(
        _read('<details class="ta-center"><summary>s</summary>x</details>'),
        'fold: s\n  line(centre): x',
      );
      expect(
        _read('<details dir="rtl"><summary>s</summary>שלום</details>'),
        'group(rtl)\n  fold: s\n    line(rtl): שלום',
      );
    });

    test('something from elsewhere is where its first link leads; what is '
        'no link leads nowhere', () {
      expect(
        _read(
          '<p class="embed"><a href="https://a.example/1">a</a>'
          '<a href="https://b.example/2">b</a></p>',
        ),
        'elsewhere https://a.example/1',
      );
      expect(
        _read(
          '<p class="embed"><span href="https://example.org/x">x</span></p>',
        ),
        '',
      );
    });

    test('a box inside text set as typed keeps what was typed', () {
      expect(
        _read('<pre>one\n<div>two\n  three</div></pre>'),
        'verbatim: {code: one}\nverbatim: {code: two⏎  three}',
      );
    });

    test('a word with nothing written over it is the word, with its line '
        'ends and pictures; one with nothing to see over it, too', () {
      expect(
        _read(
          '<p><ruby>a<br>b<img src="https://example.org/i.png" alt="i">'
          '</ruby><ruby>word<rt> </rt></ruby></p>',
        ),
        'p: a⏎b[picture https://example.org/i.png "i"]word',
      );
    });

    test("what is behind a table's heading rows, its body, its foot or a "
        'heading cell is behind their cells; behind its title, nothing '
        'is', () {
      expect(
        _read(
          '<table><caption style="background-color:#ff0">Stats</caption>'
          '<thead style="background-color:#111"><tr><th>h</th></tr></thead>'
          '<tbody style="background-color:#222"><tr><td>b</td></tr></tbody>'
          '<tfoot style="background-color:#333"><tr><td>f</td>'
          '<th style="background-color:#444">g</th></tr></tfoot></table>',
        ),
        'grid: Stats\n'
        '  row\n    heading cell on#111111\n'
        '      line(centre): {w700: h}\n'
        '  row\n    cell on#222222\n      line: b\n'
        '  row\n    cell on#333333\n      line: f\n'
        '    heading cell on#444444\n      line(centre): {w700: g}',
      );
    });

    test('a row is its cells and nothing else; one with no cell is no row; '
        'a table is there while any cell has something in it', () {
      expect(
        _read(
          '<table><tr></tr><tr><td></td></tr>'
          '<tr><script>x()</script><td></td><td>a</td></tr></table>',
        ),
        'grid\n  row\n    cell\n  row\n    cell\n    cell\n      line: a',
      );
    });

    test('a cell reaches across 1 to 50 columns and down 1 to 50 rows, as '
        'it says, or 1', () {
      for (final (said, across, down) in [
        ('', 1, 1),
        ('colspan="1" rowspan="1"', 1, 1),
        ('colspan="50" rowspan="50"', 50, 50),
        ('colspan="0" rowspan="0"', 1, 1),
        ('colspan="51" rowspan="51"', 1, 1),
        ('colspan="2.5" rowspan="two"', 1, 1),
      ]) {
        final grid =
            blocksFrom(
                  '<table><tr><td $said>c</td></tr></table>',
                  base: _chapter,
                ).single
                as Grid;
        final cell = grid.rows.single.single;

        expect((cell.across, cell.down), (across, down), reason: said);
      }
    });

    test('a box of any kind has what is said to be behind it behind all of '
        'it', () {
      for (final (box, inside) in [
        ('p', 'x'),
        ('div', 'x'),
        ('blockquote', 'x'),
        ('dd', 'x'),
        ('dl', '<dt>x</dt>'),
        ('figure', 'x'),
        ('pre', 'x'),
        ('ul', '<li>x</li>'),
        ('ol', '<li>x</li>'),
        ('table', '<tr><td>x</td></tr>'),
        ('details', 'x'),
        ('h1', 'x'),
        ('h2', 'x'),
        ('h3', 'x'),
        ('h4', 'x'),
        ('h5', 'x'),
        ('h6', 'x'),
      ]) {
        final read = _read(
          '<$box style="background-color:#eee">$inside</$box>',
        );

        expect(read, startsWith('group(on#eeeeee'), reason: box);
        // Not behind its letters as well.
        expect(read, isNot(contains(RegExp(r'\{[^}]*on#'))), reason: box);
      }
    });

    test('a style is read a thing at a time, forty things at most, however '
        'they are spaced; what says nothing of anything is passed over', () {
      final thirtyNine = 'top:0;' * 39;
      expect(
        _read(
          '<p><span style="${thirtyNine}color:red">a</span>'
          '<span style="${thirtyNine}top:0;color:red">b</span></p>',
        ),
        'p: {#ff0000: a}b',
      );
      expect(
        _read(
          '<p><span style="font-weight:bold; color:red;">a</span>'
          '<span style="bold">b</span><span style=":red;;">c</span>'
          '<span style="text-decoration:underline x:y">d</span></p>',
        ),
        'p: {w700 #ff0000: a}bc{u: d}',
      );
    });

    test('slanted is slanted by either word for it, and any other word '
        'leaves it as it was; a line by either name for it; no line under '
        'what is no link is nothing; capitals are small only where it says '
        'so', () {
      expect(
        _read(
          '<p><span style="font-style:oblique">a</span>'
          '<i><span style="font-style:fancy">b</span></i>'
          '<span style="text-decoration-line:underline">c</span>'
          '<a style="text-decoration:none">d</a>'
          '<span style="font-variant:normal">e</span></p>',
        ),
        'p: {i: a}{i: b}{u: c}de',
      );
    });

    test('a size is kept to two places, the nearest', () {
      expect(
        _read(
          '<p><big><big><big>x</big></big></big>'
          '<small><small>y</small></small></p>',
        ),
        'p: {x1.73: x}{x0.72: y}',
      );
    });

    test('a colour is the one a browser shows for the same words', () {
      String colour(String said) =>
          _read('<p><span style="color:$said">x</span></p>');

      for (final (said, shown) in [
        ('rgb(255, 0, 0)', 'ff0000'),
        ('rgb(100%, 40%, 20%)', 'ff6633'),
        // Half of all there is, and nine tenths: a part that falls between
        // two whole numbers goes up, as a browser has it.
        ('rgb(100%, 50%, 0%)', 'ff8000'),
        ('rgb(90%, 10%, 30%)', 'e61a4d'),
        ('rgb(70%, 50%, 90%)', 'b380e6'),
        ('rgb(49.8%, 50.2%, 0.2%)', '7f8001'),
        ('rgb(0.4, 127.5, 300)', '0080ff'),
        ('hsl(0, 100%, 50%)', 'ff0000'),
        ('hsl(15, 100%, 50%)', 'ff4000'),
        ('hsl(75, 100%, 50%)', 'bfff00'),
        ('hsl(210, 100%, 50%)', '0080ff'),
        ('hsl(0, 0%, 33%)', '545454'),
        ('hsl(0, 0%, 50%)', '808080'),
        ('hsl(0, 50%, 50%)', 'bf4040'),
        ('hsl(0, 100%, 75%)', 'ff8080'),
        ('hsl(0, 100%, 0%)', '000000'),
        ('hsl(0, 100%, 100%)', 'ffffff'),
        // More than all of a colour is all of it.
        ('hsl(0, 200%, 50%)', 'ff0000'),
        ('hsl(0, 100%, 150%)', 'ffffff'),
      ]) {
        expect(colour(said), 'p: {#$shown: x}', reason: said);
      }
      // A number that is not one: no colour, and nothing goes wrong.
      for (final not in [
        'rgb(1.2.3, 5, 5)',
        'rgb(5, 1.2.3, 5)',
        'rgb(5, 5, 1.2.3)',
        'hsl(1.2.3, 50%, 50%)',
        'hsl(1, 5.5.5%, 50%)',
        'hsl(1, 50%, 5.5.5%)',
      ]) {
        expect(colour(not), 'p: x', reason: not);
      }
    });

    test('each thing explained has its number, in the order they come; '
        'only what is made to explain does', () {
      final words =
          (blocksFrom(
                    '<p><span>plain</span><abbr title="one">a</abbr>'
                    '<acronym title="two">b</acronym>'
                    '<span title="three">c</span><i title="no">d</i>'
                    '<a href="https://example.org/" title="no">e</a>'
                    '<b title="no">f</b></p>',
                    base: _chapter,
                  ).single
                  as Paragraph)
              .text
              .cast<Words>();

      expect(
        [
          for (final piece in words)
            (piece.text, piece.how.means, piece.how.meansOf),
        ],
        [
          ('plain', null, null),
          ('a', 'one', 1),
          ('b', 'two', 2),
          ('c', 'three', 3),
          ('d', null, null),
          ('e', null, null),
          ('f', null, null),
        ],
      );
    });
  });

  group('a page that is not to be trusted, to the letter', () {
    test('each thing that runs, asks, frames or tracks is left out by '
        'itself, with what is inside it', () {
      // (A frame or a head among a chapter's words is not made into
      // anything by what reads the markup: there is never one to leave out.)
      for (final tag in [
        'script', 'style', 'iframe', 'object', 'form', 'button', 'select', //
        'option', 'textarea', 'noscript', 'svg', 'math', 'template',
        'canvas', 'title', 'video', 'audio', 'rp',
      ]) {
        expect(_words('x<$tag dir="rtl">inside</$tag>y'), 'xy', reason: tag);
      }
      // These hold nothing: what follows one is words like any others.
      for (final tag in [
        'embed', 'input', 'source', 'track', 'link', 'meta', 'base', //
      ]) {
        expect(_words('x<$tag dir="rtl">after y'), 'xafter y', reason: tag);
      }
    });

    test('a note left in the markup is no part of the writing', () {
      expect(_read('<p>a<!-- not shown -->b</p><!-- nor this -->'), 'p: ab');
    });

    test('what a picture is of, what a word stands for and where a link '
        'leads are as long as they may be, and no longer', () {
      Picture picture(int length) =>
          blocksFrom(
                '<p><img src="https://example.org/a.png" '
                'alt="${_long(length)}"></p>',
                base: _chapter,
              ).single
              as Picture;
      expect(picture(500).says, _long(500));
      expect(picture(501).says, _long(500));

      String? means(int length) =>
          ((blocksFrom(
                            '<p><abbr title="${_long(length)}">x</abbr></p>',
                            base: _chapter,
                          ).single
                          as Paragraph)
                      .text
                      .single
                  as Words)
              .how
              .means;
      expect(means(300), _long(300));
      expect(means(301), _long(300));

      String link(int length) => _read(
        '<p><a href="https://example.org/${'x' * (length - 20)}">w</a></p>',
      );
      expect(link(4000), startsWith('p: {-> https://example.org/xxx'));
      expect(link(4001), 'p: w');
    });

    test('markup nested 81 deep is read as it is set, and anything deeper '
        'as plain words: whatever it is nested in', () {
      for (final around in ['span', 'blockquote', 'ul', 'details', 'ruby']) {
        expect(
          outline(blocksFrom(_nested(around, 80, '<b>x</b>'), base: _chapter)),
          contains('{b: x}'),
          reason: around,
        );
        expect(
          outline(blocksFrom(_nested(around, 81, '<b>x</b>'), base: _chapter)),
          allOf(contains(': x'), isNot(contains('{b:'))),
          reason: around,
        );
      }
      // What is written over a word is two deeper than the word.
      String over(String around) =>
          '${'<ruby><rt>' * 40}<b>x</b>${'</rt></ruby>' * 40}'
          '${around.isEmpty ? '' : '</$around>'}';
      expect(_read(over('')), 'line: {b: x}');
      expect(_read('<span>${over('span')}'), 'line: x');
    });

    test('left to its words, a line runs as its first letter does: right to '
        'left for the scripts written so, wherever Unicode has them; and '
        'the letter is looked for in the first 4000 characters', () {
      String runs(String text) =>
          _read('<p dir="auto">$text</p>').split(':').first;

      for (final letter in [0x05D0, 0xFB1D, 0xFE70, 0x10800, 0x1E800]) {
        expect(
          runs(String.fromCharCode(letter)),
          'p(rtl)',
          reason: letter.toRadixString(16),
        );
      }
      for (final letter in [0x0041, 0xFF21, 0x11005, 0x20000]) {
        expect(
          runs(String.fromCharCode(letter)),
          'p(ltr)',
          reason: letter.toRadixString(16),
        );
      }
      expect(runs('${'1' * 3999}ש1'), 'p(rtl)');
      expect(runs('${'1' * 4000}ש'), 'p');
      expect(runs('ש${'a' * 4000}'), 'p(rtl)');
    });

    test('markup as long as the longest answer is read, and not a character '
        'longer', () {
      const most = 12 * 1024 * 1024;

      expect(
        blocksFrom('<p>${'a' * (most - 7)}</p>', base: _chapter),
        hasLength(1),
      );
      expect(blocksFrom('<p>${'a' * (most - 6)}</p>', base: _chapter), isEmpty);
    });
  });

  group("a page's account of its chapter, to the number", () {
    test('the first chapter and the hundred-thousandth are chapters, of as '
        'many; of one more, of nobody knows how many', () {
      for (final (here, of) in [(1, 1), (100000, 100000)]) {
        final chapter = chapterFrom(
          _answer(here: here, of: of),
          address: _chapter,
        )!;

        expect((chapter.here, chapter.of), (here, of));
      }
      expect(chapterFrom(_answer(of: 100001), address: _chapter)!.of, isNull);
    });

    test('a title, a name and the title of a part are cut where they are '
        'too long, and no sooner; of names, the first fifty are kept', () {
      final chapter = chapterFrom(
        _answer(
          title: _long(501),
          authors: [
            _long(101),
            _long(100),
            for (var more = 0; more < 49; more++) 'name $more',
          ],
          parts: [
            {'title': _long(301)},
            {'title': _long(300)},
          ],
        ),
        address: _chapter,
      )!;

      expect(chapter.title, _long(500));
      expect(chapter.authors, [
        _long(100),
        _long(100),
        for (var more = 0; more < 48; more++) 'name $more',
      ]);
      expect(chapter.parts.map((part) => part.title), [_long(300), _long(300)]);
      expect(
        chapterFrom(_answer(title: _long(500)), address: _chapter)!.title,
        _long(500),
      );
    });

    test('what is no note among the notes is passed over', () {
      final chapter = chapterFrom(
        _answer(
          parts: [
            {
              'title': 'One',
              'before': [
                'not a note',
                7,
                null,
                {'label': 'Notes', 'html': '<p>n</p>'},
              ],
            },
          ],
        ),
        address: _chapter,
      )!;

      expect(outline(chapter.parts.single.before.single.text), 'p: n\n');
    });

    test('a chapter either side whose address is no address at all is '
        'none', () {
      final chapter = chapterFrom(
        _answer(prev: 'https://[bad', next: ':'),
        address: _chapter,
      )!;

      expect((chapter.previous, chapter.next), (null, null));
    });

    test('twenty notes before a part and after it are read; one more, on '
        'either side of any part, and there is no chapter', () {
      List<Map<String, String>> notes(int count) => [
        for (var note = 0; note < count; note++)
          {'label': 'Notes', 'html': '<p>n</p>'},
      ];
      final part = chapterFrom(
        _answer(
          parts: [
            {'title': 'One', 'before': notes(20), 'after': notes(20)},
          ],
        ),
        address: _chapter,
      )!.parts.single;

      expect((part.before.length, part.after.length), (20, 20));
      for (final side in ['before', 'after']) {
        for (final others in ['first', 'last']) {
          final good = {'title': 'Good', 'html': '<p>1</p>'};
          final bad = {'title': 'Bad', 'html': '<p>2</p>', side: notes(21)};

          expect(
            chapterFrom(
              _answer(parts: others == 'first' ? [good, bad] : [bad, good]),
              address: _chapter,
            ),
            isNull,
            reason: '$side, the others $others',
          );
        }
      }
    });

    test('an answer is read to the last character allowed, and not one '
        'more', () {
      const most = 12 * 1024 * 1024;
      expect(
        chapterFrom(_answer().padRight(most), address: _chapter),
        isNotNull,
      );
      expect(
        chapterFrom(_answer().padRight(most + 1), address: _chapter),
        isNull,
      );
    });

    test('an answer with five thousand parts has every one of them', () {
      expect(
        chapterFrom(
          _answer(
            parts: [
              for (var part = 0; part < 5000; part++) {'title': 'One'},
            ],
          ),
          address: _chapter,
        )!.parts,
        hasLength(5000),
      );
    });

    test('a part is read to the last piece allowed, and not one more', () {
      Chapter? of(String markup) => chapterFrom(
        _answer(
          parts: [
            {'title': 'One', 'html': markup},
          ],
        ),
        address: _chapter,
      );
      // 500,000 pieces: the paragraph, 249,999 slanted letters with what
      // slants each, and one letter more. Then one piece more.
      expect(of('<p>${'<i>a</i>' * 249999}b</p>'), isNotNull);
      expect(of('<p>${'<i>a</i>' * 250000}</p>'), isNull);
    });

    test('pieces side by side are read as fast as pieces inside one', () {
      final many = '<br>' * 40000;
      Duration taken(String markup) {
        final watch = Stopwatch()..start();
        expect(_read(markup), isNotEmpty);
        return watch.elapsed;
      }

      // The quickest of three, so that a pause of the machine is not taken
      // for the reader's. (Read with a search for each piece among all, the
      // ones side by side took a hundred times as long.)
      final inside = [for (var at = 0; at < 3; at++) taken('<p>$many</p>')]
          .reduce((a, b) => a < b ? a : b);
      expect(taken(many), lessThan(inside * 10));
    });

    test('markup is read as what stands in a page: it cannot end the page, '
        'and a table ends the paragraph it is in', () {
      expect(
        _read('<p>a</p></div></body></html><p>b</p>'),
        _read('<p>a</p><p>b</p>'),
      );
      expect(
        _read('<p>a<table><tr><td>b</td></tr></table>c'),
        _read('<p>a</p><table><tr><td>b</td></tr></table>c'),
      );
    });
  });
}
