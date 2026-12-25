// The reader view: a chapter drawn by the app itself, in the look the
// reader chose, with their place in it there to be told and kept.

// The markup here is written as a page has it: a space between two pieces
// of a string would be a space in what is read.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:convert';

import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/readable.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/infrastructure/reader/chapter_reader.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
  DrawingOf? drawingOf,
  String? language,
  int? out,
}) async {
  final to = shown ?? _Shown();
  if (shown == null) addTearDown(to.place.dispose);
  await pumpInApp(
    tester,
    ChapterView(
      chapter: chapter,
      out: out,
      language: language,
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
      drawingOf:
          drawingOf ??
          (address) => const SvgStringLoader(
            '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="20">'
            '<rect width="40" height="20" fill="#336"/></svg>',
          ),
    ),
  );
  return to;
}

/// Waits until the pictures on the page have really come. Until it has,
/// a picture has no size, and a screen reader is told of nothing that has
/// none.
Future<void> _picturesCome(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pumpAndSettle();
}

/// What a screen reader is told is a picture, down the page.
List<SemanticsNode> _pictures(WidgetTester tester) => [
  for (final node in _nodes(tester))
    if (node.getSemanticsData().flagsCollection.isImage) node,
];

/// The names of what a screen reader is told is a picture, down the page.
List<String> _toldAsPictures(WidgetTester tester) => [
  for (final node in _pictures(tester)) node.getSemanticsData().label,
];

/// The name of every thing a screen reader is told of, down the page.
List<String> _everythingTold(WidgetTester tester) => [
  for (final node in _nodes(tester))
    if (node.getSemanticsData().label.isNotEmpty) node.getSemanticsData().label,
];

List<SemanticsNode> _nodes(WidgetTester tester) {
  final nodes = <SemanticsNode>[];
  void look(SemanticsNode node) {
    // (What is folded into the thing it is in is told as that thing.)
    if (node.isMergedIntoParent) return;
    nodes.add(node);
    node.visitChildren((child) {
      look(child);
      return true;
    });
  }

  look(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return nodes;
}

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
      expect(says('It rained.'), findsOneWidget);
    });

    testWidgets('with a keyboard, Tab goes from link to link as they are '
        'read (a word, a footnote’s mark, one in small capitals, a picture '
        'that is a link), the ring is round each, and Enter opens it', (
      tester,
    ) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      const site = 'https://archiveofourown.org';
      final shown = await _show(
        tester,
        _chapter(
          previous: false,
          next: false,
          text:
              '<p>It rained on <a href="$site/one">the first</a> and on '
              '<a href="$site/two">the second</a> of them'
              '<sup><a href="$site/note">1</a></sup>.</p>'
              '<p><a href="$site/picture"><img src="$site/a.png" alt="A map">'
              '</a></p>'
              '<p>${'It rained. ' * 40}<a href="$site/far">Far down.</a></p>',
        ),
      );
      await _picturesCome(tester);

      final opened = <String>[];
      final at = <Rect>[];
      for (var press = 0; press < 5; press++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        at.add(FocusManager.instance.primaryFocus!.rect);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(shown.links, hasLength(press + 1));
        opened.add(shown.links.last.path);
      }
      expect(opened, ['/one', '/two', '/note', '/picture', '/far']);
      // Each where its own words are, not round the whole paragraph.
      for (final rect in [at[0], at[1], at[2], at[4]]) {
        expect(rect.width, lessThan(120));
        expect(rect.height, lessThan(50));
      }
      expect(at[0].right, lessThanOrEqualTo(at[1].left + 412));
      expect(at.toSet(), hasLength(5));
    });

    testWidgets('a link further down than the screen comes into sight when '
        'the keyboard comes to it', (tester) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      await _show(
        tester,
        _chapter(
          previous: false,
          next: false,
          // (One paragraph of some screens, the link in the middle.)
          text:
              '<p>${'It rained, and it went on raining. ' * 120}'
              '<a href="https://archiveofourown.org/far">Far down.</a> '
              '${'It rained, and it went on raining. ' * 120}</p>',
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      final on = FocusManager.instance.primaryFocus!.rect;
      expect(on.top, greaterThanOrEqualTo(0));
      expect(on.bottom, lessThanOrEqualTo(914));
    });

    testWidgets('its links are not told twice to a screen reader for being '
        'stops of the keyboard', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(
        tester,
        _chapter(
          text:
              '<p>It <a href="https://archiveofourown.org/one">rained</a>.'
              '</p>',
        ),
      );
      expect(
        _everythingTold(tester).where((said) => said.contains('rained')),
        hasLength(1),
      );
      handle.dispose();
    });

    testWidgets('ends by saying which chapter it was, of how many', (
      tester,
    ) async {
      await _show(tester, _chapter());
      expect(find.text('End of chapter 3 of 12'), findsOneWidget);

      await _show(tester, _chapter(of: null));
      expect(find.text('End of chapter 3 of ?'), findsOneWidget);
    });

    testWidgets('where the screen it is on says how many chapters are out, '
        'its end says that number: one total on a screen, not two', (
      tester,
    ) async {
      await _show(tester, _chapter(), out: 7);
      expect(find.text('End of chapter 3 of 7'), findsOneWidget);
      expect(find.textContaining('of 12'), findsNothing);

      await _show(tester, _chapter(next: false), out: 3);
      expect(
        find.text('End of chapter 3 of 3. That is the newest one.'),
        findsOneWidget,
      );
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
      expect(says('In which it rains.'), findsNothing);

      await press(tester, 'Chapter summary');

      expect(says('In which it rains.'), findsOneWidget);
      expect(says('Thank you for reading.'), findsNothing);

      await press(tester, 'Chapter summary');

      expect(says('In which it rains.'), findsNothing);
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
          of: says('It rained.'),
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
              '<span style="color:#b3261e">red</span> '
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
      expect(styleOf(tester, 'red').color, const Color(0xFFB3261E));
      expect(styleOf(tester, 'lit').backgroundColor, const Color(0xFFFFFF00));
      expect(styleOf(tester, 'marked').backgroundColor, isNotNull);
      expect(styleOf(tester, 'link').decoration, TextDecoration.underline);
      expect(styleOf(tester, 'link').color, const Color(0xFF1F6B48));
    });

    testWidgets("a writer's colour that would not read on the paper is "
        'drawn as near it as reads, on whatever paper, and on a ground of '
        "the writer's own", (tester) async {
      const text =
          '<p><span style="color:#b3261e">red</span> '
          '<span style="color:#000080">navy</span> '
          '<span style="color:#fff59d">pale</span></p>'
          '<div style="background-color:#fff9c4"><p>Boxed.</p></div>';
      double on(String words, int ground) => contrastOf(
        styleOf(tester, words).color!.toARGB32() & 0xFFFFFF,
        ground,
      );

      for (final kind in Paper.values) {
        await _show(
          tester,
          _chapter(text: text),
          look: TextLook(paper: kind),
        );
        final paper = PaperColours.of(kind, phoneIsDark: false).paper;
        for (final words in ['red', 'navy', 'pale']) {
          expect(
            on(words, paper),
            greaterThanOrEqualTo(4.5),
            reason: '$words on ${kind.name}',
          );
        }
        // The reader's own ink, on the writer's pale box.
        expect(
          on('Boxed.', 0xFFF9C4),
          greaterThanOrEqualTo(4.5),
          reason: 'in the box on ${kind.name}',
        );
      }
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

      expect(says('MR HOLMES'), findsOneWidget);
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

      expect(says('Say e.g. (for example) this.'), findsOneWidget);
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
        tester.getCenter(says('†')).dy,
        lessThan(tester.getCenter(says('Wet')).dy),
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
          final drawn = tester.getRect(says(mark).last);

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

    testWidgets('the page’s headings are in their order: the fic’s name is '
        'the first, the chapter’s is under it, and the writer’s own are '
        'under that, however the writer numbered them', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<h1>Part One</h1><p>It rained.</p>'
              '<h4>Later</h4><p>It still rained.</p>',
        ),
      );

      int levelOf(String heading) => tester
          .widget<Semantics>(
            find
                .ancestor(
                  of: find.text(heading, findRichText: true),
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics &&
                        (widget.properties.header ?? false),
                  ),
                )
                .first,
          )
          .properties
          .headingLevel!;
      expect(levelOf('A Study in Rain'), 1);
      expect(levelOf('Chapter 3: Rain'), 2);
      expect(levelOf('Part One'), 3);
      expect(levelOf('Later'), 4);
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

    testWidgets('a picture nobody described says that it is one: someone '
        'listening knows there is something they are not told', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p>Before.</p><p><img src="https://example.org/art.png"></p>'
              '<p><img src="https://example.org/crest.svg"></p>',
        ),
      );
      await _picturesCome(tester);

      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(_toldAsPictures(tester), [
        'Picture without a description',
        'Picture without a description',
      ]);
    });

    testWidgets('a picture its writer gave an empty description is an '
        'ornament: it is shown, and someone listening is not told of it', (
      tester,
    ) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p>Before.</p>'
              '<p><img src="https://example.org/line.png" alt=""></p>'
              '<p>see <img src="https://example.org/leaf.png" alt=" "> it</p>'
              '<p><img src="https://example.org/crest.svg" alt=""></p>',
        ),
      );
      await _picturesCome(tester);

      expect(find.byType(Image), findsNWidgets(2));
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(_toldAsPictures(tester), isEmpty);
    });

    testWidgets('a picture that is a link is one thing to someone listening: '
        'what it is of, that it is a picture, and that it leads somewhere. '
        'One nobody described has a name to press it by, an ornament too', (
      tester,
    ) async {
      final shown = await _show(
        tester,
        _chapter(
          text:
              '<p><a href="https://example.org/full.png"><img '
              'src="https://example.org/small.png" alt="A map"></a></p>'
              '<p><a href="https://example.org/art"><img '
              'src="https://example.org/art.png"></a></p>'
              '<p><a href="https://example.org/next"><img '
              'src="https://example.org/arrow.png" alt=""></a></p>',
        ),
      );
      await _picturesCome(tester);

      expect(_toldAsPictures(tester), [
        'A map',
        'Picture without a description',
        'Picture without a description',
      ]);
      final told = _pictures(tester);
      for (final picture in told) {
        expect(
          picture,
          isSemantics(isLink: true, isImage: true, hasTapAction: true),
          reason: picture.label,
        );
      }
      for (final picture in told) {
        tester.semantics.tap(find.semantics.byPredicate((it) => it == picture));
      }
      await tester.pumpAndSettle();

      expect(shown.links, [
        Uri.parse('https://example.org/full.png'),
        Uri.parse('https://example.org/art'),
        Uri.parse('https://example.org/next'),
      ]);
    });

    testWidgets('a picture that does not come is told by the words shown '
        'for it, once; an ornament that does not come is shown so, and not '
        'told', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p><img src="https://example.org/map.png" alt="A map"></p>'
              '<p><img src="https://example.org/line.png" alt=""></p>',
        ),
        pictureOf: (address) => MemoryImage(utf8.encode('not a picture')),
      );
      await tester.pumpAndSettle();

      expect(find.text('A map'), findsOneWidget);
      expect(find.text('A picture that could not be shown'), findsOneWidget);
      expect(
        _everythingTold(tester).where((told) => told.contains('icture')),
        isEmpty,
      );
      expect(_everythingTold(tester).where((told) => told.contains('A map')), [
        'A map',
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a picture drawn from lines and shapes (an SVG) is drawn, '
        'as a browser draws it; one that will not draw is its words', (
      tester,
    ) async {
      final asked = <Uri>[];
      await _show(
        tester,
        _chapter(
          text:
              '<p><img src="https://example.org/crest.SVG" alt="A crest"></p>'
              '<p><img src="https://example.org/map.png" alt="A map"></p>',
        ),
        drawingOf: (address) {
          asked.add(address);
          return const SvgStringLoader(
            '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="20">'
            '<rect width="40" height="20" fill="#336"/></svg>',
          );
        },
      );
      await tester.pumpAndSettle();

      expect(asked, [Uri.parse('https://example.org/crest.SVG')]);
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.bySemanticsLabel('A crest'), findsOneWidget);
      expect(find.text('A crest'), findsNothing);
      expect(find.byType(Image), findsOneWidget);

      await _show(
        tester,
        _chapter(
          text:
              '<p><img src="https://example.org/crest.svg" alt="A crest"></p>',
        ),
        drawingOf: (address) => const SvgStringLoader('not a drawing'),
      );
      await tester.pumpAndSettle();

      expect(find.text('A crest'), findsOneWidget);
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
        await reveal(tester, says(words));
        expect(says(words), findsOneWidget, reason: words);
      }
      await reveal(tester, find.text('Content notes'));
      await press(tester, 'Content notes');
      expect(says('Rain.'), findsOneWidget);
      await reveal(tester, find.text('Details'));
      await press(tester, 'Details');
      expect(says('bare'), findsOneWidget);
      expect(says('9.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(shown.place.ready, isTrue);
    });
  });

  group('how a chapter is set out', () {
    double gap(WidgetTester tester, String above, String below) =>
        tester.getRect(says(below)).top - tester.getRect(says(above)).bottom;

    testWidgets("the room between things is what a page gives each: a line's "
        'height after a paragraph, none between lines that are not '
        'paragraphs, more round a heading and a rule, and between two '
        'things the larger of what each asks for, not both', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p>Alpha.</p><p>Bravo.</p><div>Charlie.</div><div>Delta.</div>'
              '<h3>Echo.</h3><p>Foxtrot.</p><hr><p>Golf.</p>'
              '<blockquote><p>Hotel.</p></blockquote><p>India.</p>'
              '<ul><li>Juliet.</li><li>Kilo.<ul><li>Lima.</li></ul></li></ul>'
              '<p>Mike.</p><pre>November.</pre><div>Oscar.</div>',
        ),
      );
      const em = 18.0;

      for (final (above, below, room) in [
        ('Alpha.', 'Bravo.', em),
        ('Bravo.', 'Charlie.', em),
        ('Charlie.', 'Delta.', 0.0),
        ('Delta.', 'Echo.', 1.6 * em),
        ('Echo.', 'Foxtrot.', 0.8 * em),
        // (The rule itself is a line thick.)
        ('Foxtrot.', 'Golf.', 2 * em + 1 + 2 * em),
        ('Golf.', 'Hotel.', em),
        ('Hotel.', 'India.', em),
        ('India.', 'Juliet.', em),
        ('Juliet.', 'Kilo.', 0.0),
        ('Kilo.', 'Lima.', 0.0),
        ('Lima.', 'Mike.', em),
        ('Mike.', 'November.', em),
        ('November.', 'Oscar.', em),
      ]) {
        expect(
          gap(tester, above, below),
          closeTo(room, 0.01),
          reason: '$above to $below',
        );
      }
    });

    testWidgets("round a chapter's title, what its writer says beside it "
        'and its end there is the room a page gives them, and a heading '
        'that opens the text keeps its own', (tester) async {
      const em = 18.0;
      await _show(
        tester,
        _chapter(
          text: '<p>Alpha.</p><p>Bravo.</p>',
          before: [
            Note(NoteKind.summary, _text('<p>Charlie.</p>')),
            Note(NoteKind.notes, _text('<p>Delta.</p>')),
          ],
          after: [Note(NoteKind.notes, _text('<p>Echo.</p>'))],
        ),
      );
      Rect note(Finder name) => tester.getRect(
        find.ancestor(of: name, matching: find.byType(DecoratedBox)).first,
      );

      expect(tester.getRect(says('A Study in Rain')).top, 1.3 * 1.45 * em);
      expect(
        gap(tester, 'A Study in Rain', 'by someone'),
        closeTo(0.25 * 1.45 * em, 0.01),
      );
      expect(
        gap(tester, 'by someone', 'Chapter 3: Rain'),
        closeTo(2 * 1.15 * em, 0.01),
      );
      final summary = note(find.text('Chapter summary'));
      final notes = note(find.text("Author's notes").first);
      expect(
        summary.top - tester.getRect(says('Chapter 3: Rain')).bottom,
        closeTo(1.15 * em, 0.01),
      );
      expect(notes.top - summary.bottom, closeTo(em, 0.01));
      expect(
        tester.getRect(says('Alpha.')).top - notes.bottom,
        closeTo(em, 0.01),
      );
      final after = note(find.text("Author's notes").last);
      expect(
        after.top - tester.getRect(says('Bravo.')).bottom,
        closeTo(em, 0.01),
      );
      // (The button has a little room of its own.)
      expect(
        tester.getRect(find.byType(FilledButton)).top - after.bottom,
        closeTo(2.5 * em + 6, 4.01),
      );

      await _show(
        tester,
        _chapter(text: '<h3>Foxtrot.</h3><p>Golf.</p>', title: null),
      );

      expect(gap(tester, 'by someone', 'Foxtrot.'), closeTo(1.6 * em, 0.01));

      await _show(tester, _chapter(text: '<p>Golf.</p>', title: null));

      expect(
        gap(tester, 'by someone', 'Golf.'),
        closeTo(1.2 * 0.95 * em, 0.01),
      );
    });

    testWidgets('justified is for the paragraphs of the text: not a '
        'heading, a line that is no paragraph, typed text, or what a '
        'writer says beside the text', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p>Alpha.</p><div>Bravo.</div><h3>Charlie.</h3>'
              '<pre>Delta.</pre><ul><li>Echo.</li><li><p>Foxtrot.</p></li></ul>',
          before: [Note(NoteKind.notes, _text('<p>Golf.</p>'))],
        ),
        look: const TextLook(justified: true),
      );
      await press(tester, "Author's notes");

      expect(lineOf(tester, 'Alpha.').textAlign, TextAlign.justify);
      expect(lineOf(tester, 'Foxtrot.').textAlign, TextAlign.justify);
      for (final words in ['Bravo.', 'Charlie.', 'Delta.', 'Echo.', 'Golf.']) {
        expect(lineOf(tester, words).textAlign, TextAlign.start, reason: words);
      }
    });

    testWidgets('letters are as heavy as their writer said: a number is '
        'that number, bold inside it a step up, and a heading is bold '
        'however light the text', (tester) async {
      const text =
          '<p>plain <span style="font-weight:300">light <b>lifted</b></span> '
          '<span style="font-weight:500">medium</span> '
          '<b style="font-weight:normal">unbold</b></p>'
          '<h3>Heading <b>heavier</b></h3>'
          '<table><tr><th>Cellhead</th><td>Ordinary</td></tr></table>';
      await _show(tester, _chapter(text: text));

      expect(styleOf(tester, 'plain').fontWeight, FontWeight.w400);
      expect(styleOf(tester, 'light').fontWeight, FontWeight.w300);
      expect(styleOf(tester, 'lifted').fontWeight, FontWeight.w400);
      expect(styleOf(tester, 'medium').fontWeight, FontWeight.w500);
      expect(styleOf(tester, 'unbold').fontWeight, FontWeight.w400);
      expect(styleOf(tester, 'Heading').fontWeight, FontWeight.w700);
      expect(styleOf(tester, 'heavier').fontWeight, FontWeight.w900);
      expect(styleOf(tester, 'Cellhead').fontWeight, FontWeight.w700);
      expect(styleOf(tester, 'Ordinary').fontWeight, FontWeight.w400);

      await _show(
        tester,
        _chapter(text: text),
        look: const TextLook(weight: 300),
      );

      expect(styleOf(tester, 'plain').fontWeight, FontWeight.w300);
      expect(styleOf(tester, 'Heading').fontWeight, FontWeight.w700);
      expect(styleOf(tester, 'Chapter 3: Rain').fontWeight, FontWeight.w700);
      expect(styleOf(tester, 'Cellhead').fontWeight, FontWeight.w700);
    });

    testWidgets('a link its writer took the line from under has none', (
      tester,
    ) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p><a href="https://example.org/a" '
              'style="text-decoration:none">bare</a> '
              '<a href="https://example.org/b">lined</a></p>',
        ),
      );

      expect(
        styleOf(tester, 'bare').decoration,
        anyOf(isNull, TextDecoration.none),
      );
      expect(styleOf(tester, 'bare').color, const Color(0xFF1F6B48));
      expect(styleOf(tester, 'lined').decoration, TextDecoration.underline);
    });

    testWidgets('what several words stand for is said once, after the last '
        'of them', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<p>Say <abbr title="for example">e.<i>g</i>.</abbr> this, and '
              '<span title="again">so</span> <span title="again">on</span>.'
              '</p>',
        ),
      );

      expect(
        lineOf(tester, 'Say').text.toPlainText(),
        'Say e.g. (for example) this, and so (again) on (again).',
      );
    });

    testWidgets('a list inside a list has another mark; what is written '
        'between the items has none, and no number', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<ul><li>Alpha.<ul><li>Bravo.<ul><li>Charlie.<ul><li>Delta.'
              '</li></ul></li></ul></li></ul></li></ul>'
              '<ol><li>Echo.</li><ol><li>Foxtrot.</li></ol><li>Golf.</li></ol>',
        ),
      );

      // A dot, a ring, then squares: drawn, whatever the typeface has.
      final marks = [
        for (final mark in tester.widgetList<Container>(
          find.descendant(
            of: find.bySemanticsLabel('•'),
            matching: find.byType(Container),
          ),
        ))
          mark.decoration! as BoxDecoration,
      ];
      expect(marks, hasLength(4));
      expect(
        (marks[0].shape, marks[0].color, marks[0].border),
        (BoxShape.circle, const Color(0xFF1D1830), null),
      );
      expect((marks[1].shape, marks[1].color), (BoxShape.circle, null));
      expect(marks[1].border, isNotNull);
      for (final square in marks.skip(2)) {
        expect(
          (square.shape, square.color),
          (BoxShape.rectangle, const Color(0xFF1D1830)),
        );
      }
      expect(find.text('1.'), findsNWidgets(2));
      expect(find.text('2.'), findsOneWidget);
      expect(find.text('3.'), findsNothing);
      // Set in with the items, and further.
      expect(
        tester.getRect(says('Foxtrot.')).left,
        greaterThan(tester.getRect(says('Echo.')).left),
      );
    });

    Finder behind(Color colour) => find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == colour,
    );

    testWidgets('what a writer put behind a whole box is behind all of it, '
        'unless the reader has plain text', (tester) async {
      const text =
          '<div style="background-color:#ffff00"><p>Alpha.</p><p>Bravo.</p>'
          '</div>';
      await _show(tester, _chapter(text: text));

      final box = tester.getRect(behind(const Color(0xFFFFFF00)));
      expect(box.top, tester.getRect(says('Alpha.')).top);
      expect(box.bottom, tester.getRect(says('Bravo.')).bottom);
      expect(box.width, 412 - 2 * 22);
      expect(styleOf(tester, 'Alpha.').backgroundColor, isNull);

      await _show(
        tester,
        _chapter(text: text),
        look: const TextLook(colours: false),
      );

      expect(behind(const Color(0xFFFFFF00)), findsNothing);
      expect(says('Alpha.'), findsOneWidget);
    });

    testWidgets('a list, a quotation and a table said to run right to left '
        'are set out from the right', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<ul dir="rtl"><li>Alpha.</li></ul>'
              '<div dir="rtl"><blockquote>Bravo.</blockquote></div>'
              '<table dir="rtl"><tr><td>Charlie.</td><td>Delta.</td></tr>'
              '</table>',
        ),
      );

      expect(
        tester.getRect(find.bySemanticsLabel('•')).left,
        greaterThan(tester.getRect(says('Alpha.')).right - 1),
      );
      expect(lineOf(tester, 'Bravo.').textDirection, TextDirection.rtl);
      expect(
        tester.getRect(says('Charlie.')).left,
        greaterThan(tester.getRect(says('Delta.')).right),
      );
    });

    testWidgets('small words written over a word are over it, small', (
      tester,
    ) async {
      await _show(
        tester,
        _chapter(text: '<p>read <ruby>word<rt>over</rt></ruby> so</p>'),
      );

      expect(styleOf(tester, 'over').fontSize, closeTo(9, 0.01));
      expect(styleOf(tester, 'word').fontSize, anyOf(isNull, 18));
      final over = tester.getRect(says('over').last);
      final word = tester.getRect(says('word').last);
      expect(over.bottom, lessThanOrEqualTo(word.top + 0.01));
      expect(over.center.dx, closeTo(word.center.dx, 0.01));
      expect(
        tester.getRect(says('read')).contains(word.center),
        isTrue,
        reason: 'the word is in its line',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('text set as typed keeps how its words were set, and its '
        'links', (tester) async {
      final shown = await _show(
        tester,
        _chapter(
          text:
              '<pre>if <b>xyz</b>:\n    <a href="https://example.org/go">go'
              '</a></pre>',
        ),
      );

      expect(lineOf(tester, 'xyz').text.toPlainText(), 'if xyz:\n    go');
      expect(styleOf(tester, 'xyz').fontWeight, FontWeight.w700);
      expect(styleOf(tester, 'xyz').fontFamily, 'Atkinson Hyperlegible Mono');
      expect(styleOf(tester, 'if ').fontFamily, 'Atkinson Hyperlegible Mono');
      await tester.tapOnText(find.textRange.ofSubstring('go'));
      await tester.pumpAndSettle();

      expect(shown.links, [Uri.parse('https://example.org/go')]);
    });

    testWidgets('a picture inside a link leads where the link leads, alone '
        'or among words', (tester) async {
      final shown = await _show(
        tester,
        _chapter(
          text:
              '<p><a href="https://example.org/full.png"><img '
              'src="https://example.org/small.png" alt="A map"></a></p>'
              '<p>see <a href="/works/9"><img src="https://example.org/i.png" '
              'alt="An arrow"> it</a></p>'
              '<p><img src="https://example.org/plain.png" alt="Plain"></p>',
        ),
      );

      await tester.tap(find.bySemanticsLabel('A map'));
      await tester.tap(find.bySemanticsLabel('An arrow'));
      await tester.tap(find.bySemanticsLabel('Plain'));
      await tester.pumpAndSettle();

      expect(shown.links, [
        Uri.parse('https://example.org/full.png'),
        Uri.parse('https://archiveofourown.org/works/9'),
      ]);
    });

    testWidgets('a picture far down a chapter is fetched when the reader '
        'comes near it, not as the chapter opens', (tester) async {
      final fetched = <Uri>[];
      final shown = await _show(
        tester,
        _chapter(
          text:
              '<p><img src="https://example.org/near.png" alt="Near"></p>'
              '$_long<p><img src="https://example.org/far.png" alt="Far"></p>',
        ),
        pictureOf: (address) {
          fetched.add(address);
          return _dot;
        },
      );
      await tester.pumpAndSettle();

      expect(fetched.toSet(), {Uri.parse('https://example.org/near.png')});
      expect(find.byType(Image), findsOneWidget);
      // (What it is of is said all the same, to someone who cannot see.)
      expect(find.bySemanticsLabel('Far'), findsOneWidget);

      shown.place.goTo(1);
      await tester.pumpAndSettle();

      expect(fetched.toSet(), {
        Uri.parse('https://example.org/near.png'),
        Uri.parse('https://example.org/far.png'),
      });
      expect(find.byType(Image), findsNWidgets(2));
    });
  });

  group('a table', () {
    final table = find.byWidgetPredicate(
      (widget) => '${widget.runtimeType}' == '_SpanTable',
    );
    double sideways(WidgetTester tester) => tester
        .state<ScrollableState>(
          find.ancestor(of: table, matching: find.byType(Scrollable)).first,
        )
        .position
        .maxScrollExtent;

    testWidgets('has cells across several columns and down several rows, '
        'each where a page has it', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<table><caption>Stats</caption>'
              '<tr><td rowspan="2">Tall</td><td>Alpha</td><td>Bravo</td></tr>'
              '<tr><td>Charlie</td><td rowspan="9">Delta</td></tr>'
              '<tr><td colspan="2">Wide</td></tr></table>',
        ),
      );
      Rect at(String words) => tester.getRect(says(words));
      final whole = tester.getRect(table);

      expect(at('Alpha').left, greaterThan(at('Tall').right));
      expect(at('Bravo').left, greaterThan(at('Alpha').right));
      expect(at('Charlie').left, at('Alpha').left);
      expect(at('Charlie').top, greaterThan(at('Alpha').bottom));
      // Down two rows, and in the middle of them.
      expect(
        at('Tall').center.dy,
        closeTo((at('Alpha').top + at('Charlie').bottom) / 2, 0.01),
      );
      // Under the cell it follows on from, and no further down than the
      // table goes.
      expect(at('Delta').left, at('Bravo').left);
      expect(at('Delta').top, greaterThan(at('Bravo').bottom));
      expect(at('Delta').bottom, lessThan(whole.bottom));
      expect(at('Wide').left, at('Tall').left);
      expect(at('Wide').top, greaterThan(at('Charlie').bottom));
      // What it is called, over the middle of it.
      expect(at('Stats').bottom, lessThan(at('Alpha').top));
      expect(at('Stats').center.dx, closeTo(whole.center.dx, 0.01));
      // No wider than what is in it.
      expect(whole.width, lessThan(250));
      expect(whole.left, 22);
      expect(sideways(tester), 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with more in it than fits is as wide as the page, its '
        'lines broken; one with a word too long for that is moved sideways', (
      tester,
    ) async {
      final sentence = List.filled(12, 'several words').join(' ');
      await _show(
        tester,
        _chapter(
          text:
              '<table><tr><td>$sentence</td><td>Short</td>'
              '<td>$sentence</td></tr></table>',
        ),
      );

      expect(tester.getRect(table).width, closeTo(412 - 2 * 22, 0.01));
      expect(sideways(tester), 0);
      expect(
        tester.getRect(says('Short')).height,
        lessThan(tester.getRect(says(sentence).first).height),
      );

      await _show(
        tester,
        _chapter(
          text:
              '<table><tr><td>${'long' * 30}</td><td>${'word' * 30}</td></tr>'
              '</table>',
        ),
      );

      expect(tester.getRect(table).width, greaterThan(412));
      expect(sideways(tester), greaterThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('is drawn with a line round each cell, and what its writer '
        'put behind one', (tester) async {
      const text =
          '<table><tr style="background-color:#ffff00"><td>Alpha</td>'
          '<td style="background-color:#00ffff">Bravo</td></tr></table>';
      await _show(tester, _chapter(text: text));

      expect(
        table,
        paints
          ..rect(color: const Color(0xFFFFFF00))
          ..rect(style: PaintingStyle.stroke, strokeWidth: 1)
          ..rect(color: const Color(0xFF00FFFF))
          ..rect(style: PaintingStyle.stroke, strokeWidth: 1),
      );

      await _show(
        tester,
        _chapter(text: text),
        look: const TextLook(colours: false),
      );

      expect(table, isNot(paints..rect(color: const Color(0xFFFFFF00))));
    });

    testWidgets('holds whatever a line can: raised words, small words '
        'over a word, a picture', (tester) async {
      await _show(
        tester,
        _chapter(
          text:
              '<table><tr><td>x<sup>2</sup> and H<sub>2</sub>O</td>'
              '<td><ruby>word<rt>over</rt></ruby></td>'
              '<td><img src="https://example.org/i.png" alt="i"> beside</td>'
              '</tr><tr><td colspan="3"><ul><li>Alpha</li></ul>'
              '<blockquote>Bravo</blockquote></td></tr></table>',
        ),
      );

      expect(tester.takeException(), isNull);
      expect(says('over'), findsWidgets);
      expect(says('Bravo'), findsOneWidget);
      expect(tester.getRect(table).width, lessThanOrEqualTo(412 - 2 * 22));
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
        tester.getTopLeft(says('It rained')) + const Offset(30, 10),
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
          tester.getTopLeft(says('It rained.')).dx,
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
        tester.getSize(says('Paragraph 1.')).width,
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
      expect(tester.getBottomLeft(says('Paragraph 1.')).dy, lessThan(0));
    });

    testWidgets('is its end when the end of the text is on screen, before '
        'the buttons under it are', (tester) async {
      final shown = await _show(tester, _chapter(text: _long));
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final next = find.text('Go to next chapter');
      // Where the text ends on the screen: under its last line.
      double end() => tester.getBottomLeft(says('Paragraph 60.')).dy;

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
      expect(says('Thank you.'), findsOneWidget);
      shown.place.goTo(0.7);
      await tester.pumpAndSettle();

      await _show(
        tester,
        _chapter(text: _long, before: notes),
        shown: shown,
      );

      expect(shown.place.through, 0);
      expect(says('Thank you.'), findsNothing);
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

  // (A screen reader reads words out in the voice of the language it is
  // told they are in: a Russian chapter in an English voice is noise.)
  group('a chapter of a fic in another language than the app’s', () {
    /// The language a screen reader is told the thing named [name] is in:
    /// told of the thing, or else of the whole of its name (as it is of a
    /// link in a line). Null: none, so the app's own.
    Locale? toldIn(WidgetTester tester, String name) {
      final named = [
        for (final node in _nodes(tester))
          if (node.getSemanticsData().label == name) node,
      ];
      expect(named, hasLength(1), reason: name);
      final told = named.single.getSemanticsData();
      return told.locale ??
          told.attributedLabel.attributes
              .whereType<LocaleStringAttribute>()
              .where((of) => of.range == TextRange(start: 0, end: name.length))
              .firstOrNull
              ?.locale;
    }

    Chapter letters() => Chapter(
      site: 'ao3',
      title: 'Письма из ниоткуда',
      authors: const ['Зимняя Вишня'],
      here: 3,
      of: 12,
      parts: [
        ChapterPart(
          title: 'Chapter 3: Маяк',
          before: [Note(NoteKind.notes, _text('<p>Спасибо, что читаете.</p>'))],
          text: _text(
            '<p>Шёл дождь.</p>'
            '<p>См. <a href="https://example.org/map">карту</a> сначала.</p>'
            '<p>Знак <img src="https://example.org/sign.png"> у двери.</p>'
            '<p><img src="https://example.org/art.png" alt="Маяк ночью"></p>'
            '<p><img src="https://example.org/more.png"></p>'
            '<details><summary>Примечания</summary><p>Дождь.</p></details>'
            '<details><p>Ещё дождь.</p></details>'
            '<p class="embed"><a href="https://www.example.org/embed/1">'
            'example.org</a></p>',
          ),
        ),
      ],
      previous: Uri.parse('https://archiveofourown.org/works/1/chapters/2'),
      next: Uri.parse('https://archiveofourown.org/works/1/chapters/4'),
    );

    /// Opens everything folded away on the page.
    Future<void> openAll(WidgetTester tester) async {
      for (final fold in ["Author's notes", 'Примечания', 'Details']) {
        await press(tester, fold);
      }
      await _picturesCome(tester);
    }

    testWidgets('its own words are told in its language: the fic’s name, '
        'its text, a link in it, what a picture is of, the name its writer '
        'gave something folded away, and what its writer says beside '
        'it', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(tester, letters(), language: 'Русский');
      await openAll(tester);

      for (final words in [
        'Письма из ниоткуда',
        'Шёл дождь.',
        // A link in a line, and the words either side of it: each a thing
        // of its own.
        'См. ',
        'карту',
        ' сначала.',
        'Маяк ночью',
        'Примечания',
        'Дождь.',
        'Ещё дождь.',
        'Спасибо, что читаете.',
      ]) {
        expect(toldIn(tester, words), const Locale('ru'), reason: words);
      }
      handle.dispose();
    });

    testWidgets('a name that has none of the letters of the fic’s language '
        '(a fic in Russian called by an English name) is told as the app’s '
        'own words are; its text is told in Russian', (tester) async {
      final handle = tester.ensureSemantics();
      final chapter = letters();
      await _show(
        tester,
        Chapter(
          site: chapter.site,
          title: 'Letters from Nowhere',
          authors: chapter.authors,
          here: chapter.here,
          of: chapter.of,
          parts: chapter.parts,
          previous: chapter.previous,
          next: chapter.next,
        ),
        language: 'Русский',
      );

      expect(toldIn(tester, 'Letters from Nowhere'), isNull);
      expect(toldIn(tester, 'Шёл дождь.'), const Locale('ru'));
      handle.dispose();
    });

    testWidgets('what the app says itself is told in the app’s language, '
        'around the chapter and inside it: the names of what is folded '
        'away, a picture nobody described, the way to something from '
        'elsewhere, the ways on', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(tester, letters(), language: 'Русский');
      await openAll(tester);

      // Inside the text, where its language is told of all around them.
      for (final words in ['Details', 'Open example.org']) {
        expect(toldIn(tester, words), const Locale('en'), reason: words);
      }
      // (One on lines of its own, and one standing in a line of words.)
      expect(
        [
          for (final picture in _pictures(tester))
            if (picture.getSemanticsData().label ==
                'Picture without a description')
              picture.getSemanticsData().locale,
        ],
        [const Locale('en'), const Locale('en')],
      );
      // Outside it, where none is told.
      for (final words in [
        'by Зимняя Вишня',
        "Author's notes",
        'Go to next chapter',
        'Go to previous chapter',
        'End of chapter 3 of 12',
      ]) {
        expect(toldIn(tester, words), isNull, reason: words);
      }
      // (Its first words are the site's, the rest its writer's: one name,
      // told as the app's own.)
      expect(toldIn(tester, 'Chapter 3: Маяк'), isNull);
      handle.dispose();
    });

    testWidgets('a language is one more thing told, and changes nothing '
        'else: every name is told as it was, in the same order, and what '
        'is pressed is pressed as it was', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(tester, letters());
      await openAll(tester);
      final plain = _everythingTold(tester);
      List<String> pressed() => [
        for (final node in _nodes(tester))
          if (node.getSemanticsData().hasAction(SemanticsAction.tap))
            node.getSemanticsData().label,
      ];
      final plainPressed = pressed();

      final shown = await _show(tester, letters(), language: 'Русский');
      await openAll(tester);

      expect(_everythingTold(tester), plain);
      expect(pressed(), plainPressed);
      expect(plainPressed, containsAll(['карту', 'Примечания', 'Details']));
      await press(tester, 'Open example.org');
      expect(shown.links, [Uri.parse('https://www.example.org/embed/1')]);
      handle.dispose();
    });

    testWidgets('a chapter in the app’s own language, or of a fic whose '
        'language is not known, is told as it always was: no language, '
        'and nothing more for a screen reader to go through', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(tester, letters());
      await openAll(tester);
      final before = _nodes(tester).length;

      for (final language in ['English', 'Klingon']) {
        await _show(tester, letters(), language: language);
        await openAll(tester);

        expect(_nodes(tester), hasLength(before), reason: language);
        expect(
          {for (final node in _nodes(tester)) node.getSemanticsData().locale},
          {null},
          reason: language,
        );
      }
      handle.dispose();
    });
  });
}
