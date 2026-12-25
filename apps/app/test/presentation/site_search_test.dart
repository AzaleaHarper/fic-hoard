// Browse on a phone that can read the sites' searches: "Search in" ticks,
// remembered; one list, newest update first, each card saying its site;
// one line that says how many fics came and how many sites had trouble,
// which opens a line for each place; a site that lists nothing, or does
// not answer; "Show more". In a browser, none of it.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';
import '../helpers/told.dart';

Map<String, dynamic> _lantern(String site, String id, String updated) => fic(
  site: site,
  id: id,
  title: 'Lantern $id',
  authors: ['lamplighter'],
  relationships: [],
  tags: [],
  summary: null,
  updatedAt: updated,
);

const _box = 'Search your server and the sites';

final Uri _ao3 = siteListing('ao3', 'lantern');
final Uri _ffn = siteListing('ffn', 'lantern');

void main() {
  late FakeHoard hoard;
  late MemoryStore store;
  late FakePhone phone;

  setUp(() async {
    hoard = FakeHoard();
    store = await stockedPhone(hoard);
    stockCatalogue(hoard);
    phone = FakePhone()..lister = FakeLister();
  });

  Future<void> browse(WidgetTester tester, {bool onPhone = true}) async {
    useDevice('phone');
    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/discover/browse',
      reader: onPhone ? phone.reader : null,
    );
  }

  Future<void> search(
    WidgetTester tester,
    String words, {
    String box = _box,
  }) async {
    await typeInto(tester, box, words);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    // The sites are asked once the search has stayed as it is.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  // A place's chip, by the short name on it ("AO3", "FFN", "Your server").
  FilterChip tick(WidgetTester tester, String place) =>
      tester.widget<FilterChip>(
        find.ancestor(of: find.text(place), matching: find.byType(FilterChip)),
      );

  bool ticked(WidgetTester tester, String place) =>
      tick(tester, place).selected;

  testWidgets('the sites are searched with the catalogue: one list, newest '
      'update first, each card saying its site', (tester) async {
    hoard.observe(_lantern('ao3', '901', '2026-05-01'));
    phone.lister!
      ..put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]))
      ..put(_ffn, listingOf([_lantern('ffn', '921', '2026-05-20')]));
    await browse(tester);

    for (final place in ['Your server', 'AO3', 'FFN']) {
      expect(ticked(tester, place), isTrue, reason: place);
    }
    // The forums wait to be ticked: each place ticked is a page read out of
    // sight at every search.
    for (final place in ['SB', 'SV']) {
      expect(ticked(tester, place), isFalse, reason: place);
    }
    await search(tester, 'lantern');

    expect(phone.lister!.asked, [_ao3, _ffn]);
    expect(await foundTitles(tester), [
      'Lantern 911',
      'Lantern 921',
      'Lantern 901',
    ]);
    for (final line in ['Found', '3 fics']) {
      await expectShown(tester, line);
    }
    // What each place said is one press away, not on the screen.
    expect(find.textContaining('all it has'), findsNothing);
    // Each card says where it is.
    expect(
      onFound('Lantern 921', 'FanFiction.Net · Words: 41,250 · Chapters: 5'),
      findsOneWidget,
    );
    expect(
      onFound('Lantern 911', 'AO3 · Words: 41,250 · Chapters: 5/12'),
      findsOneWidget,
    );
    // In the order chosen: every place is asked for it.
    expect(find.text('Sort by'), findsOneWidget);
    expect(find.text('Newest update'), findsOneWidget);
  });

  // (A line for each place searched stood over every list of results:
  // three to five lines, and their buttons, before the first fic.)
  testWidgets('one line says how many fics came; pressing it opens what '
      'each place said, under it, and pressing it again puts that away. A '
      'screen reader is told whether it is open, and then what it opened '
      'before the order beside it', (tester) async {
    final handle = tester.ensureSemantics();
    hoard.observe(_lantern('ao3', '901', '2026-05-01'));
    phone.lister!
      ..put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]))
      ..put(_ffn, listingOf([_lantern('ffn', '921', '2026-05-20')]));
    await browse(tester);
    await search(tester, 'lantern');
    await reveal(tester, sitesLine());

    expect(
      tester.getSemantics(
        find.descendant(of: sitesLine(), matching: find.text('3 fics')),
      ),
      isSemantics(
        label: '3 fics',
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: false,
      ),
    );
    // Said as it changes: what came is told without being asked for.
    expect(
      tester
          .getSemantics(
            find.ancestor(
              of: sitesLine(),
              matching: find.byType(SaidAsItChanges),
            ),
          )
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );
    await pressOn(tester, sitesLine());

    final lines = [
      'Your server: 1 fic, all it has',
      'Archive of Our Own: 1 fic, all it has',
      'FanFiction.Net: 1 fic, all it has',
    ];
    for (final line in lines) {
      await expectShown(tester, line);
    }
    await reveal(tester, sitesLine());
    expect(
      tester.getSemantics(
        find.descendant(of: sitesLine(), matching: find.text('3 fics')),
      ),
      isSemantics(isExpanded: true),
    );
    // Under the line, and over the first fic found. (How far down the
    // whole screen each is: the screen builds only what is near.)
    final under = await depthOf(tester, sitesLine());
    final first = await depthOf(tester, find.text(lines.first));
    final last = await depthOf(tester, find.text(lines.last));
    final fic = await depthOf(tester, foundCardOf('Lantern 911'));
    expect(first, greaterThan(under));
    expect(last, greaterThan(first));
    expect(fic, greaterThan(last));
    await reveal(tester, sitesLine());
    // Told in that order: the line, what it opened, then the order.
    final all = told(tester);
    expect(all.indexOf('3 fics'), lessThan(all.indexOf(lines.first)));
    expect(
      all.indexOf(lines.last),
      lessThan(all.indexWhere((one) => one.startsWith('Sort by'))),
    );

    await pressOn(tester, sitesLine());

    expect(find.textContaining('all it has'), findsNothing);
    handle.dispose();
  });

  testWidgets('a site that cannot list its fics in the order chosen is not '
      'asked, and the line says so: what it says of itself is under the '
      'line', (tester) async {
    final found = listingOf([_lantern('ao3', '911', '2026-06-01')]);
    phone.lister!
      ..put(_ao3, found)
      // (The same fic, as the site lists it most liked first.)
      ..put(
        listingIn('ao3', 'lantern', order: BrowseOrder.liked).address!,
        found,
      );
    await browse(tester);
    await search(tester, 'lantern');

    await reveal(tester, find.text('Sort by'));
    await choose(tester, 'Sort by', 'Most liked (kudos, favs)');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await expectShown(tester, '1 fic · 1 site not asked');
    await openSites(tester);
    await expectShown(
      tester,
      'FanFiction.Net sorts a search by date only. To sort it this way, '
      'clear the search box and choose a fandom under Filters.',
    );
  });

  testWidgets('a server that could not be asked is named for what it is in '
      'the line, not counted as a site', (tester) async {
    phone.lister!
      ..put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]))
      ..put(_ffn, null);
    await browse(tester);
    hoard.unreachable = true;
    await search(tester, 'lantern');

    await expectShown(tester, '1 fic · your server and 1 site had trouble');
    await openSites(tester);
    await expectShown(tester, 'FanFiction.Net did not answer.');
    expect(
      find.textContaining('Your server could not be asked'),
      findsOneWidget,
    );
  });

  testWidgets('the trouble in the line is in the colour a problem is '
      'written in; how many fics came is not', (tester) async {
    phone.lister!
      ..put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]))
      ..put(_ffn, null);
    await browse(tester);
    await search(tester, 'lantern');
    await reveal(tester, sitesLine());

    final line = tester.widget<Text>(
      find.descendant(of: sitesLine(), matching: find.byType(Text)),
    );
    expect(line.textSpan!.toPlainText(), '1 fic · 1 site had trouble');
    final problem = Theme.of(tester.element(sitesLine())).colorScheme.error;
    final colours = <String, Color?>{};
    line.textSpan!.visitChildren((span) {
      if (span is TextSpan && span.text != null) {
        colours[span.text!] = span.style?.color;
      }
      return true;
    });
    expect(colours, {
      '1 fic': null,
      ' · ': null,
      '1 site had trouble': problem,
    });
  });

  testWidgets('the ticks are remembered, and one place stays ticked', (
    tester,
  ) async {
    phone.lister!.put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]));
    await browse(tester);

    await press(tester, 'FFN');
    await press(tester, 'Your server');

    expect(await store.read(StoreKey.searchIn), 'ao3');
    // The last one ticked cannot be unticked.
    expect(tick(tester, 'AO3').onSelected, isNull);

    // (Each change of the ticks searches again, with no words yet.)
    phone.lister!.asked.clear();
    await search(tester, 'lantern', box: 'Search the sites');
    expect(phone.lister!.asked, [_ao3]);
    expect(await foundTitles(tester), ['Lantern 911']);

    // The app opened again.
    await browse(tester);
    // (Coming to Browse searches the sites too, once a moment has passed.)
    await tester.pump(const Duration(seconds: 1));
    expect(ticked(tester, 'AO3'), isTrue);
    expect(ticked(tester, 'Your server'), isFalse);
  });

  testWidgets('a site that lists nothing offers its own search; one that '
      'does not answer is asked again when the reader says', (tester) async {
    phone.lister!.put(_ffn, null);
    await browse(tester);
    await search(tester, 'lantern');

    // One line says so: a site that listed nothing had no trouble.
    await expectShown(tester, 'Nothing shown yet · 1 site had trouble');
    expect(find.text('FanFiction.Net did not answer.'), findsNothing);
    await openSites(tester);

    await expectShown(
      tester,
      'Archive of Our Own listed nothing for this, or wants something first.',
    );
    await expectShown(tester, 'FanFiction.Net did not answer.');

    phone.lister!.put(_ffn, listingOf([_lantern('ffn', '921', '2026-05-20')]));
    await press(tester, 'Ask FanFiction.Net again');

    // (What each place said stays open: the reader opened it.)
    await expectShown(tester, 'FanFiction.Net: 1 fic, all it has');
    await expectShown(tester, '1 fic');
    expect(await foundTitles(tester), contains('Lantern 921'));

    // The site's own search opens in the reader, to see what it says.
    await press(tester, 'Open Archive of Our Own’s search');
    expect(phone.site.history.last, _ao3);
  });

  testWidgets('a site that says it is being asked too often is said to, '
      'with when to try again; it is asked again when the reader says', (
    tester,
  ) async {
    phone.lister!.put(_ffn, const TooOften());
    await browse(tester);
    await search(tester, 'lantern');

    await expectShown(tester, 'Nothing shown yet · 1 site had trouble');
    await openSites(tester);
    await expectShown(
      tester,
      'FanFiction.Net says it is being asked too often. Try again in a few '
      'minutes.',
    );

    phone.lister!.put(_ffn, listingOf([_lantern('ffn', '921', '2026-05-20')]));
    await press(tester, 'Ask FanFiction.Net again');

    await expectShown(tester, 'FanFiction.Net: 1 fic, all it has');
    expect(await foundTitles(tester), contains('Lantern 921'));
  });

  testWidgets('"Show more" asks for what can come next', (tester) async {
    final next = Uri.parse(
      'https://archiveofourown.org/works/search?page=2&q=lantern',
    );
    hoard.observe(_lantern('ao3', '901', '2026-01-01'));
    phone.lister!
      ..put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')], next: next))
      ..put(next, listingOf([_lantern('ao3', '912', '2026-02-01')]))
      ..put(_ffn, listingOf([]));
    await browse(tester);
    await search(tester, 'lantern');

    // The catalogue's older fic waits: the next page of Archive of Our Own
    // may come before it.
    expect(await foundTitles(tester), ['Lantern 911']);
    await openSites(tester);
    await expectShown(tester, 'Archive of Our Own: 1 fic so far');

    await press(tester, 'Show more');

    expect(await foundTitles(tester), [
      'Lantern 911',
      'Lantern 912',
      'Lantern 901',
    ]);
    expect(find.text('Show more'), findsNothing);
  });

  testWidgets('in a browser the sites are not searched: there is nothing '
      'to tick', (tester) async {
    await browse(tester, onPhone: false);

    expect(find.text('Search in'), findsNothing);
    await search(tester, 'lantern', box: 'Search the catalogue');
    expect(find.text('Sort by'), findsOneWidget);
    expect(phone.lister!.asked, isEmpty);
  });
}
