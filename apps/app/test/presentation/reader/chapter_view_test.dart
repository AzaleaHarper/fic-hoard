// The reader view: a chapter drawn by the app itself, in the look the
// reader chose, with their place in it there to be told and kept.

// The markup here is written as a page has it: a space between two pieces
// of a string would be a space in what is read.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:convert';

import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/infrastructure/reader/chapter_reader.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/pump_reader.dart';

final Uri _address = Uri.parse(
  'https://archiveofourown.org/works/1/chapters/3',
);

List<Block> _text(String markup) => blocksFrom(markup, base: _address);

/// Enough paragraphs to fill several screens.
final String _long = [
  for (var at = 1; at <= 60; at++)
    '<p>Paragraph $at. The rain had not let up since morning, and nobody in '
            'the house expected that it would before night.</p>'
        .trim(),
].join();

Chapter _chapter({
  String text = '<p>It rained.</p>',
  int? of = 12,
  bool next = true,
  bool previous = true,
  List<Note> before = const [],
  List<Note> after = const [],
  String? title = 'Chapter 3: Rain',
}) => Chapter(
  site: 'ao3',
  title: 'A Study in Rain',
  authors: const ['someone', 'someone_else'],
  here: 3,
  of: of,
  parts: [
    ChapterPart(title: title, before: before, text: _text(text), after: after),
  ],
  previous: previous
      ? Uri.parse('https://archiveofourown.org/works/1/chapters/2')
      : null,
  next: next
      ? Uri.parse('https://archiveofourown.org/works/1/chapters/4')
      : null,
);

/// A picture of one dot, as a site would send it.
final _dot = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

class _Shown {
  final place = ChapterPlace();
  final links = <Uri>[];
  final asked = <String>[];
  int laidOut = 0;
  int touched = 0;
}

Future<_Shown> _show(
  WidgetTester tester,
  Chapter chapter, {
  TextLook look = const TextLook(),
  _Shown? shown,
  PictureOf? pictureOf,
}) async {
  final to = shown ?? _Shown();
  if (shown == null) addTearDown(to.place.dispose);
  await pumpInApp(
    tester,
    ChapterView(
      chapter: chapter,
      look: look,
      place: to.place,
      onLink: to.links.add,
      onNext: chapter.next == null ? null : () => to.asked.add('next'),
      onPrevious: chapter.previous == null
          ? null
          : () => to.asked.add('previous'),
      onLaidOut: () => to.laidOut++,
      onTap: () => to.touched++,
      pictureOf: pictureOf ?? (address) => _dot,
    ),
  );
  return to;
}

Finder _says(String words) => find.textContaining(words, findRichText: true);

void main() {
  setUpAll(loadReaderFonts);
  setUp(() => useDevice('phone'));

  group('a chapter in the reader view', () {
    testWidgets('is the fic, who it is by, the chapter and its text', (
      tester,
    ) async {
      await _show(tester, _chapter());

      expect(find.text('A Study in Rain'), findsOneWidget);
      expect(find.text('by someone, someone_else'), findsOneWidget);
      expect(find.text('Chapter 3: Rain'), findsOneWidget);
      expect(_says('It rained.'), findsOneWidget);
    });

    testWidgets('ends by saying which chapter it was, of how many', (
      tester,
    ) async {
      await _show(tester, _chapter());
      expect(find.text('End of chapter 3 of 12'), findsOneWidget);

      await _show(tester, _chapter(of: null));
      expect(find.text('End of chapter 3 of ?'), findsOneWidget);
    });

    testWidgets('with none after it says it is the newest, and offers no '
        'way on', (tester) async {
      await _show(tester, _chapter(next: false, of: 3));

      expect(
        find.text('End of chapter 3 of 3. That is the newest one.'),
        findsOneWidget,
      );
      expect(find.text('Go to next chapter'), findsNothing);
      expect(find.text('Go to previous chapter'), findsOneWidget);
    });

    testWidgets('leads to the chapters either side', (tester) async {
      final shown = await _show(tester, _chapter());

      await press(tester, 'Go to next chapter');
      await press(tester, 'Go to previous chapter');

      expect(shown.asked, ['next', 'previous']);
    });

    testWidgets('the first has no way back', (tester) async {
      await _show(tester, _chapter(previous: false));

      expect(find.text('Go to previous chapter'), findsNothing);
      expect(find.text('Go to next chapter'), findsOneWidget);
    });

    testWidgets('what its writer says beside it is folded away under its '
        'name until asked for', (tester) async {
      await _show(
        tester,
        _chapter(
          before: [
            Note(NoteKind.summary, _text('<p>In which it rains.</p>')),
            Note(NoteKind.notes, _text('<p>Thank you for reading.</p>')),
          ],
          after: [Note(NoteKind.notes, _text('<p>See you next week.</p>'))],
        ),
      );
      expect(find.text('Chapter summary'), findsOneWidget);
      expect(find.text("Author's notes"), findsNWidgets(2));
      expect(_says('In which it rains.'), findsNothing);

      await press(tester, 'Chapter summary');

      expect(_says('In which it rains.'), findsOneWidget);
      expect(_says('Thank you for reading.'), findsNothing);

      await press(tester, 'Chapter summary');

      expect(_says('In which it rains.'), findsNothing);
    });

    testWidgets('a link in the text is told to whoever shows the chapter, '
        'and nothing is opened here', (tester) async {
      final shown = await _show(
        tester,
        _chapter(
          text:
              '<p>See <a href="https://example.org/map">the map</a> first.</p>',
        ),
      );

      await tester.tapOnText(find.textRange.ofSubstring('the map'));
      await tester.pumpAndSettle();

      expect(shown.links, [Uri.parse('https://example.org/map')]);
      expect(opened, isEmpty);
    });

    testWidgets('something from elsewhere is a button to it', (tester) async {
      final shown = await _show(
        tester,
        _chapter(
          text:
              '<p class="embed"><a href="https://www.example.org/embed/1">'
              'example.org</a></p>',
        ),
      );

      await press(tester, 'Open example.org');

      expect(shown.links, [Uri.parse('https://www.example.org/embed/1')]);
    });

    testWidgets('its text can be selected', (tester) async {
      await _show(tester, _chapter());

      expect(
        find.ancestor(
          of: _says('It rained.'),
          matching: find.byType(SelectionArea),
        ),
        findsOneWidget,
      );
    });
  });

  group('how words are set', () {
    testWidgets('as their writer set them', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p>plain <b>bold</b> <i>italic</i> <u>under</u> <s>struck</s> '
              '<code>typed</code> <small>small</small> '
              '<span style="color:#ff0000">red</span> '
              '<span style="background-color:#ffff00">lit</span> '
              '<mark>marked</mark> <a href="https://example.org/">link</a></p>',
        ),
      );

      expect(styleOf(tester, 'plain').fontWeight, FontWeight.w400);
      expect(styleOf(tester, 'bold').fontWeight, FontWeight.w700);
      expect(styleOf(tester, 'italic').fontStyle, FontStyle.italic);
      expect(styleOf(tester, 'under').decoration, TextDecoration.underline);
      expect(styleOf(tester, 'struck').decoration, TextDecoration.lineThrough);
      expect(styleOf(tester, 'typed').fontFamily, 'Atkinson Hyperlegible Mono');
      expect(styleOf(tester, 'small').fontSize, closeTo(18 * 0.85, 0.01));
      expect(styleOf(tester, 'red').color, const Color(0xFFFF0000));
      expect(styleOf(tester, 'lit').backgroundColor, const Color(0xFFFFFF00));
      expect(styleOf(tester, 'marked').backgroundColor, isNotNull);
      expect(styleOf(tester, 'link').decoration, TextDecoration.underline);
      expect(styleOf(tester, 'link').color, const Color(0xFF1F6B48));
    });

    testWidgets('bold inside text that is bold already is heavier still', (
      tester,
    ) async {
      await _show(
        tester,
        _chapter(text: '<p>plain <b>bold</b></p>'),
        look: const TextLook(weight: 700),
      );

      expect(styleOf(tester, 'plain').fontWeight, FontWeight.w700);
      expect(styleOf(tester, 'bold').fontWeight, FontWeight.w900);
    });

    testWidgets('small capitals are capitals, the small ones smaller', (
      tester,
    ) async {
      await _show(
        tester,
        _chapter(
          text: '<p><span style="font-variant:small-caps">Mr Holmes</span></p>',
        ),
      );

      expect(_says('MR HOLMES'), findsOneWidget);
      expect(styleOf(tester, ' H').fontSize, 18);
      expect(styleOf(tester, 'OLMES').fontSize, closeTo(18 * 0.8, 0.01));
    });

    testWidgets('what a word stands for follows it', (tester) async {
      await _show(
        tester,
        _chapter(
          text: '<p>Say <abbr title="for example">e.g.</abbr> this.</p>',
        ),
      );

      expect(_says('Say e.g. (for example) this.'), findsOneWidget);
    });

    testWidgets('a footnote number is raised, small, and still a link', (
      tester,
    ) async {
      final shown = await _show(
        tester,
        _chapter(
          text: '<p>Wet<sup><a href="https://example.org/n1">†</a></sup>.</p>',
        ),
      );

      expect(styleOf(tester, '†').fontSize, closeTo(18 * 0.75, 0.01));
      expect(
        tester.getCenter(_says('†')).dy,
        lessThan(tester.getCenter(_says('Wet')).dy),
      );
      await tester.tapOnText(find.textRange.ofSubstring('†'));
      await tester.pumpAndSettle();

      expect(shown.links, [Uri.parse('https://example.org/n1')]);
    });

    testWidgets('a raised or lowered link is pressed anywhere on it, in '
        'every typeface: where it is drawn, not where its line had it', (
      tester,
    ) async {
      for (final font in ReaderFont.values) {
        for (final (tag, mark) in [('sup', '†'), ('sub', '‡')]) {
          final shown = await _show(
            tester,
            _chapter(
              text:
                  '<p>Wet<$tag><a href="https://example.org/n1">$mark</a>'
                  '</$tag>.</p>',
            ),
            look: TextLook(font: font),
          );
          final drawn = tester.getRect(_says(mark).last);

          for (final at in [
            drawn.center,
            drawn.topCenter + const Offset(0, 2),
            drawn.bottomCenter - const Offset(0, 2),
          ]) {
            await tester.tapAt(at);
            await tester.pumpAndSettle();
          }

          expect(
            shown.links,
            List.filled(3, Uri.parse('https://example.org/n1')),
            reason: '${font.name} $tag',
          );
        }
      }
    });

    testWidgets('lines sit where a block says, and otherwise as the reader '
        'has them', (tester) async {
      const text =
          '<p>ragged or not</p><p class="ta-center">centred</p>'
          '<p class="ta-right">right</p><p dir="rtl">שלום</p>';
      await _show(tester, _chapter(text: text));

      expect(lineOf(tester, 'ragged or not').textAlign, TextAlign.start);
      expect(lineOf(tester, 'centred').textAlign, TextAlign.center);
      expect(lineOf(tester, 'right').textAlign, TextAlign.right);
      expect(lineOf(tester, 'שלום').textDirection, TextDirection.rtl);

      await _show(
        tester,
        _chapter(text: text),
        look: const TextLook(justified: true),
      );

      expect(lineOf(tester, 'ragged or not').textAlign, TextAlign.justify);
      expect(lineOf(tester, 'centred').textAlign, TextAlign.center);
    });

    testWidgets('a picture is shown, and says what it is of', (tester) async {
      await _show(
        tester,
        _chapter(
          text: '<p><img src="https://example.org/map.png" alt="A map"></p>',
        ),
      );

      expect(find.bySemanticsLabel('A map'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('a picture that does not come is what it was of, in words', (
      tester,
    ) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p><img src="https://example.org/map.png" alt="A map"></p>'
              '<p><img src="https://example.org/other.png"></p>',
        ),
        pictureOf: (address) => MemoryImage(utf8.encode('not a picture')),
      );
      await tester.pumpAndSettle();

      expect(find.text('A map'), findsOneWidget);
      expect(find.text('A picture that could not be shown'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('everything a chapter can hold is drawn, on the narrowest '
        'phone in the largest letters, with nothing off the side', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final shown = await _show(
        tester,
        _chapter(
          text:
              '<h3>A heading</h3><p>Words <b>bold</b>.</p>'
              '<blockquote><p>A letter.</p><p>Signed.</p></blockquote><hr>'
              '<ul><li>one</li><li>two<ol start="9"><li>inner</li></ol></li>'
              '</ul><dl><dt>Term</dt><dd>Meaning</dd></dl>'
              '<pre>typed   as\n  typed</pre>'
              '<table><caption>Stats</caption><tr><th colspan="2">Hero</th>'
              '</tr><tr><td>Strength</td><td>12</td></tr><tr><td>only one'
              '</td></tr></table>'
              '<details><summary>Content notes</summary><p>Rain.</p></details>'
              '<details><p>bare</p></details>'
              '<p><img src="https://example.org/i.png" alt="x"> beside words'
              '</p><p class="embed"><a href="https://example.org/v">v</a></p>'
              '<p>Averyveryveryveryveryveryveryveryveryveryveryveryverylongword'
              '</p>',
        ),
        look: const TextLook(size: 32, margin: 40, weight: 700),
      );

      expect(tester.takeException(), isNull);
      for (final words in ['A heading', 'A letter.', 'inner', 'Meaning']) {
        await reveal(tester, _says(words));
        expect(_says(words), findsOneWidget, reason: words);
      }
      await reveal(tester, find.text('Content notes'));
      await press(tester, 'Content notes');
      expect(_says('Rain.'), findsOneWidget);
      await reveal(tester, find.text('More'));
      await press(tester, 'More');
      expect(_says('bare'), findsOneWidget);
      expect(_says('9.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(shown.place.ready, isTrue);
    });
  });

  group('a touch of the page', () {
    const text =
        '<p>It rained, and <a href="https://example.org/more">went on '
        'raining</a>.</p>';

    testWidgets('on its words or on the paper around them is told, and is '
        'nothing else', (tester) async {
      final shown = await _show(tester, _chapter(text: text));

      await tester.tapOnText(find.textRange.ofSubstring('It rained'));
      await tester.pumpAndSettle();
      expect(shown.touched, 1);

      await tester.tapAt(
        tester.getRect(find.byType(ChapterView)).bottomCenter -
            const Offset(0, 30),
      );
      await tester.pumpAndSettle();
      expect(shown.touched, 2);
      expect(shown.links, isEmpty);
      expect(shown.asked, isEmpty);
    });

    testWidgets('on a link or a button is that link or button’s, and is not '
        'told', (tester) async {
      final shown = await _show(tester, _chapter(text: text));

      await tester.tapOnText(find.textRange.ofSubstring('went on raining'));
      await tester.pumpAndSettle();
      await press(tester, 'Go to next chapter');

      expect(shown.links, [Uri.parse('https://example.org/more')]);
      expect(shown.asked, ['next']);
      expect(shown.touched, 0);
    });

    testWidgets('that moves the page is reading, and is not told', (
      tester,
    ) async {
      final shown = await _show(
        tester,
        _chapter(text: [for (var p = 0; p < 60; p++) '<p>Rain $p.</p>'].join()),
      );

      await tester.drag(find.byType(ChapterView), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(shown.place.through, greaterThan(0));
      expect(shown.touched, 0);
    });

    testWidgets('held on a word chooses it, and is not told; the next touch '
        'lets go of the word, and only the one after is told', (tester) async {
      final shown = await _show(tester, _chapter(text: text));
      final paper =
          tester.getRect(find.byType(ChapterView)).bottomCenter -
          const Offset(0, 30);

      await tester.longPressAt(
        tester.getTopLeft(_says('It rained')) + const Offset(30, 10),
      );
      await tester.pumpAndSettle();
      expect(wordsChosen(tester), isTrue);
      expect(shown.touched, 0);

      await tester.tapAt(paper);
      await tester.pumpAndSettle();
      expect(wordsChosen(tester), isFalse);
      expect(shown.touched, 0);

      await tester.tapAt(paper);
      await tester.pumpAndSettle();
      expect(shown.touched, 1);
    });
  });

  group('the look the reader chose', () {
    testWidgets('is the typeface, size, weight and line spacing of the '
        'text', (tester) async {
      await _show(tester, _chapter());
      var style = styleOf(tester, 'It rained.');
      expect(
        (style.fontFamily, style.fontSize, style.fontWeight, style.height),
        ('Atkinson Hyperlegible Next', 18, FontWeight.w400, 1.55),
      );

      await _show(
        tester,
        _chapter(),
        look: const TextLook(
          font: ReaderFont.literata,
          size: 24,
          weight: 500,
          spacing: 2,
        ),
      );
      style = styleOf(tester, 'It rained.');
      expect(
        (style.fontFamily, style.fontSize, style.fontWeight, style.height),
        ('Literata', 24, FontWeight.w500, 2),
      );
    });

    testWidgets("the phone's own typeface is whatever the phone has", (
      tester,
    ) async {
      await _show(
        tester,
        _chapter(),
        look: const TextLook(font: ReaderFont.phone),
      );

      expect(styleOf(tester, 'It rained.').fontFamily, isNull);
    });

    testWidgets('is the paper and its ink', (tester) async {
      Color paper() => tester
          .widget<ColoredBox>(
            find
                .descendant(
                  of: find.byType(ChapterView),
                  matching: find.byType(ColoredBox),
                )
                .first,
          )
          .color;

      for (final (kind, colour, ink) in [
        (Paper.paper, 0xFFFBF7EF, 0xFF1D1830),
        (Paper.sepia, 0xFFF4ECD8, 0xFF43341F),
        (Paper.dusk, 0xFF1B1730, 0xFFE8E4F0),
        (Paper.black, 0xFF000000, 0xFFD0D0D0),
      ]) {
        await _show(tester, _chapter(), look: TextLook(paper: kind));

        expect(paper(), Color(colour), reason: kind.name);
        expect(styleOf(tester, 'It rained.').color, Color(ink));
      }
    });

    testWidgets('matching the phone is paper by day and dusk by night', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await _show(tester, _chapter());
      expect(styleOf(tester, 'It rained.').color, const Color(0xFF1D1830));

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(styleOf(tester, 'It rained.').color, const Color(0xFFE8E4F0));
    });

    testWidgets("with plain text, a writer's colours are not shown; what "
        'they marked still is', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p><span style="color:#ff0000;background-color:#00ff00">red'
              '</span> <mark>marked</mark></p>',
        ),
        look: const TextLook(colours: false),
      );

      expect(styleOf(tester, 'red').color, const Color(0xFF1D1830));
      expect(styleOf(tester, 'red').backgroundColor, isNull);
      expect(styleOf(tester, 'marked').backgroundColor, isNotNull);
    });

    testWidgets('margins are the room each side of the text', (tester) async {
      for (final margin in TextLook.margins) {
        await _show(tester, _chapter(), look: TextLook(margin: margin));

        expect(
          tester.getTopLeft(_says('It rained.')).dx,
          margin.toDouble(),
          reason: '$margin',
        );
      }
    });

    testWidgets('the phone’s own larger print makes the text larger still, '
        'with nothing off the side', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _show(
        tester,
        _chapter(text: _long),
        look: const TextLook(size: 32),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(_says('Paragraph 1.')).width,
        lessThanOrEqualTo(412),
      );
    });
  });

  group("the reader's place in a chapter", () {
    testWidgets('can be told once the chapter is laid out: the top is '
        'nowhere through it, and not its end', (tester) async {
      final shown = await _show(tester, _chapter(text: _long));

      expect(shown.laidOut, 1);
      expect(shown.place.ready, isTrue);
      expect(shown.place.through, 0);
      expect(shown.place.atEnd, isFalse);
    });

    testWidgets('is how far down the whole of it they have scrolled', (
      tester,
    ) async {
      final shown = await _show(tester, _chapter(text: _long));

      shown.place.goTo(0.5);
      await tester.pumpAndSettle();

      expect(shown.place.through, closeTo(0.5, 0.001));
      expect(shown.place.atEnd, isFalse);
      expect(tester.getBottomLeft(_says('Paragraph 1.')).dy, lessThan(0));
    });

    testWidgets('is its end when the end of the text is on screen, before '
        'the buttons under it are', (tester) async {
      final shown = await _show(tester, _chapter(text: _long));
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final next = find.text('Go to next chapter');
      // Where the text ends on the screen: a line's height under its
      // last line.
      double end() => tester.getBottomLeft(_says('Paragraph 60.')).dy + 18;

      position.jumpTo(position.pixels + end() - 914 - 10);
      await tester.pumpAndSettle();
      expect(end(), 914 + 10);
      expect(shown.place.atEnd, isFalse);

      position.jumpTo(position.pixels + 20);
      await tester.pumpAndSettle();
      expect(end(), 914 - 10);
      expect(shown.place.atEnd, isTrue);
      expect(shown.place.through, lessThan(1));
      expect(tester.getTopLeft(next).dy, greaterThan(914));

      shown.place.goTo(1);
      await tester.pumpAndSettle();

      expect(shown.place.atEnd, isTrue);
      expect(shown.place.through, 1);
      expect(
        tester.getBottomLeft(find.text('End of chapter 3 of 12')).dy,
        lessThanOrEqualTo(914),
      );
    });

    testWidgets('a chapter shorter than the screen is at its end as it '
        'opens', (tester) async {
      final shown = await _show(tester, _chapter());

      expect(shown.place.through, 0);
      expect(shown.place.atEnd, isTrue);
    });

    testWidgets('asked for before the chapter is laid out is where it '
        'opens', (tester) async {
      final shown = _Shown();
      addTearDown(shown.place.dispose);
      expect(shown.place.ready, isFalse);
      expect(shown.place.through, isNull);
      expect(shown.place.atEnd, isFalse);

      shown.place.goTo(0.4);
      await _show(tester, _chapter(text: _long), shown: shown);

      expect(shown.place.through, closeTo(0.4, 0.001));
    });

    testWidgets('is kept when the look changes: as far through, however '
        'the lines fall now', (tester) async {
      final shown = await _show(tester, _chapter(text: _long));
      shown.place.goTo(0.5);
      await tester.pumpAndSettle();
      final chapter = tester
          .widget<ChapterView>(find.byType(ChapterView))
          .chapter;

      for (final look in const [
        TextLook(size: 30),
        TextLook(size: 14, spacing: 2),
        TextLook(font: ReaderFont.openDyslexic, margin: 40),
        TextLook(font: ReaderFont.literata, weight: 700, justified: true),
      ]) {
        await _show(tester, chapter, look: look, shown: shown);

        expect(shown.place.through, closeTo(0.5, 0.002), reason: '$look');
      }
      expect(shown.laidOut, 5);
    });

    testWidgets('another chapter opens at its top, with nothing of the '
        'last one left open', (tester) async {
      final notes = [Note(NoteKind.notes, _text('<p>Thank you.</p>'))];
      final shown = await _show(tester, _chapter(text: _long, before: notes));
      await press(tester, "Author's notes");
      expect(_says('Thank you.'), findsOneWidget);
      shown.place.goTo(0.7);
      await tester.pumpAndSettle();

      await _show(
        tester,
        _chapter(text: _long, before: notes),
        shown: shown,
      );

      expect(shown.place.through, 0);
      expect(_says('Thank you.'), findsNothing);
      expect(shown.laidOut, 2);
    });
  });

  group('a whole fic on one page', () {
    Chapter whole() => Chapter(
      site: 'ao3',
      title: 'A Study in Rain',
      authors: const ['someone'],
      here: 40,
      of: 40,
      parts: [
        for (var at = 1; at <= 40; at++)
          ChapterPart(title: 'Chapter $at', text: _text(_long)),
      ],
    );

    testWidgets('is every chapter, one after another, to its end', (
      tester,
    ) async {
      final shown = await _show(tester, whole());
      expect(find.text('Chapter 1'), findsOneWidget);
      expect(shown.place.atEnd, isFalse);

      await tester.scrollUntilVisible(
        find.text('Chapter 3'),
        2000,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 200,
      );
      expect(shown.place.atEnd, isFalse);

      await tester.scrollUntilVisible(
        find.text('End of chapter 40 of 40. That is the newest one.'),
        20000,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 400,
      );
      await tester.pumpAndSettle();

      expect(shown.place.atEnd, isTrue);
    });

    testWidgets('lays out only the chapters near the screen', (tester) async {
      await _show(tester, whole());

      expect(find.text('Chapter 1'), findsOneWidget);
      expect(find.text('Chapter 20', skipOffstage: false), findsNothing);
      expect(tester.allWidgets.whereType<RichText>().length, lessThan(60 * 5));
    });
  });
}
