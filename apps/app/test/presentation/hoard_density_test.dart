// How many fics of the hoard fit on a phone's screen: the hoard is where a
// reader finds what they keep, among as many cards as fit, and what a fic
// is about is one press away under its "More". In the letters a device has
// (`helpers/fonts.dart`): how much fits is a matter of how tall words are.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';
import '../helpers/screen_checks.dart';

void main() {
  late FakeHoard hoard;

  setUpAll(useDeviceFonts);

  setUp(() => hoard = FakeHoard());

  /// A phone whose reader keeps [fics], the first of them read last.
  Future<MemoryStore> phoneWith(List<Map<String, dynamic>> fics) async {
    final token = hoard.join('reader');
    final api = hoard.client(token: token);
    for (final (n, fic) in fics.reversed.indexed) {
      hoard.now = hoard.now.add(const Duration(minutes: 1));
      await api.observe([fic]);
      // (Each a little way in, as a hoard that is read is.)
      await api.progress(idOf(fic), chapter: 1 + n % 3);
    }
    api.close();
    return MemoryStore({StoreKey.server: phoneServer, StoreKey.token: token});
  }

  /// The part of the screen the hoard's list has: between the bar along
  /// the top and the places along the bottom.
  Rect listOf(WidgetTester tester) =>
      tester.getRect(find.byType(Scrollable).first);

  /// Scrolls until the card of the fic called [title] starts where the
  /// list does, and says how many cards are then whole on the screen, and
  /// how many cards' height the list's part of the screen is.
  Future<({int whole, double fit})> cardsFrom(
    WidgetTester tester,
    String title,
  ) async {
    await reveal(tester, cardOf(title));
    final screen = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    final list = listOf(tester);
    screen.jumpTo(screen.pixels + tester.getRect(cardOf(title)).top - list.top);
    await tester.pumpAndSettle();
    final cards = [
      for (final card in find.byType(FicCard).evaluate())
        tester.getRect(find.byWidget(card.widget)),
    ]..sort((a, b) => a.top.compareTo(b.top));
    final whole = cards
        .where(
          (card) => card.top >= list.top - 0.5 && card.bottom <= list.bottom,
        )
        .toList();
    // (From one card's top to the next one's: a card and the gap under it.)
    final pitch = cards[1].top - cards[0].top;
    return (whole: whole.length, fit: list.height / pitch);
  }

  testWidgets('about four fics of the hoard fit on a phone’s screen: a card '
      'says what the fic is called, who wrote it, where it stands and where '
      'the reader is in it, and neither its summary nor its tags', (
    tester,
  ) async {
    useDevice('phone');
    final phone = await phoneWith([
      for (var n = 0; n < 12; n++)
        fic(
          // (Both sites: four squares at a card's head, and one.)
          site: n.isEven ? 'ao3' : 'ffn',
          id: '88$n',
          title: 'A Fic Called Number $n',
          summary: 'What fic number $n is about, in a line or two of words.',
        ),
    ]);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

    final seen = await cardsFrom(tester, 'A Fic Called Number 3');

    printOnFailure('whole cards: ${seen.whole}, fit: ${seen.fit}');
    expect(seen.whole, greaterThanOrEqualTo(3));
    expect(seen.fit, greaterThanOrEqualTo(3.9));
    // What it is about is not on the card, nor its tags: under More.
    expect(
      find.textContaining('What fic number', findRichText: true),
      findsNothing,
    );
    expect(find.textContaining('Slow Burn', findRichText: true), findsNothing);
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('of fics shaped like real ones, with a title of three lines, '
      'a pseudonym as long as a sentence and three fandoms, three still fit: '
      'who wrote a fic and its fandoms are one line of its card, cut where '
      'the line ends', (tester) async {
    useDevice('phone');
    final phone = await phoneWith([
      for (var n = 0; n < 4; n++) ...[
        {
          ...heroHome,
          'siteWorkId': '3100$n',
          'title': '$n ${heroHome['title']}',
        },
        {
          ...lighthouse,
          'siteWorkId': '3200$n',
          'title': '$n ${lighthouse['title']}',
        },
      ],
    ]);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

    final seen = await cardsFrom(tester, '1 ${heroHome['title']}');

    printOnFailure('whole cards: ${seen.whole}, fit: ${seen.fit}');
    expect(seen.whole, greaterThanOrEqualTo(3));
    final by = tester.widget<Text>(
      find.textContaining('by a_very_long_pseudonym').first,
    );
    expect(by.maxLines, 1);
    expect(by.overflow, TextOverflow.ellipsis);
    expect(wrongOnScreen(tester), isEmpty);
  });
}
