// Discover: what is suggested and why, the catalogue searched and narrowed,
// hoarding and steering from a card, and what the screen says while it
// waits, when it fails, and when there is nothing.

import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/discover/discover_page.dart';
import 'package:fic_hoard/presentation/discover/found_card.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';
import '../helpers/told.dart';

const _barricadeWhy =
    'Shares the fandom Les Misérables - Victor Hugo and the fandom '
    'Les Misérables (2012) with Three Rooms.';
const _steering = 'What steers your suggestions';

/// "2 suggestions", "1 unhoarded fic": the line that counts a list.
final _count = RegExp(r'^\d+ (suggestions?|unhoarded fics?)$');

/// Inside the part that says what steers suggestions, opened.
Finder inSteering(Finder what) => find.descendant(
  of: find.ancestor(
    of: find.textContaining(_steering),
    matching: find.byType(ExpansionTile),
  ),
  matching: what,
);

/// What the steering part lists as said: each fic, and what was said of
/// it, top to bottom.
List<(String, String)> steered(WidgetTester tester) => [
  for (final row in tester.widgetList<Column>(
    inSteering(
      find.byWidgetPredicate(
        (widget) => widget is Column && widget.key == const Key('said'),
      ),
    ),
  ))
    (((row.children[0]) as Text).data!, ((row.children[1]) as Text).data!),
];

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
    stockCatalogue(hoard);
  });

  Future<void> open(
    WidgetTester tester, {
    String device = 'phone',
    String at = '/discover',
  }) async {
    useDevice(device);
    await pumpApp(tester, hoard: hoard, store: phone, location: at);
  }

  Future<HoardApi> server() async =>
      hoard.client(token: await phone.read(StoreKey.token));

  /// What the reader has said about [work], as the server holds it; null
  /// when nothing.
  Future<Found?> said(WorkId work) async {
    final all = await (await server()).signals();
    return all.where((each) => each.id == work).firstOrNull;
  }

  /// Unhoards the fic called [title], from its card on the hoard screen.
  Future<void> unhoard(WidgetTester tester, String title) async {
    await openMore(tester, title);
    await pressOn(tester, onCard(title, 'Unhoard'));
    await tester.tap(find.text('Unhoard').last);
    await tester.pumpAndSettle();
    expect(find.text('Unhoarded.'), findsOneWidget);
  }

  /// Many fics of a fandom the reader has finished one of: all suggested.
  void stockMany(int count) {
    for (var n = 1; n <= count; n++) {
      hoard.observe(
        fic(
          id: '${5000 + n}',
          title: 'Barricade ${'$n'.padLeft(2, '0')}',
          authors: ['writer$n'],
          fandoms: ['Les Misérables - Victor Hugo'],
          relationships: [],
          tags: [],
          summary: null,
        ),
      );
    }
  }

  group('For you', () {
    for (final device in devices.keys) {
      testWidgets('shows what is suggested, how many, and why ($device)', (
        tester,
      ) async {
        await open(tester, device: device);

        expectOpenPlace(tester, 'Discover');
        expect(await foundTitles(tester), [
          'Barricade Days',
          'Kites Over Ba Sing Se',
        ]);
        await expectShown(tester, '2 suggestions');
        expect(onFound('Barricade Days', _barricadeWhy), findsOneWidget);
        await reveal(tester, foundCardOf('Kites Over Ba Sing Se'));
        expect(
          onFound(
            'Kites Over Ba Sing Se',
            'Shares the fandom Avatar: The Last Airbender with Paper Boats.',
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('a card says enough to recognise the fic by, and how much '
        'more there is', (tester) async {
      await open(tester);

      // As its site lists it: who wrote it, its fandoms, and the line of
      // numbers a listing ends with.
      for (final line in [
        'by amis, de, labc',
        'Les Misérables - Victor Hugo, Les Misérables (2012)',
        'AO3 · English · Words: 48,200 · Chapters: 9/?',
      ]) {
        expect(onFound('Barricade Days', line), findsOneWidget, reason: line);
      }
      // And its squares, each saying what it is: only those its site
      // gives (it has no category, so no square for one).
      expect(
        find.descendant(
          of: foundCardOf('Barricade Days'),
          matching: find.byTooltip(RegExp('category', caseSensitive: false)),
        ),
        findsNothing,
      );
      for (final said in [
        'Rating: Teen And Up Audiences',
        'Archive Warnings: Major Character Death',
        'Work in progress',
      ]) {
        expect(
          find.descendant(
            of: foundCardOf('Barricade Days'),
            matching: find.byTooltip(said),
          ),
          findsOneWidget,
          reason: said,
        );
      }
      expect(
        onFound('Barricade Days', 'In progress · updated 3 weeks ago'),
        findsOneWidget,
      );
      // The day itself is there for a pointer resting on the line.
      expect(
        tester
            .widget<Tooltip>(
              find.ancestor(
                of: onFound(
                  'Barricade Days',
                  'In progress · updated 3 weeks ago',
                ),
                matching: find.byType(Tooltip),
              ),
            )
            .message,
        'Last updated May 20, 2026',
      );
      // The beginning of its summary: two lines of it, no more.
      expect(
        tester
            .widget<Text>(
              find.text('Five days in June, and the people who did not sleep.'),
            )
            .maxLines,
        2,
      );
      expect(
        onFound(
          'Barricade Days',
          'Five days in June, and the people who did not sleep.',
        ),
        findsOneWidget,
      );
      await reveal(tester, foundCardOf('Kites Over Ba Sing Se'));
      for (final line in [
        'by windrider',
        'Avatar: The Last Airbender',
        'FanFiction.Net · Words: 4,000 · Chapters: 1',
      ]) {
        expect(onFound('Kites Over Ba Sing Se', line), findsOneWidget);
      }
      expect(
        onFound(
          'Kites Over Ba Sing Se',
          'Complete · last chapter Jan 10, 2025',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the title opens the fic where it is posted', (tester) async {
      await open(tester);

      await press(tester, 'Barricade Days');

      expect(opened, ['https://archiveofourown.org/works/23']);
    });

    testWidgets('the details unfold to everything known, and fold away '
        'again', (tester) async {
      await open(tester);

      // Its tags are on the card in its site's order (warnings,
      // relationships, characters, the rest), as many as fit; the fold
      // says how many more.
      expect(
        onFound(
          'Barricade Days',
          'Major Character Death · Enjolras/Grantaire · Courfeyrac & Marius '
              '· Joly/Bossuet · Enjolras · Grantaire · Canon Era',
        ),
        findsOneWidget,
      );
      await pressOn(tester, onFound('Barricade Days', 'Show details, +5 more'));

      // By its site's names, in its site's order.
      const relationships =
          'Relationships: Enjolras/Grantaire · Courfeyrac & Marius · '
          'Joly/Bossuet';
      const tags =
          'Additional Tags: Canon Era · Angst · Barricade · Pining · Wine · '
          'June 1832';
      for (final fact in [
        'Rating: Teen And Up Audiences',
        'Archive Warnings: Major Character Death',
        'Fandoms: Les Misérables - Victor Hugo · Les Misérables (2012)',
        relationships,
        'Characters: Enjolras · Grantaire',
        tags,
        'Authors: amis · de · labc',
        'Language: English',
        'Words: 48,200',
        'Chapters: 9/?',
        'First posted: Dec 24, 2025',
        'Last updated: May 20, 2026',
        "The summary is the author's own, as posted.",
      ]) {
        await reveal(tester, find.text(fact));
        expect(onFound('Barricade Days', fact), findsOneWidget, reason: fact);
      }
      // The summary is there once: whole, in place of its beginning.
      expect(
        find.text('Five days in June, and the people who did not sleep.'),
        findsOneWidget,
      );

      await pressOn(tester, onFound('Barricade Days', 'Hide details'));

      expect(find.text('Language: English'), findsNothing);
    });

    testWidgets("the author's summary keeps its paragraphs", (tester) async {
      const summary =
          'The first paragraph of it.\n\nAnd a second, after a gap.';
      hoard.observe(
        fic(
          id: '6001',
          title: 'Two Paragraphs',
          fandoms: ['Les Misérables - Victor Hugo'],
          summary: summary,
        ),
      );
      await open(tester);

      await pressOn(
        tester,
        find.descendant(
          of: foundCardOf('Two Paragraphs'),
          matching: find.textContaining('Show details'),
        ),
      );

      await reveal(tester, find.text(summary));
      expect(onFound('Two Paragraphs', summary), findsOneWidget);
    });

    testWidgets('the details have their own way to the fic', (tester) async {
      await open(tester);
      await pressOn(
        tester,
        find.descendant(
          of: foundCardOf('Kites Over Ba Sing Se'),
          matching: find.textContaining('Show details'),
        ),
      );

      await pressOn(
        tester,
        onFound('Kites Over Ba Sing Se', 'Open the fic on FanFiction.Net'),
      );

      expect(opened, ['https://www.fanfiction.net/s/22/1/']);
      expect(
        onFound('Kites Over Ba Sing Se', 'No summary seen yet.'),
        findsOneWidget,
      );
      expect(
        // (FanFiction.Net says how many there are, not how many to come.)
        onFound('Kites Over Ba Sing Se', 'Chapters: 1'),
        findsOneWidget,
      );
    });

    for (final device in devices.keys) {
      testWidgets('"Hoard it" hoards the fic, and the card says so where it '
          'was ($device)', (tester) async {
        await open(tester, device: device);

        await pressOn(tester, onFound('Barricade Days', 'Hoard it'));

        expect(find.text('Hoarded: To read.'), findsOneWidget);
        expect(onFound('Barricade Days', 'Hoarded: To read'), findsOneWidget);
        expect(onFound('Barricade Days', 'Hoard it'), findsNothing);
        expect((await foundTitles(tester)).first, 'Barricade Days');
        expect(
          (await held(hoard, phone, idOf(barricadeDays))).status,
          Shelf.toRead,
        );

        // And it is in the hoard, without the hoard being fetched again.
        hoard.unreachable = true;
        await pressOn(tester, placeCalled('Hoard'));
        await pressOn(tester, shelfChip('To read'));
        expect(cardTitles(tester), contains('Barricade Days'));
      });
    }

    testWidgets('the button to hoard a fic names the fic to a screen '
        'reader', (tester) async {
      await open(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Hoard it: Barricade Days')),
        isSemantics(isButton: true, hasTapAction: true),
      );
    });

    testWidgets('a fic hoarded here is gone from Browse; on this list it '
        'stays, marked, until the shelves next change', (tester) async {
      await open(tester);
      await pressOn(tester, onFound('Barricade Days', 'Hoard it'));

      await press(tester, 'Browse');
      expect(await foundTitles(tester), isNot(contains('Barricade Days')));
      await expectShown(tester, '3 unhoarded fics');

      await press(tester, 'For you');
      // Nothing changed the shelves since: the list is as it was left.
      expect(onFound('Barricade Days', 'Hoarded: To read'), findsOneWidget);

      await pressOn(tester, placeCalled('Hoard'));
      await unhoard(tester, 'Paper Boats');
      await pressOn(tester, placeCalled('Discover'));

      // Fetched again: what is hoarded is not suggested, and nor is what
      // only Paper Boats suggested.
      expect(await foundTitles(tester), isEmpty);
      await expectShown(tester, '0 suggestions');
    });

    testWidgets('what the shelves suggest changes with the shelves: it is '
        'fetched again when the reader comes back', (tester) async {
      await open(tester);
      expect(await foundTitles(tester), contains('Kites Over Ba Sing Se'));

      await pressOn(tester, placeCalled('Hoard'));
      await unhoard(tester, 'Paper Boats');
      await pressOn(tester, placeCalled('Discover'));

      // The fic that suggested it has gone.
      expect(await foundTitles(tester), ['Barricade Days']);
      await expectShown(tester, '1 suggestion');
    });

    testWidgets('a fic hoarded by its link while the list is shown leaves '
        'the list at once', (tester) async {
      await open(tester);

      await press(tester, 'Hoard a fic');
      await typeInto(
        tester,
        'Link to the fic',
        'https://archiveofourown.org/works/23',
      );
      await pressOn(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Hoard it'),
        ),
      );

      expect(find.text('Hoarded: To read.'), findsOneWidget);
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
    });

    testWidgets('a hoard with nothing in it is told where suggestions come '
        'from', (tester) async {
      final empty = FakeHoard();
      stockCatalogue(empty);
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: empty,
        store: signedInPhone(empty),
        location: '/discover',
      );

      expect(
        find.text(
          'Hoard a few fics you like first: suggestions are built from your '
          'shelves.',
        ),
        findsOneWidget,
      );
      await expectShown(tester, '0 suggestions');

      // And what to do about it is under the words: the way to hoard a
      // fic, and the way to where fics are looked for.
      final under = find
          .ancestor(
            of: find.textContaining('Hoard a few fics you like first'),
            matching: find.byType(Column),
          )
          .first;
      await pressOn(
        tester,
        find.descendant(of: under, matching: find.text('Hoard a fic')),
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      await press(tester, 'Cancel');

      await press(tester, 'Go to Browse');

      await expectShown(tester, '4 unhoarded fics');
    });

    testWidgets('a hoard nothing is like is told how many fics there are '
        'to choose from', (tester) async {
      final alone = FakeHoard();
      final store = await stockedPhone(alone);
      useDevice('phone');
      await pumpApp(tester, hoard: alone, store: store, location: '/discover');

      expect(
        find.text(
          'Nothing to suggest yet. Suggestions are chosen from fics this '
          'server has seen (4 fics so far) that share something with your '
          'shelves. It learns about more fics as you browse with the '
          'browser script.',
        ),
        findsOneWidget,
      );
      // The way to where fics are looked for is under the words. (The way
      // to hoard a fic is not, here: the hoard has fics.)
      expect(
        find.descendant(
          of: find
              .ancestor(
                of: find.textContaining('Nothing to suggest yet.'),
                matching: find.byType(Column),
              )
              .first,
          matching: find.text('Hoard a fic'),
        ),
        findsNothing,
      );

      await press(tester, 'Go to Browse');

      expect(find.textContaining('Nothing to suggest yet.'), findsNothing);
      expect(find.text('Filters'), findsOneWidget);
    });

    // (A screen reader reads words out in the voice of the language it is
    // told they are in.)
    testWidgets('the title and the summary of a fic in another language than '
        'the app’s are told to a screen reader in that language, the summary '
        'folded and among its details; what the app says on the card is '
        'not, nor a summary that has none of the letters of its fic’s '
        'language (one in English, of a fic in Russian)', (tester) async {
      final handle = tester.ensureSemantics();
      hoard
        ..observe({
          ...fic(
            id: '5901',
            title: 'Письма из ниоткуда',
            fandoms: ['Les Misérables - Victor Hugo'],
            summary: 'Она писала ему каждый день.',
          ),
          'language': 'Русский',
        })
        ..observe({
          ...fic(
            id: '5902',
            title: 'Бумажные письма',
            fandoms: ['Les Misérables - Victor Hugo'],
            summary: 'She wrote to him every day.',
          ),
          'language': 'Русский',
        });
      await open(tester);
      await reveal(tester, foundCardOf('Письма из ниоткуда'));

      Locale? toldIn(String words) => tester
          .getSemantics(onFound('Письма из ниоткуда', words))
          .getSemanticsData()
          .locale;
      expect(toldIn('Она писала ему каждый день.'), const Locale('ru'));
      expect(toldIn('by quillfeather'), isNull);
      // The title: one thing as before, a heading and a link by its name.
      expect(toldIn('Письма из ниоткуда'), const Locale('ru'));
      expect(
        tester.getSemantics(
          onFound('Письма из ниоткуда', 'Письма из ниоткуда'),
        ),
        isSemantics(
          label: 'Письма из ниоткуда',
          hint: 'Open the fic on its site',
          isHeader: true,
          isLink: true,
          hasTapAction: true,
        ),
      );

      await pressOn(
        tester,
        find.descendant(
          of: foundCardOf('Письма из ниоткуда'),
          matching: find.textContaining('Show details'),
        ),
      );
      await reveal(
        tester,
        onFound('Письма из ниоткуда', 'Она писала ему каждый день.'),
      );

      expect(toldIn('Она писала ему каждый день.'), const Locale('ru'));
      expect(toldIn('Open the fic on Archive of Our Own'), isNull);

      // The fic in Russian that is summed up in English: its summary is
      // told as the app's own words are, folded and among its details.
      await reveal(tester, foundCardOf('Бумажные письма'));
      Locale? ofTheOther() => tester
          .getSemantics(
            onFound('Бумажные письма', 'She wrote to him every day.'),
          )
          .getSemanticsData()
          .locale;
      expect(ofTheOther(), isNull);
      await pressOn(
        tester,
        find.descendant(
          of: foundCardOf('Бумажные письма'),
          matching: find.textContaining('Show details'),
        ),
      );
      await reveal(
        tester,
        onFound('Бумажные письма', 'She wrote to him every day.'),
      );
      expect(ofTheOther(), isNull);

      // On the card of a fic in the app's own language (its site says
      // so), nothing is told of any language.
      await reveal(tester, foundCardOf('Barricade Days'));
      expect(
        languagesTold(
          tester.getSemantics(
            find.descendant(
              of: foundCardOf('Barricade Days'),
              matching: find.byType(Card),
            ),
          ),
        ),
        {null},
      );
      handle.dispose();
    });
  });

  group('steering from a card', () {
    testWidgets('"More like this" stays pressed, is kept, and offers the '
        'list again', (tester) async {
      await open(tester);
      expect(find.text('Refresh suggestions'), findsNothing);

      await pressOn(tester, onFound('Barricade Days', 'More like this'));

      expect(find.text('Noted: more like this.'), findsOneWidget);
      expect(
        tester.getSemantics(onFound('Barricade Days', 'More like this')),
        isSemantics(isToggled: true),
      );
      expect(
        tester.getSemantics(onFound('Barricade Days', 'Less like this')),
        isSemantics(isToggled: false),
      );
      // The list stays as it is until the reader asks.
      expect(await foundTitles(tester), [
        'Barricade Days',
        'Kites Over Ba Sing Se',
      ]);
      expect((await said(idOf(barricadeDays)))?.signal, Steer.more);
      await reveal(tester, find.text('$_steering (1 choice)'));

      await press(tester, 'Refresh suggestions');

      // A fic the reader has spoken about is taste, not a suggestion: it
      // leaves the list, and what is like it is what is suggested.
      expect(find.text('Refresh suggestions'), findsNothing);
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
      await expectShown(tester, '1 suggestion');
    });

    testWidgets('pressed again, it is taken back', (tester) async {
      await open(tester);
      await pressOn(tester, onFound('Barricade Days', 'Less like this'));
      expect(find.text('Noted: less like this.'), findsOneWidget);

      await pressOn(tester, onFound('Barricade Days', 'Less like this'));

      expect(
        find.text('Noted: back to learning from it as usual.'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(onFound('Barricade Days', 'Less like this')),
        isSemantics(isToggled: false),
      );
      expect(await said(idOf(barricadeDays)), isNull);
    });

    testWidgets('the buttons on a suggestion are each named for its fic to '
        'a screen reader, which goes from button to button; so is "Clear '
        'choice" on what was steered', (tester) async {
      await (await server()).steer(idOf(oldRoads), Steer.less);
      await open(tester);

      for (final button in ['More like this', 'Less like this']) {
        await expectSaid(tester, '$button: Barricade Days');
      }
      await expectSaid(tester, 'Not interested: Barricade Days');
      // (And the line that opens what more there is to say of it.)
      await expectSaid(
        tester,
        RegExp(r'^Show details(, \+\d+ more)?: Barricade Days$'),
      );

      await press(tester, '$_steering (1 choice)');
      await expectSaid(tester, 'Clear choice: Old Roads');
    });

    testWidgets('"Not interested" takes the fic off the list, and says it '
        'will stay off', (tester) async {
      await open(tester);

      await pressOn(tester, onFound('Barricade Days', 'Not interested'));

      expect(
        find.text('You will not be shown this one again.'),
        findsOneWidget,
      );
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
      await expectShown(tester, '1 suggestion');
      expect((await said(idOf(barricadeDays)))?.hidden, isTrue);
    });

    testWidgets('"Not interested" pressed with a keyboard leaves the keyboard '
        'on the next suggestion, not back at the top', (tester) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      await open(tester);
      final button = onFound('Barricade Days', 'Not interested');
      await reveal(tester, button);
      Focus.of(tester.element(button)).requestFocus();
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);

      final on = FocusManager.instance.primaryFocus;
      expect(on, isNot(isA<FocusScopeNode>()), reason: 'not lost');
      expect(
        find
            .ancestor(
              of: find.byElementPredicate((each) => each == on!.context),
              matching: foundCardOf('Kites Over Ba Sing Se'),
            )
            .evaluate(),
        isNotEmpty,
        reason: 'on ${on?.context?.widget}',
      );
    });

    testWidgets('the fics in a search are not steered: a search is not a '
        'suggestion', (tester) async {
      await open(tester, at: '/discover/browse');

      expect(await foundTitles(tester), isNotEmpty);
      expect(find.text('More like this'), findsNothing);
      expect(find.text('Not interested'), findsNothing);
    });
  });

  group('what steers suggestions', () {
    testWidgets('says nothing has been said, until something has', (
      tester,
    ) async {
      await open(tester);

      await press(tester, _steering);

      expect(
        find.text(
          'You have not said anything yet. Use "More like this", "Less like '
          'this" and "Not interested" on suggestions, or under "More" on '
          'any fic in your hoard.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('lists what was said, newest first, and each can be taken '
        'back', (tester) async {
      await open(tester);
      await pressOn(tester, onFound('Kites Over Ba Sing Se', 'Less like this'));
      await pressOn(tester, onFound('Barricade Days', 'Not interested'));

      await press(tester, '$_steering (2 choices)');

      // Newest first: "not interested" in Barricade Days, then "less like"
      // Kites.
      expect(steered(tester), [
        ('Barricade Days', 'Not interested'),
        ('Kites Over Ba Sing Se', 'Less like this'),
      ]);

      await pressOn(tester, inSteering(find.text('Clear choice')).first);

      expect(find.text('Cleared.'), findsOneWidget);
      expect(find.text('$_steering (1 choice)'), findsOneWidget);
      expect(steered(tester), [('Kites Over Ba Sing Se', 'Less like this')]);
      expect(await said(idOf(barricadeDays)), isNull);
      // And the fic is suggested again.
      expect(await foundTitles(tester), contains('Barricade Days'));
    });

    testWidgets('to a screen reader the part is told piece by piece under '
        'its line: the box of tags is a box by its own name, not the whole '
        'part with every word in it; what was said of a fic is one thing '
        'with its title, and the button that clears it comes after', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await (await server()).steer(idOf(oldRoads), Steer.less);
      await open(tester);
      await press(tester, '$_steering (1 choice)');

      final box = tester
          .getSemantics(
            find.descendant(
              of: find.widgetWithText(
                TextField,
                'Never suggest fics with these tags',
              ),
              matching: find.byType(EditableText),
            ),
          )
          .getSemanticsData();
      expect(box.flagsCollection.isTextField, isTrue);
      expect(box.label, startsWith('Never suggest fics with these tags'));
      expect(box.label, isNot(contains('Old Roads')));
      expect(box.label, isNot(contains('Your shelves')));

      const said = 'Old Roads\nLess like this';
      final choice = tester.getSemantics(
        find.byWidgetPredicate(
          (widget) =>
              widget is RichText && widget.text.toPlainText() == 'Old Roads',
        ),
      );
      expect(choice.getSemanticsData().label, said);
      final around = told(tester, of: choice.parent);
      expect(around.sublist(around.indexOf('Old Roads / Less like this')), [
        'Old Roads / Less like this',
        'Clear choice: Old Roads',
      ]);
      handle.dispose();
    });

    testWidgets('the Enter key in the box of tags saves them, as the button '
        'does', (tester) async {
      await open(tester);
      await press(tester, _steering);

      await typeInto(tester, 'Never suggest fics with these tags', 'Angst');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Saved.'), findsOneWidget);
      expect(await (await server()).exclusions(), ['Angst']);
    });

    testWidgets('tags never to be suggested are kept, and what has one '
        'leaves the list', (tester) async {
      await open(tester);
      await press(tester, _steering);

      await typeInto(
        tester,
        'Never suggest fics with these tags',
        'Angst, Unhappy Ending',
      );
      await press(tester, 'Save tags');

      expect(find.text('Saved.'), findsOneWidget);
      expect(await (await server()).exclusions(), ['Angst', 'Unhappy Ending']);
      expect(find.text('$_steering (2 choices)'), findsOneWidget);
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
    });

    testWidgets('the tags kept are in the box the next time the app is '
        'opened', (tester) async {
      await (await server()).exclude(['Angst', 'Wine']);
      await open(tester);

      await press(tester, '$_steering (2 choices)');

      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(
                TextField,
                'Never suggest fics with these tags',
              ),
            )
            .controller!
            .text,
        'Angst, Wine',
      );
    });

    testWidgets('what was said of a hoarded fic under More is listed '
        'here too', (tester) async {
      await (await server()).steer(idOf(oldRoads), Steer.less);
      await open(tester);

      await press(tester, '$_steering (1 choice)');

      expect(steered(tester), [('Old Roads', 'Less like this')]);
    });

    testWidgets('a failure to save says so, and keeps what was typed', (
      tester,
    ) async {
      await open(tester);
      await press(tester, _steering);
      await typeInto(tester, 'Never suggest fics with these tags', 'Angst');
      hoard.unreachable = true;

      await press(tester, 'Save tags');

      expect(
        find.text(
          'That did not work: The server did not answer. Check your '
          'connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Angst'), findsOneWidget);
    });
  });

  group('a long list', () {
    setUp(() => stockMany(45));

    for (final device in devices.keys) {
      testWidgets('fills as the reader nears its end, and says when that '
          'is all ($device)', (tester) async {
        await open(tester, device: device);
        await expectShown(tester, '47 suggestions');
        expect(find.text('That is all of them.'), findsNothing);

        // Reading down to the end is what fetches the rest.
        final titles = await foundTitles(tester);

        expect(titles, hasLength(47));
        expect(titles.toSet(), hasLength(47));
        expect(find.text('That is all of them.'), findsOneWidget);
        expect(find.text('Loading more…'), findsNothing);
      });
    }

    testWidgets('the catalogue comes a page at a time too: it says how many '
        'there are, fetches more by itself, and the next page is added '
        'below without moving the reader', (tester) async {
      await open(tester, at: '/discover/browse');
      await expectShown(tester, '49 unhoarded fics');

      // The end of what has come says more is coming, while it is: to a
      // screen reader too, when it comes to be there.
      final answer = hoard.holding = Completer<void>();
      await reveal(tester, find.text('Loading more…'));
      expect(
        tester
            .getSemantics(find.text('Loading more…'))
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      tester.takeAnnouncements();
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final at = position.pixels;
      final length = position.maxScrollExtent;
      expect(find.text('That is all of them.'), findsNothing);

      hoard.holding = null;
      answer.complete();
      await tester.pumpAndSettle();

      expect(position.maxScrollExtent, greaterThan(length));
      expect(position.pixels, at);
      // What came is said to a screen reader, to whom a list growing
      // further down says nothing.
      List<String> said() => [
        for (final said in tester.takeAnnouncements()) said.message,
      ];
      expect(said(), ['20 more fics.']);

      // (Read on to its end: the last nine come when the reader is near
      // them, and are said then.)
      final titles = await foundTitles(tester);
      expect(titles, hasLength(49));
      expect(said(), ['9 more fics.']);
      expect(find.text('That is all of them.'), findsOneWidget);
      // Nothing has been searched for: the sites' own searches are not
      // offered.
      await expectNowhere(tester, find.textContaining('Not here?'));
    });

    testWidgets('a short list does not announce its end', (tester) async {
      final few = FakeHoard();
      final store = await stockedPhone(few);
      stockCatalogue(few);
      useDevice('phone');
      await pumpApp(tester, hoard: few, store: store, location: '/discover');

      expect(await foundTitles(tester), hasLength(2));

      expect(find.text('That is all of them.'), findsNothing);
      expect(find.text('Loading more…'), findsNothing);
    });

    testWidgets('a page that cannot be fetched says why, keeps what is '
        'there, and is fetched when asked again', (tester) async {
      await open(tester);
      hoard.unreachable = true;

      await reveal(tester, find.text('Try again'));

      expect(
        find.text(
          'Could not load more: The server did not answer. Check your '
          'connection and try again.',
        ),
        findsOneWidget,
      );
      // What was fetched is still there, above.
      expect(find.byType(FoundCard), findsWidgets);

      hoard.unreachable = false;
      await press(tester, 'Try again');

      expect(find.textContaining('Could not load more'), findsNothing);
      expect(await foundTitles(tester), hasLength(47));
    });
  });

  group('while the server is slow, or does not answer', () {
    testWidgets('the list says it is looking, and nothing claims to be '
        'empty', (tester) async {
      await open(tester, at: '/');
      final held = hoard.holding = Completer();

      await tester.tap(placeCalled('Discover'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Looking…'), findsOneWidget);
      expect(find.textContaining(_count), findsNothing);
      expect(find.textContaining('Nothing to suggest'), findsNothing);

      hoard.holding = null;
      held.complete();
      await tester.pumpAndSettle();

      expect(find.text('Looking…'), findsNothing);
      await expectShown(tester, '2 suggestions');
    });

    testWidgets('a list that cannot be fetched says why, and is fetched '
        'when asked again', (tester) async {
      await open(tester, at: '/');
      hoard.unreachable = true;

      await pressOn(tester, placeCalled('Discover'));

      expect(
        find.text(
          'Could not load this list: The server did not answer. Check your '
          'connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining(_count), findsNothing);

      hoard.unreachable = false;
      await press(tester, 'Try again');

      expect(find.textContaining('Could not load'), findsNothing);
      expect(await foundTitles(tester), [
        'Barricade Days',
        'Kites Over Ba Sing Se',
      ]);
    });

    testWidgets('a fic that cannot be hoarded says why, and can be tried '
        'again', (tester) async {
      await open(tester);
      hoard.unreachable = true;

      await pressOn(tester, onFound('Barricade Days', 'Hoard it'));

      expect(
        find.text(
          'That did not work: The server did not answer. Check your '
          'connection and try again.',
        ),
        findsOneWidget,
      );
      expect(onFound('Barricade Days', 'Hoarded: To read'), findsNothing);

      hoard.unreachable = false;
      await pressOn(tester, onFound('Barricade Days', 'Hoard it'));

      expect(onFound('Barricade Days', 'Hoarded: To read'), findsOneWidget);
    });

    testWidgets('a sign-in ended somewhere else sends the reader to sign '
        'in', (tester) async {
      await open(tester, at: '/');
      hoard.endSignIns();

      await pressOn(tester, placeCalled('Discover'));

      expect(find.text('Sign in'), findsWidgets);
      expect(find.text('For you'), findsNothing);
    });
  });

  group('Browse', () {
    Future<void> browse(WidgetTester tester, {String device = 'phone'}) =>
        open(tester, device: device, at: '/discover/browse');

    for (final device in devices.keys) {
      testWidgets('shows every fic the reader does not have, newest update '
          'first ($device)', (tester) async {
        await open(tester, device: device);

        await press(tester, 'Browse');

        expectOpenPlace(tester, 'Discover');
        await expectShown(tester, '4 unhoarded fics');
        await reveal(tester, foundCardOf('Elsewhere'));
        // (The screen builds what is near: the order is read off the cards
        // built, which by now is all four.)
        await reveal(tester, foundCardOf('Barricade Days'));
        // In reading order: further up, or on the same row and to the left
        // (a wide window has two cards to a row).
        final first = tester.getTopLeft(foundCardOf('Barricade Days'));
        final then = tester.getTopLeft(foundCardOf('A Study in Rain'));
        expect(
          first.dy < then.dy || (first.dy == then.dy && first.dx < then.dx),
          isTrue,
          reason: 'Barricade Days at $first, A Study in Rain at $then',
        );
      });
    }

    testWidgets('the list chosen is said to be', (tester) async {
      await open(tester);
      Finder chip(String name) =>
          find.ancestor(of: find.text(name), matching: find.byType(ChoiceChip));

      expect(tester.widget<ChoiceChip>(chip('For you')).selected, isTrue);
      expect(tester.widget<ChoiceChip>(chip('Browse')).selected, isFalse);

      await press(tester, 'Browse');

      expect(tester.widget<ChoiceChip>(chip('For you')).selected, isFalse);
      expect(tester.widget<ChoiceChip>(chip('Browse')).selected, isTrue);
      expect(
        tester.getSemantics(find.text('Browse')),
        isSemantics(isSelected: true),
      );
    });

    testWidgets('a fic not updated for over a year is flagged', (tester) async {
      await browse(tester);

      await reveal(tester, foundCardOf('Elsewhere'));

      expect(
        onFound(
          'Elsewhere',
          'In progress · updated 3 years ago · may be abandoned',
        ),
        findsOneWidget,
      );
      for (final line in [
        'Anonymous',
        'Original Work',
        'AO3 · Chapters: 2/?',
      ]) {
        expect(onFound('Elsewhere', line), findsOneWidget, reason: line);
      }
    });

    testWidgets('searching waits for the typing to stop, then shows what '
        'matches and what of it is hoarded already', (tester) async {
      await browse(tester);

      await typeInto(tester, 'Search the catalogue', 'slow burn');
      // The pause has not passed: nothing has been asked.
      await tester.pump(searchPause - const Duration(milliseconds: 1));
      expect(find.text('4 unhoarded fics'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();

      await expectShown(tester, '1 unhoarded fic');
      expect(await foundTitles(tester), ['A Study in Rain']);
      expect(find.text('2 matches are already in your hoard.'), findsOneWidget);
    });

    testWidgets('words typed a moment before a filter is chosen are asked '
        'for with it: the list is of what the box says', (tester) async {
      // (A screen tall enough to have the box and the filter on it at once.)
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1280, 2400);
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/discover/browse',
      );
      await openFilters(tester);
      await reveal(tester, find.text('Complete only'));

      // (Typed, and the filter pressed before the wait for typing to stop
      // is over.)
      await tester.enterText(
        find.widgetWithText(TextField, 'Search the catalogue'),
        'kites',
      );
      await tester.tap(find.text('Complete only'));
      await tester.pumpAndSettle();

      expect(
        typingIn(tester, 'Search the catalogue').textEditingValue.text,
        'kites',
      );
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
    });

    testWidgets("the keyboard's search key asks at once", (tester) async {
      await browse(tester);

      await typeInto(tester, 'Search the catalogue', 'kites');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
    });

    testWidgets('"See them in your hoard" shows the matches there', (
      tester,
    ) async {
      await browse(tester);
      await searchCatalogue(tester, 'slow burn');

      await press(tester, 'See them in your hoard');

      expectOpenPlace(tester, 'Hoard');
      expect((await allCardTitles(tester)).toSet(), {
        'The Long Way Round',
        'Old Roads',
      });
      await reveal(tester, find.widgetWithText(TextField, 'Search your hoard'));
      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, 'Search your hoard'),
            )
            .controller!
            .text,
        'slow burn',
      );
    });

    testWidgets('Browse is one search: no button sends the reader off to '
        'search one site on its own', (tester) async {
      await browse(tester);
      expect(find.text('On the sites'), findsNothing);
      await searchCatalogue(tester, 'slow burn');

      expect(
        find.textContaining(RegExp('^Search (AO3|FFN|SB|SV)')),
        findsNothing,
      );
      expect(opened, isEmpty);
    });

    testWidgets("the reader's own fandoms, from every site, the one with "
        'most fics in the hoard first: one pressed is the fandom searched '
        'for, everywhere Browse searches', (tester) async {
      await browse(tester);

      await expectShown(tester, 'Your fandoms:');
      // Small chips on one line, sideways for more; each says to a screen
      // reader what pressing it does.
      final fandoms = [
        for (final chip in tester.widgetList<ActionChip>(
          find.byType(ActionChip),
        ))
          (chip.label as Text).data!,
      ];
      expect(fandoms, contains('Les Misérables - Victor Hugo'));
      final tops = {
        for (final chip in find.byType(ActionChip).evaluate())
          tester.getRect(find.byWidget(chip.widget)).top,
      };
      expect(tops, hasLength(1), reason: 'one line');
      expect(
        find.bySemanticsLabel('Browse Les Misérables - Victor Hugo'),
        findsOneWidget,
      );

      await pressOn(
        tester,
        find.widgetWithText(ActionChip, 'Les Misérables - Victor Hugo'),
      );

      expect(opened, isEmpty, reason: 'no site opens on its own');
      await tester.pumpAndSettle();
      // (The filters say so, as if it had been chosen there.)
      expect(find.text('Filters (1 chosen)'), findsOneWidget);
      await openFilters(tester);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.controller?.text == 'fandom:"Les Misérables - Victor Hugo"',
        ),
        findsOneWidget,
      );
      // (Chosen, it is the search's: the shortcuts step aside.)
      expect(find.text('Your fandoms:'), findsNothing);
    });

    testWidgets('to a screen reader one of the reader’s fandoms is a button '
        'it can press, called by what pressing it does', (tester) async {
      final handle = tester.ensureSemantics();
      await browse(tester);
      await expectShown(tester, 'Your fandoms:');
      // (They are on one line, sideways for more: gone to first.)
      await tester.ensureVisible(
        find.widgetWithText(ActionChip, 'Les Misérables - Victor Hugo'),
      );
      await tester.pumpAndSettle();

      final chip = tester.getSemantics(
        find.bySemanticsLabel('Browse Les Misérables - Victor Hugo'),
      );
      expect(
        chip,
        isSemantics(
          label: 'Browse Les Misérables - Victor Hugo',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
        ),
      );

      await pressAsTold(tester, chip);

      await expectShown(tester, 'Filters (1 chosen)');
      handle.dispose();
    });

    testWidgets('nothing matching says so, without claiming there is '
        'nothing at all', (tester) async {
      await browse(tester);

      await searchCatalogue(tester, 'zeppelin');

      expect(find.text('Nothing unhoarded matches.'), findsOneWidget);
      await expectShown(tester, '0 unhoarded fics');
      expect(find.textContaining('already in your hoard'), findsNothing);
    });

    testWidgets('nothing matching offers the way back to everything: the '
        'box emptied and every filter off', (tester) async {
      await browse(tester);
      await openFilters(tester);
      await typeInto(tester, 'Filter string', 'category:gen');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await searchCatalogue(tester, 'zeppelin');
      await reveal(tester, find.text('Nothing unhoarded matches.'));
      await expectShown(tester, 'Filters (1 chosen)');

      await press(tester, 'Clear search and filters');

      expect(find.text('Nothing unhoarded matches.'), findsNothing);
      await expectShown(tester, '4 unhoarded fics');
      await expectShown(tester, 'Filters');
      final box = find.widgetWithText(TextField, 'Search the catalogue');
      await reveal(tester, box);
      expect(tester.widget<TextField>(box).controller?.text, isEmpty);
      // Where nothing narrows the list there is nothing to clear.
      expect(find.text('Clear search and filters'), findsNothing);
    });

    testWidgets('the lines that open a part of Browse are written alike: '
        '"Filters" as quietly as "Show search tips"', (tester) async {
      await browse(tester);

      final filters = tester.widget<Text>(find.text('Filters'));
      final tips = tester.widget<Text>(find.text('Show search tips'));
      expect(filters.style, isNotNull);
      expect(filters.style, tips.style);
    });

    testWidgets('narrows to a fandom typed into the fandom box, offered '
        'with how many fics it has', (tester) async {
      await browse(tester);
      await openFilters(tester);

      await typeInto(tester, 'Any fandom', 'avat');
      await press(tester, 'Avatar: The Last Airbender (2)');

      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
      await expectShown(tester, '1 unhoarded fic');

      await pressOn(tester, find.byTooltip('Clear the fandom'));

      await expectShown(tester, '4 unhoarded fics');
    });

    testWidgets('Enter in the fandom box chooses what it offers first', (
      tester,
    ) async {
      await browse(tester, device: 'wide');
      await openFilters(tester);

      await typeInto(tester, 'Any fandom', 'avatar');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
    });

    testWidgets('more than one letter is the beginning of a name', (
      tester,
    ) async {
      await browse(tester, device: 'wide');
      await pressOn(
        tester,
        find.descendant(
          of: find.ancestor(
            of: find.text('Sort by'),
            matching: find.byWidgetPredicate((widget) => widget is Choice),
          ),
          matching: find.byWidgetPredicate((w) => w is DropdownButton),
        ),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.keyS, character: 's');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH, character: 'h');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('Shortest first'), findsOneWidget);
      expect(find.text('Newest update'), findsNothing);
    });

    testWidgets('with large print they are one under another, each as '
        'wide as the screen', (tester) async {
      useDevice('phone');
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/discover/browse',
      );

      await reveal(tester, find.text('Sort by'));
      expect(
        tester.getRect(find.text('Sort by')).top,
        greaterThan(tester.getRect(find.text('Filters')).bottom),
      );
    });

    testWidgets('the order is there without unfolding anything; the '
        'filters are folded under the search box', (tester) async {
      await browse(tester);

      await expectShown(tester, 'Sort by');
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('Complete only'), findsNothing);
    });

    testWidgets('the list refills under the box being typed in: the box is '
        'not put up again, and the keyboard stays in it', (tester) async {
      await browse(tester);
      await searchCatalogue(tester, 'slow');
      final box = typingIn(tester, 'Search the catalogue');
      expect(box.widget.focusNode.hasFocus, isTrue);

      await searchCatalogue(tester, 'slow burn');

      expect(find.text('1 unhoarded fic'), findsOneWidget);
      expect(typingIn(tester, 'Search the catalogue'), same(box));
      expect(box.widget.focusNode.hasFocus, isTrue);
      expect(box.textEditingValue.text, 'slow burn');
    });

    testWidgets('choosing an order, or complete fics only, refills the list '
        'where the reader is: the screen does not move, and the search box '
        'is the one that was there', (tester) async {
      stockMany(45);
      await browse(tester);
      final first = (await foundTitles(tester)).first;
      // (Back up to the box, from the foot of the list.)
      await reveal(
        tester,
        find.widgetWithText(TextField, 'Search the catalogue'),
      );
      final box = typingIn(tester, 'Search the catalogue');

      await reveal(tester, find.text('Sort by'));
      var at = scrolledTo(tester);
      await choose(tester, 'Sort by', 'Longest first');

      expect(scrolledTo(tester), at);
      expect(typingIn(tester, 'Search the catalogue'), same(box));

      // (Further down, in the filters: the box is off the screen there,
      // and what is checked is that the screen stays where it is.)
      await openFilters(tester);
      await reveal(tester, find.text('Complete only'));
      at = scrolledTo(tester);
      await press(tester, 'Complete only');

      expect(scrolledTo(tester), at);
      await expectShown(tester, '2 unhoarded fics');
      // (Read last: reading the list goes down it. Longest first, of the
      // complete ones.)
      expect((await foundTitles(tester)).first, isNot(first));
    });

    testWidgets('what is shown goes pale while another search is on its '
        'way, and comes back with its answer', (tester) async {
      Iterable<double> shown() => tester
          .widgetList<Opacity>(
            find.ancestor(
              of: find.byType(FoundCard),
              matching: find.byType(Opacity),
            ),
          )
          .map((pale) => pale.opacity);
      await browse(tester);
      // (Under where the sites are offered, on a phone.)
      await reveal(tester, foundCardOf('Barricade Days'));
      expect(shown(), isNotEmpty);
      expect(shown(), everyElement(1));
      await openFilters(tester);
      final answer = hoard.holding = Completer<void>();

      await press(tester, 'Complete only');
      // (Down past the filters, to the list.)
      await reveal(tester, foundCardOf('Barricade Days'));

      expect(shown(), isNotEmpty);
      expect(shown(), everyElement(0.5));

      hoard.holding = null;
      answer.complete();
      await tester.pumpAndSettle();

      expect(shown(), everyElement(1));
      expect(await foundTitles(tester), [
        'A Study in Rain',
        'Kites Over Ba Sing Se',
      ]);
    });

    testWidgets('narrows to complete fics', (tester) async {
      await browse(tester);
      await openFilters(tester);

      await press(tester, 'Complete only');

      expect(await foundTitles(tester), [
        'A Study in Rain',
        'Kites Over Ba Sing Se',
      ]);

      await press(tester, 'Complete only');

      await expectShown(tester, '4 unhoarded fics');
    });

    testWidgets('puts the list in the order chosen', (tester) async {
      await browse(tester);

      for (final MapEntry(key: order, value: first) in {
        'Longest first': 'A Study in Rain',
        'Shortest first': 'Kites Over Ba Sing Se',
        'Title, A to Z': 'A Study in Rain',
        'Newest update': 'Barricade Days',
      }.entries) {
        await choose(tester, 'Sort by', order);
        expect((await foundTitles(tester)).first, first, reason: order);
      }
    });

    testWidgets('the search tips unfold', (tester) async {
      await browse(tester);

      expect(find.text('Hide search tips'), findsNothing);
      await press(tester, 'Show search tips');
      expect(find.text('Show search tips'), findsNothing);
      expect(find.text('Hide search tips'), findsOneWidget);

      expect(
        find.textContaining('pairing:hermione/draco  a pairing, in either'),
        findsOneWidget,
      );
    });

    testWidgets('"Hoard it" hoards the fic, and counts it as had', (
      tester,
    ) async {
      await browse(tester);
      await searchCatalogue(tester, 'slow burn');

      await pressOn(tester, onFound('A Study in Rain', 'Hoard it'));

      expect(onFound('A Study in Rain', 'Hoarded: To read'), findsOneWidget);
      await expectShown(tester, '0 unhoarded fics');
      expect(find.text('3 matches are already in your hoard.'), findsOneWidget);
      expect(
        (await held(hoard, phone, idOf(studyInRain))).status,
        Shelf.toRead,
      );
    });

    testWidgets('what was asked for is still asked for after a look '
        'elsewhere', (tester) async {
      await browse(tester);
      await searchCatalogue(tester, 'kites');

      await pressOn(tester, placeCalled('Home'));
      await pressOn(tester, placeCalled('Discover'));

      // The place opens where it was left: Browse, with its search.
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
      await reveal(
        tester,
        find.widgetWithText(TextField, 'Search the catalogue'),
      );
      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, 'Search the catalogue'),
            )
            .controller!
            .text,
        'kites',
      );
    });

    testWidgets('a server that has seen nothing says so', (tester) async {
      final bare = FakeHoard();
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: bare,
        store: signedInPhone(bare),
        location: '/discover/browse',
      );

      expect(
        find.text('This server has not seen any fics yet.'),
        findsOneWidget,
      );
    });

    testWidgets('a reader who has everything is told so', (tester) async {
      final all = FakeHoard();
      final store = await stockedPhone(all);
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: all,
        store: store,
        location: '/discover/browse',
      );

      await expectShown(
        tester,
        'Nothing left unhoarded: you have everything this server has seen.',
      );
    });
  });
}
