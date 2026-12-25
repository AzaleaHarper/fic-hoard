// The markup here is written as a page has it: a space between two pieces
// of a string would be a space in what is read.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/infrastructure/reader/chapter_reader.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/reader/reader_fonts.dart';
import 'package:fic_hoard/presentation/reader/text_panel.dart';
import 'package:fic_hoard/presentation/shared/focus_ring.dart';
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

/// An invented chapter of the things fewer writers use: a table, a
/// letter in lines, text as typed, lists inside lists, small words over
/// words, something folded away.
Chapter writtenChapter() => Chapter(
  site: 'ao3',
  title: 'The Lighthouse Keeper’s Ledger',
  authors: const ['saltmarsh'],
  here: 4,
  of: 12,
  parts: [
    ChapterPart(
      title: 'Chapter 4: The Ledger',
      text: blocksFrom(
        '<h3>What the ledger held</h3>'
        '<div>Dear Maren,</div><div>Do not go down alone.</div>'
        '<div class="ta-right">— T.</div>'
        '<p>She knew the hand. The keepers’ book called the light the '
        '<ruby>pharos<rt>lamp-tower</rt></ruby>, and under it somebody had '
        'typed:</p>'
        '<pre>LOW  06:10  <b>bar shows</b>\nHIGH 12:25  bar under</pre>'
        '<table><caption>Tides, as she copied them</caption>'
        '<tr><th rowspan="2">Day</th><th colspan="2">Low water</th></tr>'
        '<tr><th>Hour</th><th>Bar</th></tr>'
        '<tr><td>13th</td><td>five</td><td rowspan="2">under</td></tr>'
        '<tr><td>14th</td><td>six</td></tr>'
        '<tr><td>15th</td><td>seven</td>'
        '<td style="background-color:#f3e2a9;color:#3a2a00">showing</td></tr>'
        '</table><hr>'
        '<ol><li>Take the lamp.<ul><li>trimmed<ul><li>and filled</li></ul>'
        '</li></ul></li><li>Take the <abbr title="the tide book">ledger'
        '</abbr>.</li></ol>'
        '<details><summary>What Tobias said, if you want it</summary>'
        '<p>“You could just ask him.”</p></details>'
        '<p>That was all it held.</p>',
        base: _address,
      ),
    ),
  ],
  previous: Uri.parse('https://archiveofourown.org/works/1/chapters/3'),
  next: Uri.parse('https://archiveofourown.org/works/1/chapters/5'),
);

/// An invented chapter whose writer links to other pages in the text.
Chapter linkedChapter() => Chapter(
  site: 'ao3',
  title: 'The Lighthouse Keeper’s Ledger',
  authors: const ['saltmarsh'],
  here: 2,
  of: 12,
  parts: [
    ChapterPart(
      title: 'Chapter 2: Low Water',
      text: blocksFrom(
        '<p>Part of <a href="/series/1">the Harbour Lights</a>, with '
        '<a href="/works/2">the tide tables</a> drawn up by gull.</p>'
        '<p>The lamp was already lit when she came down the stair. Nobody '
        'had lit it.</p>',
        base: _address,
      ),
    ),
  ],
  previous: Uri.parse('https://archiveofourown.org/works/1/chapters/1'),
  next: Uri.parse('https://archiveofourown.org/works/1/chapters/3'),
);

/// The reader view with the text panel under it, as the reader's screen
/// has them: [faces] with the typefaces to choose from showing.
Future<void> showReaderView(
  WidgetTester tester, {
  Chapter? chapter,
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
    // (With the ring the app draws round what the keyboard is on.)
    FocusRing(
      child: StatefulBuilder(
        builder: (context, setState) => SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ChapterView(
                  chapter: chapter ?? _chapter,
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
/// where it is a picture). With [firstTime], on a phone that has not
/// read in the reader view before. With [slow], the site's page never
/// comes to its end, and has nothing on it yet. With [history], on a
/// list its reader keeps on the site, three pages long: a page of it in
/// [historyWithout] is not there, and at one in [historyTooOften] the site
/// says it is being asked too often. [after] seconds more go by at the
/// end.
Future<void> showReader(
  WidgetTester tester, {
  bool hoarded = true,
  bool listing = false,
  bool history = false,
  Set<int> historyWithout = const {},
  Set<int> historyTooOften = const {},
  bool signedIn = true,
  int seconds = 1,
  int after = 0,
  int paragraphs = 14,
  List<String> presses = const [],
  bool reading = false,
  bool touched = false,
  bool firstTime = false,
  bool slow = false,
  int? webView,
}) async {
  await tester.runAsync(ReaderFonts.loadAll);
  final hoard = FakeHoard();
  final store = signedIn ? await stockedPhone(hoard) : phoneWithServer();
  if (!firstTime) await store.write(StoreKey.menuHint, 'shown');
  stockCatalogue(hoard);
  // (A list gone through by itself waits by the clock the test moves.)
  final phone = FakePhone()..pacer = SitePacer(now: () => hoard.now);
  if (webView != null) {
    phone.webView = WebViewPart(
      package: 'com.google.android.webview',
      version: webView,
    );
  }
  final fic = hoarded ? longWayNow : studyInRain;
  final Uri page;
  if (history) {
    // A list its reader keeps on the site, three pages long.
    page = historyList;
    putHistory(phone.site, without: historyWithout);
    for (final asked in historyTooOften) {
      phone.site.put(historyPage(asked), const TooOften());
    }
  } else if (listing) {
    page = Uri.parse('https://archiveofourown.org/works/search?q=rain');
    phone.site.put(
      page,
      ListingPage(
        site: 'ao3',
        fics: [
          for (final fic in [
            longWayNow,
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
  if (slow) {
    phone.site
      ..blank = true
      ..slow = true;
  }
  await pumpApp(
    tester,
    hoard: hoard,
    store: store,
    location: readAddress(page),
    reader: phone.reader,
  );
  await passSeconds(tester, hoard, seconds);
  if (reading) {
    await tester.drag(find.byType(ChapterView), const Offset(0, -140));
    await tester.pumpAndSettle();
  }
  if (touched) await touchPage(tester);
  for (final label in presses) {
    final words = find.text(label);
    await pressOn(
      tester,
      words.evaluate().isEmpty ? find.byTooltip(label) : words,
    );
  }
  if (after > 0) await passSeconds(tester, hoard, after);
}
