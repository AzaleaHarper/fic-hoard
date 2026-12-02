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
p(centre): centred the old way
p: A {-> https://archiveofourown.org/works/9: relative link}, a bad link, [picture https://example.org/a.png "a picture"], [picture https://example.org/lazy.jpg "lazy"] and a plain picture name.
elsewhere https://www.example.org/embed/1
h3: A heading
quote
  p: quoted
p: {x1.5 #00aa00: shown text}
p: {b u x1.5: big underlined} {= a translation: mot} {u: u} {s: s}''');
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
        'p: loose {b: words}\np: a paragraph\np: more\np: boxed',
      );
    });

    test('where a block says its lines sit, what is inside it sits there '
        'too', () {
      expect(
        _read(
          '<div class="ta-right"><p>one</p><p class="ta-center">two</p>'
          'three</div><p>four</p>',
        ),
        'p(right): one\np(centre): two\np(right): three\np: four',
      );
      expect(_read('<center>old</center>'), 'p(centre): old');
      expect(_read('<p class="ta-justify">j</p>'), 'p(justified): j');
    });

    test("the writing's own direction is kept", () {
      expect(
        _read('<p dir="rtl">שלום</p><p dir="LTR">a</p><p dir="auto">b</p>'),
        'p(rtl): שלום\np(ltr): a\np: b',
      );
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
        'p: {i: a}{b: b}{u s: c}{o: d}{sc: e}{on#ffff00: f}{#0080ff: g}'
        '{#008000: h}{#663399: i}{not-b: j}k',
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
        '•\n  p: one\n•\n  p: two\n  •\n    p: inner\n'
        '4.\n  p: four\n5.\n  p: five\n1.\n  p: bad start',
      );
    });

    test('terms and their meanings', () {
      expect(
        _read('<dl><dt>Term</dt><dd>What it means.</dd></dl>'),
        'p: Term\ninset\n  p: What it means.',
      );
    });

    test('text set as typed keeps its spaces and line ends', () {
      expect(
        _read('<pre>  one\n    two\n</pre><pre>\n \n</pre>'),
        'verbatim:   one⏎    two',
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

    test('a table, its heading cells and the ones across several columns', () {
      expect(
        _read(
          '<table><caption>Stats</caption><thead><tr><th colspan="2">Hero'
          '</th></tr></thead><tbody><tr><td>STR</td><td>12</td></tr>'
          '<tr><td colspan="99">bad span</td></tr></tbody></table>'
          '<table><tr><td> </td></tr></table>',
        ),
        'grid: Stats\n'
        '  row\n    heading cell across 2\n      p: {b: Hero}\n'
        '  row\n    cell\n      p: STR\n    cell\n      p: 12\n'
        '  row\n    cell\n      p: bad span',
      );
    });

    test('something folded away, with the line that opens it', () {
      expect(
        _read(
          '<details><summary>Content <b>notes</b></summary><p>Rain.</p>'
          'More.</details><details><p>bare</p></details>',
        ),
        'fold: Content {b: notes}\n  p: Rain.\n  p: More.\nfold: \n  p: bare',
      );
    });

    test('a quotation gets its marks, and small words above a word come '
        'after it', () {
      expect(
        _read(
          '<p><q>so</q> <ruby>漢<rp>(</rp><rt>kan</rt><rp>)</rp></ruby></p>',
        ),
        'p: “so” 漢{x0.7: (kan)}',
      );
    });

    test('words inside something inline that holds whole blocks keep how '
        'they were set', () {
      expect(
        _read('<em><p>one</p><blockquote>two</blockquote></em>'),
        'p: {i: one}\nquote\n  p: {i: two}',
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

    test('a whole fic on one page is every chapter, and parts with nothing '
        'in them are left out', () {
      final chapter = chapterFrom(
        _answer(
          of: null,
          prev: null,
          next: null,
          parts: [
            {'title': 'One', 'html': '<p>1</p>'},
            {'title': 'Empty', 'html': '<script>x</script>'},
            {'title': 'Two', 'html': '<p>2</p>'},
            'not a part',
          ],
        ),
        address: Uri.parse('https://archiveofourown.org/works/1'),
      )!;

      expect(chapter.whole, isTrue);
      expect(chapter.of, isNull);
      expect(chapter.parts.map((part) => part.title), ['One', 'Two']);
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
