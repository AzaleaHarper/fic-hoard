// The hoard: by shelf, searched, filtered, in order, and what can be done
// to a fic from its card.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';
import '../helpers/told.dart';

const _unopened = 'https://archiveofourown.org/works/999';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
  });

  Future<void> open(WidgetTester tester, {String device = 'phone'}) async {
    useDevice(device);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
  }

  Future<Entry> server(Map<String, dynamic> story) =>
      held(hoard, phone, idOf(story));

  /// The server, asked as the reader of the phone.
  Future<HoardApi> api() async =>
      hoard.client(token: await phone.read(StoreKey.token));

  /// What a screen reader is told of the card of the fic called [title],
  /// thing by thing in the order it goes through them.
  List<String> toldOfCard(WidgetTester tester, String title) => told(
    tester,
    of: tester.getSemantics(
      find.descendant(of: cardOf(title), matching: find.byType(Card)),
    ),
  );

  group('finding a fic', () {
    testWidgets('every shelf says how many fics are on it', (tester) async {
      await open(tester);

      for (final shelf in [
        'All, 5 fics',
        'Reading, 2 fics',
        'To read, 1 fic',
        'Waiting, 0 fics',
        'Finished, 1 fic',
        'Dropped, 1 fic',
      ]) {
        expect(find.bySemanticsLabel(shelf), findsOneWidget, reason: shelf);
      }
    });

    testWidgets('the whole hoard comes most recently read first', (
      tester,
    ) async {
      await open(tester);

      expect(cardTitles(tester).first, 'Three Rooms');
    });

    testWidgets('a shelf shows what is on it, and is the one chosen', (
      tester,
    ) async {
      await open(tester);

      await pressOn(tester, shelfChip('Dropped'));

      expect(cardTitles(tester), ['Old Roads']);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Dropped, 1 fic')),
        isSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('All, 5 fics')),
        isSemantics(isSelected: false),
      );
      expect(
        onCard('Old Roads', 'Dropped at chapter 6 of 14 · 120,500 words'),
        findsOneWidget,
      );
      // No update for over a year: flagged, not hidden.
      expect(find.textContaining('may be abandoned'), findsOneWidget);
      // Who wrote it and its fandom: one line of its card.
      expect(
        onCard('Old Roads', 'Anonymous · Sherlock Holmes - Arthur Conan Doyle'),
        findsOneWidget,
      );
    });

    testWidgets('the shelf chosen is the one shown at the next start', (
      tester,
    ) async {
      await open(tester);
      await pressOn(tester, shelfChip('Finished'));

      await open(tester);

      expect(cardTitles(tester), ['Three Rooms']);
    });

    testWidgets('an empty shelf says so and offers to hoard a fic', (
      tester,
    ) async {
      await open(tester);

      await pressOn(tester, shelfChip('Waiting'));

      expect(find.text('Nothing on the Waiting shelf.'), findsOneWidget);
      expect(find.text('Hoard a fic'), findsNWidgets(2));
    });

    testWidgets('a fic nobody has opened shows its link, and says why', (
      tester,
    ) async {
      await open(tester);

      await pressOn(tester, shelfChip('To read'));

      expect(find.text(_unopened), findsOneWidget);
      expect(
        find.text(
          'Its title and details will appear once its page has been opened '
          'with the Fic Hoard browser script, or a bridge has reported it.',
        ),
        findsOneWidget,
      );
      expect(find.text('Start reading'), findsOneWidget);
      // (The rest, under More.)
      await openMore(tester, _unopened);
      expect(find.text('Mark chapter 1 read'), findsOneWidget);
    });

    testWidgets('a title, a writer or a fandom that looks like the markup '
        'of a page is shown as the words it is', (tester) async {
      const title = '<img src=x onerror=alert(1)> & <b>bold</b>';
      final story = fic(
        id: '4141',
        title: title,
        authors: ['<script>alert(2)</script>'],
        fandoms: ['<i>Fandom</i> &amp; Co'],
      );
      await (await api()).observe([story]);
      await (await api()).hoard(idOf(story));
      await open(tester);

      await reveal(tester, cardOf(title));

      expect(
        onCard(title, 'by <script>alert(2)</script> · <i>Fandom</i> &amp; Co'),
        findsOneWidget,
      );
    });

    testWidgets('a fic not begun says so, with how long it is', (tester) async {
      final story = fic(
        id: '4040',
        title: 'Unread Yet',
        chapters: 4,
        planned: null,
        words: 9000,
      );
      await (await api()).observe([story]);
      await (await api()).hoard(idOf(story));
      await open(tester);

      await reveal(tester, cardOf('Unread Yet'));

      expect(
        onCard('Unread Yet', 'Not started · 4 chapters so far · 9,000 words'),
        findsOneWidget,
      );
    });

    testWidgets('a card says how far into the next chapter the reader '
        'stopped', (tester) async {
      await (await api()).keepPlace(
        idOf(paperBoats),
        chapter: 3,
        fraction: 0.2,
      );
      await open(tester);

      await reveal(tester, cardOf('Paper Boats'));

      expect(
        onCard(
          'Paper Boats',
          'Chapter 2 of 10 · 20% through chapter 3 · 8 chapters to read',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a place kept in a chapter further on is not the card’s '
        'to say: it is not in the chapter that is read next', (tester) async {
      await (await api()).keepPlace(
        idOf(paperBoats),
        chapter: 5,
        fraction: 0.2,
      );
      await open(tester);

      await reveal(tester, cardOf('Paper Boats'));

      expect(
        onCard('Paper Boats', 'Chapter 2 of 10 · 8 chapters to read'),
        findsOneWidget,
      );
      expect(find.textContaining('through chapter'), findsNothing);
    });

    testWidgets('a complete fic says so, with the day of its last chapter', (
      tester,
    ) async {
      await open(tester);

      await reveal(tester, cardOf('Three Rooms'));

      expect(
        onCard('Three Rooms', 'Complete · last chapter Nov 30, 2025'),
        findsOneWidget,
      );
    });

    testWidgets('searching looks in titles, writers, fandoms and tags, for '
        'every word typed', (tester) async {
      await open(tester);

      await typeInto(tester, 'Search your hoard', 'boats avatar');
      await tester.pumpAndSettle();

      expect(cardTitles(tester), ['Paper Boats']);
      expect(find.text('Showing 1 of 5 fics'), findsOneWidget);
      // The list changed under the box being typed in: the box is the same
      // one, and the keyboard is still in it.
      final box = typingIn(tester, 'Search your hoard');
      expect(box.widget.focusNode.hasFocus, isTrue);
      await typeInto(tester, 'Search your hoard', 'boats');
      await tester.pumpAndSettle();
      expect(typingIn(tester, 'Search your hoard'), same(box));
      expect(box.widget.focusNode.hasFocus, isTrue);

      await typeInto(tester, 'Search your hoard', 'slow burn');
      await tester.pumpAndSettle();
      expect(find.text('Showing 2 of 5 fics'), findsOneWidget);
      expect(cardTitles(tester).first, 'The Long Way Round');

      await typeInto(tester, 'Search your hoard', 'no such fic');
      await tester.pumpAndSettle();
      expect(
        find.text('No fics match your search and filters.'),
        findsOneWidget,
      );

      await press(tester, 'Clear search and filters');

      expect(find.textContaining('Showing'), findsNothing);
      expect(cardTitles(tester).first, 'Three Rooms');
    });

    testWidgets('filters narrow the shelf, say how many are on, and are '
        'cleared together', (tester) async {
      await open(tester);

      await press(tester, 'Filter and sort');
      await choose(tester, 'Completion', 'Complete only');

      expect(cardTitles(tester), ['Three Rooms']);
      expect(find.text('Filter and sort (1 on)'), findsOneWidget);
      expect(find.text('Showing 1 of 5 fics'), findsOneWidget);

      await choose(tester, 'Site', 'FanFiction.Net');
      expect(find.text('Filter and sort (2 on)'), findsOneWidget);
      expect(
        find.text('No fics match your search and filters.'),
        findsOneWidget,
      );

      await press(tester, 'Clear search and filters');

      expect(find.text('Filter and sort'), findsOneWidget);
      expect(cardTitles(tester).first, 'Three Rooms');
    });

    testWidgets('a fandom can be the only one shown', (tester) async {
      await open(tester);

      await press(tester, 'Filter and sort');
      await choose(tester, 'Fandom', 'Avatar: The Last Airbender');

      expect(cardTitles(tester), ['Paper Boats']);
    });

    testWidgets('what is still being written, of one fandom', (tester) async {
      await (await api()).observe([studyInRain]);
      await (await api()).hoard(idOf(studyInRain));
      await open(tester);

      await press(tester, 'Filter and sort');
      await choose(tester, 'Completion', 'In progress only');
      await choose(tester, 'Fandom', 'Sherlock Holmes - Arthur Conan Doyle');

      expect(find.text('Filter and sort (2 on)'), findsOneWidget);
      // (Not the complete fic of that fandom, nor one in progress of
      // another.)
      expect(await allCardTitles(tester), ['The Long Way Round', 'Old Roads']);
    });

    testWidgets('the hoard can be put in another order', (tester) async {
      await open(tester);

      await press(tester, 'Filter and sort');
      for (final MapEntry(key: order, value: first) in {
        'Longest': 'Old Roads',
        'Shortest': 'Three Rooms',
        'Newest update': 'The Long Way Round',
        'Oldest update': 'Old Roads',
        'Recently read': 'Three Rooms',
      }.entries) {
        await choose(tester, 'Sort by', order);
        await reveal(tester, find.byType(FicCard).first);

        expect(cardTitles(tester).first, first, reason: order);
      }

      // By title: a fic known by its link alone is placed by its link.
      await choose(tester, 'Sort by', 'Title');
      expect(await allCardTitles(tester), [
        '',
        'Old Roads',
        'Paper Boats',
        'The Long Way Round',
        'Three Rooms',
      ]);
    });
  });

  group('a card', () {
    testWidgets('is compact: what the fic is, where the reader is, one '
        'thing to press and one row of More', (tester) async {
      await open(tester);

      await reveal(tester, find.text('Paper Boats'));
      expect(
        find.descendant(
          of: cardOf('Paper Boats'),
          matching: find.byType(FilledButton),
        ),
        findsOneWidget,
      );
      expect(onCard('Paper Boats', 'More'), findsOneWidget);
      for (final under in ['Mark chapter 3 read', 'Shelf', 'Unhoard']) {
        expect(onCard('Paper Boats', under), findsNothing, reason: under);
      }
      expect(
        tester.getSemantics(onCard('Paper Boats', 'More')),
        isSemantics(
          label:
              'More for Paper Boats: mark read, summary, shelf, chapter, '
              'rating, note, tags, unhoard',
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );

      await openMore(tester, 'Paper Boats');

      expect(onCard('Paper Boats', 'Mark chapter 3 read'), findsOneWidget);
      expect(onCard('Paper Boats', 'Less'), findsOneWidget);
    });

    testWidgets('to a screen reader "More" is a button it can press, called '
        'by its fic and all it leads to: it says whether it is open, and '
        'that the keyboard is on it when it is', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      await reveal(tester, onCard('Paper Boats', 'More'));

      final more = tester.getSemantics(onCard('Paper Boats', 'More'));
      expect(
        more,
        isSemantics(
          label:
              'More for Paper Boats: mark read, summary, shelf, chapter, '
              'rating, note, tags, unhoard',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
          isFocused: false,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );

      await pressAsTold(tester, more);

      expect(onCard('Paper Boats', 'Mark chapter 3 read'), findsOneWidget);
      final less = onCard('Paper Boats', 'Less');
      expect(
        tester.getSemantics(less),
        isSemantics(
          label:
              'Less for Paper Boats: mark read, summary, shelf, chapter, '
              'rating, note, tags, unhoard',
          isButton: true,
          hasTapAction: true,
          isExpanded: true,
        ),
      );

      Focus.of(tester.element(less)).requestFocus();
      await tester.pumpAndSettle();
      expect(tester.getSemantics(less), isSemantics(isFocused: true));
      handle.dispose();
    });

    // (What is new on a fic is drawn over its title, and its squares to
    // the left of it: all of that was told first, and then the title.)
    testWidgets('is told to a screen reader from its title on: who wrote it '
        'and its fandoms, what its squares show, and then what is new on '
        'it', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      // (All of the card on the screen: what is off it is not told.)
      await reveal(
        tester,
        onCard('The Long Way Round', 'Continue at chapter 4'),
      );
      expect(
        onCard('The Long Way Round', 'Mark as seen').hitTestable(),
        findsOne,
      );

      final card = tester.getSemantics(
        find.descendant(
          of: cardOf('The Long Way Round'),
          matching: find.byType(Card),
        ),
      );
      expect(told(tester, of: card).take(7), [
        'The Long Way Round',
        'by quillfeather · Sherlock Holmes - Arthur Conan Doyle',
        'Work in progress',
        '2 new chapters · 14,650 words',
        'Stop showing this as new. The fic stays in your hoard.',
        'Mark as seen: The Long Way Round',
        'Shelf: Reading',
      ]);
      handle.dispose();
    });

    // (Down a list every card has the same buttons: "More", "Open fic".
    // Someone who goes from button to button, as a screen reader lets
    // them, heard the same words again and again, of no fic.)
    testWidgets('what is pressed on it is named for its fic to a screen '
        'reader, which goes from button to button: the way to read it, '
        '"More", and "Mark as seen"; a fic known only by its link, by the '
        'link', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);

      const more =
          'More for The Long Way Round: mark read, summary, shelf, chapter, '
          'rating, note, tags, unhoard';
      for (final name in [
        'Mark as seen: The Long Way Round',
        'Continue at chapter 4: The Long Way Round',
        more,
        'Open fic: Three Rooms',
        'Start reading: $_unopened',
      ]) {
        await expectSaid(tester, name);
      }
      handle.dispose();
    });

    testWidgets('says its shelf where every shelf is listed, and only there', (
      tester,
    ) async {
      await open(tester);

      await reveal(tester, find.text('Paper Boats'));
      expect(onCard('Paper Boats', 'Reading'), findsOneWidget);
      expect(find.bySemanticsLabel('Shelf: Reading'), findsWidgets);

      await pressOn(tester, shelfChip('Reading'));

      expect(onCard('Paper Boats', 'Reading'), findsNothing);
    });

    // (A screen reader reads words out in the voice of the language it is
    // told they are in.)
    testWidgets('the summary of a fic in another language than the app’s, '
        'which is under More, is told to a screen reader in that language; '
        'what the app says on the card is not, and on the card of a fic in '
        'the app’s language no language is told. A summary that has none of '
        'the letters of its fic’s language (one in English, of a fic in '
        'Russian) is not told in it', (tester) async {
      final handle = tester.ensureSemantics();
      final letters = {
        ...fic(
          id: '9001',
          title: 'Письма из ниоткуда',
          summary: 'Она писала ему каждый день.',
        ),
        'language': 'Русский',
      };
      final inEnglish = {
        ...fic(
          id: '9002',
          title: 'Letters from Nowhere',
          summary: 'She wrote to him every day.',
        ),
        'language': 'English',
      };
      final summedUpInEnglish = {
        ...fic(
          id: '9003',
          title: 'Бумажные письма',
          summary: 'She wrote to him every day.',
        ),
        'language': 'Русский',
      };
      // (The newest of the hoard, so the first of it.)
      hoard.now = hoard.now.add(const Duration(minutes: 1));
      final server = await api();
      await server.hoard(idOf(inEnglish), meta: inEnglish);
      hoard.now = hoard.now.add(const Duration(minutes: 1));
      await server.hoard(idOf(summedUpInEnglish), meta: summedUpInEnglish);
      hoard.now = hoard.now.add(const Duration(minutes: 1));
      await server.hoard(idOf(letters), meta: letters);
      server.close();
      await open(tester);

      Locale? toldIn(String words) => tester
          .getSemantics(onCard('Письма из ниоткуда', words))
          .getSemanticsData()
          .locale;
      // (The card itself has no summary: it is under More.)
      expect(
        onCard('Письма из ниоткуда', 'Она писала ему каждый день.'),
        findsNothing,
      );
      for (final words in [
        'by quillfeather · Sherlock Holmes - Arthur Conan Doyle',
        'More',
      ]) {
        expect(toldIn(words), isNull, reason: words);
      }

      await openMore(tester, 'Письма из ниоткуда');

      expect(toldIn('Она писала ему каждый день.'), const Locale('ru'));
      expect(toldIn('Unhoard'), isNull);

      // The fic in Russian that is summed up in English: its summary is
      // told as the app's own words are.
      await reveal(tester, cardOf('Бумажные письма'));
      await openMore(tester, 'Бумажные письма');
      expect(
        tester
            .getSemantics(
              onCard('Бумажные письма', 'She wrote to him every day.'),
            )
            .getSemanticsData()
            .locale,
        isNull,
      );

      // On the card of a fic in the app's own language (its site says
      // so), nothing is told of any language.
      await reveal(tester, cardOf('Letters from Nowhere'));
      expect(
        languagesTold(
          tester.getSemantics(
            find.descendant(
              of: cardOf('Letters from Nowhere'),
              matching: find.byType(Card),
            ),
          ),
        ),
        {null},
      );
      handle.dispose();
    });

    testWidgets('a title that has none of the letters of its fic’s language '
        '(one in English over a fic in Russian) is told as every title was, '
        'in the app’s own; the fic’s summary, in Russian, is told in '
        'Russian', (tester) async {
      final handle = tester.ensureSemantics();
      final letters = {
        ...fic(
          id: '9003',
          title: 'Paper Letters',
          summary: 'Она писала ему каждый день.',
        ),
        'language': 'Русский',
      };
      hoard.now = hoard.now.add(const Duration(minutes: 1));
      final server = await api();
      await server.hoard(idOf(letters), meta: letters);
      server.close();
      await open(tester);

      final title = tester.getSemantics(find.text('Paper Letters'));
      expect(
        title,
        isSemantics(
          label: 'Paper Letters',
          hint: 'Open the fic on its site',
          isHeader: true,
          isLink: true,
          hasTapAction: true,
        ),
      );
      expect(title.getSemanticsData().locale, isNull);
      expect(title.getSemanticsData().attributedHint.attributes, isEmpty);
      await openMore(tester, 'Paper Letters');
      expect(
        tester
            .getSemantics(
              onCard('Paper Letters', 'Она писала ему каждый день.'),
            )
            .getSemanticsData()
            .locale,
        const Locale('ru'),
      );
      handle.dispose();
    });

    testWidgets('the title of a fic in another language than the app’s is '
        'told to a screen reader in that language, and is one thing as '
        'before: a heading and a link called by the fic’s name, pressed to '
        'open it. What pressing it does is marked as said in the app’s own '
        'language. Nothing else of the card is told differently, or in '
        'another order', (tester) async {
      final handle = tester.ensureSemantics();
      // Two fics alike in all but their name, and in that only the first
      // one's site says what it is written in.
      final letters = {
        ...fic(id: '9001', title: 'Письма из ниоткуда'),
        'language': 'Русский',
      };
      final unsaid = fic(id: '9002', title: 'Письма издалека');
      hoard.now = hoard.now.add(const Duration(minutes: 1));
      final server = await api();
      await server.hoard(idOf(unsaid), meta: unsaid);
      hoard.now = hoard.now.add(const Duration(minutes: 1));
      await server.hoard(idOf(letters), meta: letters);
      server.close();
      await open(tester);

      final title = tester.getSemantics(find.text('Письма из ниоткуда'));
      expect(
        title,
        isSemantics(
          label: 'Письма из ниоткуда',
          hint: 'Open the fic on its site',
          isHeader: true,
          isLink: true,
          hasTapAction: true,
        ),
      );
      final said = title.getSemanticsData();
      expect(said.headingLevel, 3);
      expect(title.childrenCount, 0);
      expect(said.locale, const Locale('ru'));
      // (A phone's screen reader is handed a thing's language for all that
      // is said of it, unless some of it says its own.)
      const does = 'Open the fic on its site';
      expect(said.attributedHint.attributes, [
        isA<LocaleStringAttribute>()
            .having((it) => it.locale, 'language', const Locale('en'))
            .having(
              (it) => it.range,
              'of',
              const TextRange(start: 0, end: does.length),
            ),
      ]);
      await pressAsTold(tester, title);
      expect(opened, ['https://archiveofourown.org/works/9001']);

      // The other one: as every title was.
      await reveal(tester, find.text('Письма издалека'));
      final other = tester.getSemantics(find.text('Письма издалека'));
      expect(
        other,
        isSemantics(
          label: 'Письма издалека',
          hint: does,
          isHeader: true,
          isLink: true,
          hasTapAction: true,
        ),
      );
      expect(other.getSemanticsData().locale, isNull);
      expect(other.getSemanticsData().attributedHint.attributes, isEmpty);

      // What is told of the two cards, thing by thing in its order, differs
      // by their names alone.
      Future<List<String>> of(String name) async {
        await reveal(tester, cardOf(name));
        return [
          for (final thing in toldOfCard(tester, name))
            thing.replaceAll(name, '(its name)'),
        ];
      }

      final second = await of('Письма издалека');
      expect(await of('Письма из ниоткуда'), second);
      expect(second.first, '(its name)');
      expect(second.length, greaterThan(5));
      handle.dispose();
    });
  });

  group('managing a fic', () {
    Future<void> manage(WidgetTester tester, String title) async {
      await open(tester);
      await openMore(tester, title);
    }

    testWidgets('it is moved to another shelf', (tester) async {
      await manage(tester, 'Paper Boats');

      await choose(
        tester,
        'Shelf',
        'Waiting until it is finished',
        within: cardOf('Paper Boats'),
      );

      expect(find.text('Moved to Waiting.'), findsOneWidget);
      await expectSaid(tester, 'Waiting, 1 fic');
      expect((await server(paperBoats)).status, Shelf.waiting);
    });

    testWidgets('moved off the shelf being looked at, with a keyboard, the '
        'keyboard stays where the card was: on the next one, not back at the '
        'top of the screen', (tester) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      await open(tester);
      await pressOn(tester, shelfChip('Reading'));
      await openMore(tester, 'Paper Boats');

      await choose(
        tester,
        'Shelf',
        'Waiting until it is finished',
        within: cardOf('Paper Boats'),
      );
      expect(find.text('Paper Boats'), findsNothing);

      final on = FocusManager.instance.primaryFocus;
      expect(on, isNot(isA<FocusScopeNode>()), reason: 'not lost');
      expect(
        find
            .ancestor(
              of: find.byElementPredicate((each) => each == on!.context),
              matching: cardOf('The Long Way Round'),
            )
            .evaluate(),
        isNotEmpty,
        reason: 'on the card that took its place: ${on?.context?.widget}',
      );
    });

    testWidgets('Finished with chapters unread is asked first: it counts '
        'them all as read', (tester) async {
      await manage(tester, 'Paper Boats');

      await choose(tester, 'Shelf', 'Finished', within: cardOf('Paper Boats'));
      expect(
        find.text('Move to Finished? That counts all 10 chapters as read.'),
        findsOneWidget,
      );
      await press(tester, 'Cancel');

      expect((await server(paperBoats)).status, Shelf.reading);
      await expectSaid(tester, 'Reading, 2 fics');

      await choose(tester, 'Shelf', 'Finished', within: cardOf('Paper Boats'));
      await press(tester, 'Move to Finished');

      expect(find.text('Moved to Finished.'), findsOneWidget);
      final entry = await server(paperBoats);
      expect(entry.status, Shelf.finished);
      expect(entry.lastChapter, 10);
    });

    testWidgets('the chapter reached goes forward and back by one', (
      tester,
    ) async {
      await manage(tester, 'Paper Boats');
      expect(onCard('Paper Boats', '2 of 10'), findsOneWidget);

      await pressOn(tester, onCard('Paper Boats', '+ 1'));
      expect(onCard('Paper Boats', '3 of 10'), findsOneWidget);
      expect((await server(paperBoats)).lastChapter, 3);

      await pressOn(tester, onCard('Paper Boats', '− 1'));
      await pressOn(tester, onCard('Paper Boats', '− 1'));
      expect(onCard('Paper Boats', '1 of 10'), findsOneWidget);
      expect((await server(paperBoats)).lastChapter, 1);
    });

    testWidgets('all of it is marked read at once, when asked twice', (
      tester,
    ) async {
      await manage(tester, 'Paper Boats');

      await pressOn(tester, onCard('Paper Boats', 'Mark all read'));
      expect(find.text('Mark all 10 chapters read?'), findsOneWidget);
      await tester.tap(find.text('Mark all read').last);
      await tester.pumpAndSettle();

      expect(
        onCard('Paper Boats', 'Caught up · chapter 10 of 10 · 61,000 words'),
        findsOneWidget,
      );
      expect((await server(paperBoats)).lastChapter, 10);
    });

    testWidgets('a rating is given, changed and taken away', (tester) async {
      await manage(tester, 'Paper Boats');
      Finder stars(int count) => find.descendant(
        of: cardOf('Paper Boats'),
        matching: find.byTooltip(count == 1 ? '1 star' : '$count stars'),
      );

      await pressOn(tester, stars(4));
      expect((await server(paperBoats)).rating, 4);
      expect(tester.getSemantics(stars(3)), isSemantics(isSelected: true));
      expect(tester.getSemantics(stars(5)), isSemantics(isSelected: false));

      await pressOn(tester, stars(2));
      expect((await server(paperBoats)).rating, 2);

      // Pressing the rating it has takes the rating away.
      await pressOn(tester, stars(2));
      expect((await server(paperBoats)).rating, isNull);
    });

    testWidgets('a note is saved, and emptied', (tester) async {
      await manage(tester, 'Paper Boats');
      final note = find.descendant(
        of: cardOf('Paper Boats'),
        matching: find.widgetWithText(TextField, 'Your note'),
      );

      await tester.enterText(note, '  Reread in winter.  ');
      await pressOn(tester, onCard('Paper Boats', 'Save note'));

      expect(find.text('Note saved.'), findsOneWidget);
      expect((await server(paperBoats)).note, 'Reread in winter.');

      await tester.enterText(note, '');
      await pressOn(tester, onCard('Paper Boats', 'Save note'));

      expect((await server(paperBoats)).note, isNull);
    });

    testWidgets('what the squares at its head show is there in words, by '
        'its site’s names for them: a square is a letter and a colour', (
      tester,
    ) async {
      final api = hoard.client(token: await phone.read(StoreKey.token));
      final onArchive = {
        ...fic(id: '4242', title: 'Salt and Silence'),
        'rating': 'Teen And Up Audiences',
        'categories': ['F/M', 'Gen'],
        'warnings': ['Major Character Death'],
      };
      final onFfn = {
        ...fic(site: 'ffn', id: '4343', title: 'Kite Weather'),
        'rating': 'K+',
      };
      await api.hoard(idOf(onArchive), meta: onArchive);
      await api.hoard(idOf(onFfn), meta: onFfn);
      api.close();
      await open(tester);
      Finder said(String title, String words) => find.descendant(
        of: cardOf(title),
        matching: find.text(words, findRichText: true),
      );

      expect(
        said('Salt and Silence', 'Rating: Teen And Up Audiences'),
        findsNothing,
      );
      await openMore(tester, 'Salt and Silence');

      for (final words in [
        'Rating: Teen And Up Audiences',
        'Archive Warnings: Major Character Death',
        'Categories: F/M · Gen',
      ]) {
        await reveal(tester, said('Salt and Silence', words));
        expect(said('Salt and Silence', words), findsOneWidget, reason: words);
      }

      await openMore(tester, 'Kite Weather');
      await reveal(tester, said('Kite Weather', 'Rated: K+'));
      expect(said('Kite Weather', 'Rated: K+'), findsOneWidget);
      // (A site that gives a fic no warnings or category has no line for
      // them.)
      expect(
        find.descendant(
          of: cardOf('Kite Weather'),
          matching: find.textContaining('Archive Warnings', findRichText: true),
        ),
        findsNothing,
      );
    });

    testWidgets('a note half typed is still there after the list has been '
        'scrolled far from its card and back', (tester) async {
      // A hoard long enough that the card is let go of when it is far off.
      final api = hoard.client(token: await phone.read(StoreKey.token));
      for (var i = 0; i < 12; i++) {
        final filler = fic(id: '77$i', title: 'Filler $i');
        await api.hoard(idOf(filler), meta: filler);
      }
      api.close();
      await manage(tester, 'Paper Boats');
      final note = find.descendant(
        of: cardOf('Paper Boats'),
        matching: find.widgetWithText(TextField, 'Your note'),
      );
      await reveal(tester, note);
      await tester.enterText(note, 'Reread in wi');
      await tester.pump();

      final screen = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final was = screen.pixels;
      screen.jumpTo(
        was < screen.maxScrollExtent / 2 ? screen.maxScrollExtent : 0,
      );
      await tester.pumpAndSettle();
      expect(cardOf('Paper Boats'), findsNothing);
      screen.jumpTo(was);
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(note).controller!.text, 'Reread in wi');
      // Not saved by being kept: the server has what it had.
      expect((await server(paperBoats)).note, isNull);

      // Once saved, the card shows what is saved, as any card does.
      await pressOn(tester, onCard('Paper Boats', 'Save note'));
      expect((await server(paperBoats)).note, 'Reread in wi');
    });

    testWidgets('a note being typed keeps the keyboard, and what is typed, '
        'when a fic is hoarded somewhere else meanwhile: the list does not '
        'move, and the fic is shown when asked for', (tester) async {
      final api = hoard.client(token: await phone.read(StoreKey.token));
      for (var i = 0; i < 12; i++) {
        final filler = fic(id: '77$i', title: 'Filler $i');
        await api.hoard(idOf(filler), meta: filler);
      }
      api.close();
      await manage(tester, 'Paper Boats');
      final note = find.descendant(
        of: cardOf('Paper Boats'),
        matching: find.widgetWithText(TextField, 'Your note'),
      );
      await reveal(tester, note);
      await tester.enterText(note, 'Reread in wi');
      await tester.pump();
      bool typedInto() => Focus.of(
        tester.element(
          find.descendant(of: note, matching: find.byType(EditableText)),
        ),
      ).hasFocus;
      expect(typedInto(), isTrue);
      final at = tester.getRect(note);

      // With the browser script, say, while the app is not looked at: the
      // newest fic of the hoard, so the first of it.
      await hoardElsewhere(hoard, phone, 'Hoarded Elsewhere');
      await lookAwayAndBack(tester, hoard);

      expect(tester.widget<TextField>(note).controller!.text, 'Reread in wi');
      expect(typedInto(), isTrue);
      expect(tester.testTextInput.hasAnyClients, isTrue);
      // The box is where it was: the fic waits over the list.
      expect(tester.getRect(note), at);
      expect(find.text('1 new fic:'), findsOneWidget);
      // And it comes in when asked for: it is the first of the hoard.
      await pressOn(tester, find.widgetWithText(TextButton, 'Show'));
      expect(cardTitles(tester).first, 'Hoarded Elsewhere');
    });

    testWidgets('what it teaches Discover is chosen, and narrowed', (
      tester,
    ) async {
      await manage(tester, 'Paper Boats');

      await choose(
        tester,
        'Use for suggestions',
        'Less like this',
        within: cardOf('Paper Boats'),
      );
      expect(find.text('Noted: less like this.'), findsOneWidget);
      expect((await server(paperBoats)).signal, Steer.less);

      await reveal(
        tester,
        find.text('Less like this because of its… (tick none for all of it)'),
      );
      await press(tester, 'pairing');
      await press(tester, 'length');
      expect((await server(paperBoats)).aspects, ['pairing', 'length']);
      await press(tester, 'pairing');
      expect((await server(paperBoats)).aspects, ['length']);

      await choose(
        tester,
        'Use for suggestions',
        'Learn from this fic as usual',
        within: cardOf('Paper Boats'),
      );
      expect(
        find.text('Noted: back to learning from it as usual.'),
        findsOneWidget,
      );
      expect((await server(paperBoats)).signal, isNull);
      expect(find.text('pairing'), findsNothing);
    });

    // (The hoard is for finding a fic kept: as many cards as fit, each
    // saying what its fic is called. What it is about is one press away.)
    testWidgets('its summary and tags are not on its card: they are under '
        'More, whole, the summary first of what is read there, with '
        'everyone who wrote it, every fandom of it and the day it was last '
        'updated', (tester) async {
      await open(tester);

      await reveal(tester, find.text('The Long Way Round'));
      for (final under in [
        'A case that will not stay closed.',
        'Sherlock Holmes/John Watson',
        'Slow Burn',
      ]) {
        expect(
          find.descendant(
            of: cardOf('The Long Way Round'),
            matching: find.textContaining(under, findRichText: true),
          ),
          findsNothing,
          reason: under,
        );
      }
      // (How long ago it was updated is on the card; the day, under More.)
      expect(
        onCard('The Long Way Round', 'In progress · updated 3 days ago'),
        findsOneWidget,
      );

      await openMore(tester, 'The Long Way Round');

      // The summary is the first thing to read under More: over the shelf.
      final summary = onCard(
        'The Long Way Round',
        'A case that will not stay closed.',
      );
      expect(tester.widget<Text>(summary).maxLines, isNull);
      expect(
        tester.getRect(summary).bottom,
        lessThanOrEqualTo(
          tester.getRect(onCard('The Long Way Round', 'Shelf')).top,
        ),
      );
      await reveal(tester, find.text('Slow Burn'));

      expect(find.text('A case that will not stay closed.'), findsOneWidget);
      expect(find.text('Sherlock Holmes/John Watson'), findsOneWidget);
      expect(
        onCard(
          'The Long Way Round',
          'By quillfeather. Fandoms: Sherlock Holmes - Arthur Conan Doyle.',
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: cardOf('The Long Way Round'),
          matching: find.textContaining('Jun 12, 2026', findRichText: true),
        ),
        findsOneWidget,
      );
      // Said to be tags, in words on the screen; a screen reader is told
      // once, by the group they are in.
      expect(find.text('Tags:'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Tags:')), findsNothing);
      expect(find.bySemanticsLabel(RegExp(r'^Tags\n')), findsOneWidget);
    });

    testWidgets('it is unhoarded only when asked twice', (tester) async {
      await manage(tester, 'Paper Boats');

      await pressOn(tester, onCard('Paper Boats', 'Unhoard'));
      expect(
        find.text(
          'Unhoard this fic? It leaves your hoard, and its reading log goes '
          'with it.',
        ),
        findsOneWidget,
      );
      // Red, as the button that asked is: not the green of going on.
      final go = find.ancestor(
        of: find.text('Unhoard').last,
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      );
      final theme = Theme.of(tester.element(go));
      expect(
        tester
            .widget<FilledButton>(go)
            .style
            ?.backgroundColor
            ?.resolve(const {}),
        theme.colorScheme.error,
      );
      await press(tester, 'Cancel');
      expect(find.text('Paper Boats'), findsOneWidget);

      await pressOn(tester, onCard('Paper Boats', 'Unhoard'));
      await tester.tap(find.text('Unhoard').last);
      await tester.pumpAndSettle();

      expect(find.text('Unhoarded.'), findsOneWidget);
      expect(find.text('Paper Boats'), findsNothing);
      await expectSaid(tester, 'All, 4 fics');
      expect(
        await hoard.client(token: await phone.read(StoreKey.token)).library(),
        hasLength(4),
      );
    });

    testWidgets('a fic finished or dropped offers "more" and "less like '
        'this" under More, as a choice that stays pressed', (tester) async {
      await open(tester);
      await pressOn(tester, shelfChip('Dropped'));
      await press(tester, 'More');
      // (First of all under More; once pressed, the Suggestions list
      // further down says it too.)
      final less = find.text('Less like this').first;

      await pressOn(tester, less);

      expect(find.text('Noted: less like this.'), findsOneWidget);
      expect(tester.getSemantics(less), isSemantics(isToggled: true));
      expect((await server(oldRoads)).signal, Steer.less);

      // Pressed again, it is taken back.
      await pressOn(tester, less);

      expect((await server(oldRoads)).signal, isNull);
    });
  });

  testWidgets('a finished fic has the way to its kudos button under More; '
      'one being read, or given up on, or on a site with no kudos, has '
      'not', (tester) async {
    useDevice('phone');
    final hoard = FakeHoard();
    final phone = await stockedPhone(hoard);
    final api = hoard.client(token: await phone.read(StoreKey.token));
    await api.progress(idOf(paperBoats), chapter: 10);
    await api.move(idOf(paperBoats), Shelf.finished);
    api.close();
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

    for (final (title, offers) in [
      ('Three Rooms', true),
      ('The Long Way Round', false),
      ('Old Roads', false),
      ('Paper Boats', false),
    ]) {
      await openMore(tester, title);
      expect(
        onCard(title, 'Leave kudos on its site'),
        offers ? findsOneWidget : findsNothing,
        reason: title,
      );
      if (offers) {
        await pressOn(tester, onCard(title, 'Leave kudos on its site'));
        expect(opened, ['https://archiveofourown.org/works/777#feedback']);
      }
    }
  });
}
