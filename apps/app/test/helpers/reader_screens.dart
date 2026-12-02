// The markup here is written as a page has it: a space between two pieces
// of a string would be a space in what is read.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/infrastructure/reader/chapter_reader.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/reader/reader_fonts.dart';
import 'package:fic_hoard/presentation/reader/text_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_hoard.dart';
import 'fake_site.dart';
import 'fics.dart';
import 'pump_app.dart';
import 'pump_reader.dart';

final Uri _address = Uri.parse(
  'https://archiveofourown.org/works/1/chapters/3',
);

/// An invented chapter with a little of everything a chapter can hold.
Chapter sampleChapter() => Chapter(
  site: 'ao3',
  title: 'The Lighthouse Keeper’s Ledger',
  authors: const ['saltmarsh'],
  here: 3,
  of: 12,
  parts: [
    ChapterPart(
      title: 'Chapter 3: Low Water',
      before: [
        Note(
          NoteKind.summary,
          blocksFrom(
            '<p>In which the tide goes out further than it '
            'should.</p>',
            base: _address,
          ),
        ),
        Note(
          NoteKind.notes,
          blocksFrom(
            '<p>Thank you for the kind comments on the last '
            'chapter.</p>',
            base: _address,
          ),
        ),
      ],
      text: blocksFrom(
        '<p>The rain had not let up since morning, and nobody in the house '
        'expected that it would before night. Maren set the ledger on the '
        'sill, where the light was <em>almost</em> good enough to read by, '
        'and turned to the page she had been avoiding.</p>'
        '<p>“You could just ask him,” said Tobias, not looking up from the '
        'lamp he was trimming.</p>'
        '<p>“I could,” she agreed. She did <strong>not</strong> intend to.'
        '</p>'
        '<blockquote><p>14th. Low water at six. The bar showed for the first '
        'time this year, and something on it that was not rock.</p>'
        '</blockquote>'
        '<hr>'
        '<p>By the time the tide turned she had read it <span '
        'style="color:#b3261e">four times</span>, and the lamp was lit.</p>'
        '<ul><li>one lamp, trimmed</li><li>one ledger, read</li></ul>'
        '<p>There was a note in the margin, in a smaller hand: <small>do not '
        'go down alone</small>. She read that a fifth time.</p>',
        base: _address,
      ),
    ),
  ],
  previous: Uri.parse('https://archiveofourown.org/works/1/chapters/2'),
  next: Uri.parse('https://archiveofourown.org/works/1/chapters/4'),
);

/// The reader view with the text panel under it, as the reader's screen
/// has them: [faces] with the typefaces to choose from showing.
Future<void> showReaderView(
  WidgetTester tester, {
  TextLook look = const TextLook(),
  bool panel = false,
  bool faces = false,
  double through = 0,
}) async {
  await tester.runAsync(ReaderFonts.loadAll);
  final place = ChapterPlace();
  addTearDown(place.dispose);
  var shown = look;
  await pumpInApp(
    tester,
    StatefulBuilder(
      builder: (context, setState) => SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ChapterView(
                chapter: _chapter,
                look: shown,
                place: place,
                onLink: (_) {},
                onNext: () {},
                onPrevious: () {},
              ),
            ),
            if (panel)
              TextPanel(
                look: shown,
                onChanged: (to) => setState(() => shown = to),
                onClose: () {},
              ),
          ],
        ),
      ),
    ),
  );
  if (through > 0) {
    place.goTo(through);
    await tester.pumpAndSettle();
  }
  if (faces) {
    await tester.tap(find.text('Choose typeface'));
    await tester.pumpAndSettle();
  }
}

final Chapter _chapter = sampleChapter();

/// The reader as a phone has it: open on chapter 4 of a fic that is in
/// the hoard ([hoarded]) or is not, or on a [listing] of fics, [seconds]
/// later; then, if [reading], with the chapter moved as someone reading
/// does, and if [touched], touched after that (the menu comes down); then
/// with each of [presses] pressed in turn (by its words, or by its name
/// where it is a picture).
Future<void> showReader(
  WidgetTester tester, {
  bool hoarded = true,
  bool listing = false,
  bool signedIn = true,
  int seconds = 1,
  int paragraphs = 14,
  List<String> presses = const [],
  bool reading = false,
  bool touched = false,
}) async {
  await tester.runAsync(ReaderFonts.loadAll);
  final hoard = FakeHoard();
  final store = await stockedPhone(hoard);
  stockCatalogue(hoard);
  final phone = FakePhone();
  final fic = hoarded ? longWay : studyInRain;
  final Uri page;
  if (listing) {
    page = Uri.parse('https://archiveofourown.org/works/search?q=rain');
    phone.site.put(
      page,
      ListingPage(
        site: 'ao3',
        fics: [
          for (final fic in [
            longWay,
            studyInRain,
            oldRoads,
            elsewhere,
            barricadeDays,
          ])
            Listed(idOf(fic), fic),
        ],
      ),
    );
  } else {
    page = ao3Chapter(fic, 4);
    phone.site.put(
      page,
      storyPage(fic, here: 4),
      chapter: chapterOf(fic, 4, paragraphs: paragraphs),
    );
  }
  await pumpApp(
    tester,
    hoard: hoard,
    store: signedIn ? store : phoneWithServer(),
    location: readAddress(page),
    reader: phone.reader,
  );
  for (var second = 0; second < seconds; second++) {
    hoard.now = hoard.now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.pumpAndSettle();
  if (reading) {
    await tester.drag(find.byType(ChapterView), const Offset(0, -140));
    await tester.pumpAndSettle();
  }
  if (touched) {
    await tester.tapAt(tester.getRect(find.byType(ChapterView)).center);
    await tester.pumpAndSettle();
  }
  for (final label in presses) {
    final words = find.text(label);
    await pressOn(
      tester,
      words.evaluate().isEmpty ? find.byTooltip(label) : words,
    );
  }
}
