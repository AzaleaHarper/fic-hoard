// Reading a fic on its own site, inside the app: what the reader is told
// under the page, what reaches the server, and when.

import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/application/reader/reader.dart';
import 'package:fic_hoard/application/reader/reader_settings.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';

final Uri _search = Uri.parse(
  'https://archiveofourown.org/works/search?q=rain',
);
final Uri _front = Uri.parse('https://archiveofourown.org/');

void main() {
  late FakeHoard server;
  late MemoryStore store;
  late FakeSite site;
  late FakeScreen screen;
  late ReaderSettings settings;
  late Reader reader;
  late HoardApi? api;
  late List<Uri> outside;
  late int signedOut;
  late int changes;

  setUp(() async {
    server = FakeHoard();
    store = await stockedPhone(server);
    stockCatalogue(server);
    site = FakeSite();
    screen = FakeScreen();
    settings = await ReaderSettings.load(store);
    api = server.client(token: await store.read(StoreKey.token));
    outside = [];
    signedOut = 0;
    changes = 0;
    reader = Reader(
      site: site,
      screen: screen,
      settings: settings,
      fics: () => api,
      catalogue: () => api,
      openOutside: (address) async => outside.add(address),
      now: () => server.now,
      onSignedOut: () => signedOut++,
    )..addListener(() => changes++);
  });

  tearDown(() => reader.dispose());

  /// Time passes, and the page is looked at once a second as it does.
  Future<void> wait(int seconds) async {
    for (var second = 0; second < seconds; second++) {
      server.now = server.now.add(const Duration(seconds: 1));
      await reader.look();
      await pumpEventQueue();
    }
  }

  /// What the server holds about [fic] for the reader.
  Future<Entry> kept(Map<String, dynamic> fic) =>
      held(server, store, idOf(fic));

  /// Opens chapter [here] of [fic], and looks at it until the hoard has
  /// answered.
  Future<void> read(
    Map<String, dynamic> fic,
    int here, {
    bool whole = false,
    bool chapter = true,
  }) async {
    final at = ao3Chapter(fic, here);
    site.put(
      at,
      storyPage(fic, here: here, whole: whole),
      chapter: chapter ? chapterOf(fic, here, whole: whole) : null,
    );
    await reader.open(at);
    await wait(1);
  }

  group('a chapter of a fic in the hoard', () {
    test('is read out of its page and shown, and the line says where the '
        'reader is in the fic', () async {
      await read(longWay, 4);

      expect(reader.showsChapter, isTrue);
      expect(reader.chapter?.title, 'The Long Way Round');
      expect(reader.chapter?.here, 4);
      final line = reader.line! as HoardedLine;
      expect(line.entry.status, Shelf.reading);
      expect(line.entry.lastChapter, 3);
      expect(line.entry.work.chaptersPosted, 7);
      expect(reader.busy, isFalse);
    });

    test('tells the catalogue what its page says', () async {
      await read(fic(chapters: 9, updatedAt: '2026-07-01'), 4);

      expect((await kept(longWay)).work.chaptersPosted, 9);
    });

    test('says it is looking while the hoard is asked', () async {
      final at = ao3Chapter(longWay, 4);
      site.put(at, storyPage(longWay, here: 4), chapter: chapterOf(longWay, 4));
      await reader.open(at);
      server.holding = Completer();

      final looking = reader.look();
      await pumpEventQueue();

      expect(reader.line, isA<LookingLine>());
      expect(reader.busy, isTrue);
      // The chapter does not wait for the hoard.
      expect(reader.chapter, isNotNull);

      server.holding!.complete();
      server.holding = null;
      await looking;
      expect(reader.line, isA<HoardedLine>());
      expect(reader.busy, isFalse);
    });

    test('counts as read once its end has been on screen, four seconds or '
        'more after it was drawn', () async {
      await read(longWay, 4);
      reader.laidOut();

      screen.atEnd = true;
      await wait(3);
      expect((await kept(longWay)).lastChapter, 3);
      expect(reader.line, isA<HoardedLine>());

      await wait(1);

      expect((await kept(longWay)).lastChapter, 4);
      final line = reader.line! as MarkedLine;
      expect(line.chapter, 4);
      expect(line.of, 7);
      expect(reader.entry?.lastChapter, 4);
    });

    test('is read at the first look that finds its end on screen, when it '
        'has been open a while', () async {
      await read(longWay, 4);
      reader.laidOut();
      await wait(30);
      expect((await kept(longWay)).lastChapter, 3);

      screen.atEnd = true;
      await wait(1);

      expect((await kept(longWay)).lastChapter, 4);
    });

    test('drawn again (the text made larger, the site’s page looked at '
        'and left) has still been open as long as it has: its end counts '
        'at once', () async {
      await read(longWay, 4);
      reader.laidOut();
      await wait(30);

      reader.laidOut();
      screen.atEnd = true;
      await wait(1);

      expect((await kept(longWay)).lastChapter, 4);
    });

    test('the next chapter has to be there its own few seconds', () async {
      await read(longWay, 4);
      reader.laidOut();
      await wait(30);
      await read(longWay, 5);

      reader.laidOut();
      screen.atEnd = true;
      await wait(2);
      expect((await kept(longWay)).lastChapter, 3);

      await wait(3);
      expect((await kept(longWay)).lastChapter, 5);
    });

    test('is not read by a flick to its end and away', () async {
      await read(longWay, 4);
      reader.laidOut();

      screen.atEnd = true;
      await wait(2);
      screen.atEnd = false;
      await wait(5);

      expect((await kept(longWay)).lastChapter, 3);
      expect(reader.line, isA<HoardedLine>());
    });

    test('is not read before it has been drawn', () async {
      await read(longWay, 4);
      screen
        ..ready = false
        ..atEnd = true;

      await wait(6);
      expect((await kept(longWay)).lastChapter, 3);

      screen.ready = true;
      reader.laidOut();
      await wait(3);
      expect((await kept(longWay)).lastChapter, 3);
      await wait(1);
      expect((await kept(longWay)).lastChapter, 4);
    });

    test('is marked once: the server is not told again and again', () async {
      await read(longWay, 4);
      screen.atEnd = true;
      await wait(5);
      final told = (await kept(longWay)).progressAt;

      await wait(5);

      expect((await kept(longWay)).progressAt, told);
      expect(reader.line, isA<MarkedLine>());
    });

    test('that was read before changes nothing and says nothing', () async {
      await read(longWay, 2);
      final before = await kept(longWay);
      screen.atEnd = true;

      await wait(6);

      expect(await kept(longWay), before);
      expect(reader.line, isA<HoardedLine>());
    });

    test('marked read can be undone, and is then left alone', () async {
      await read(longWay, 4);
      screen.atEnd = true;
      await wait(5);

      await reader.undo();

      expect((await kept(longWay)).lastChapter, 3);
      final line = reader.line! as UndoneLine;
      expect(line.chapter, 3);
      expect(line.of, 7);

      // Neither read again nor given a place, until it is opened again.
      screen.through = 0.5;
      await wait(10);
      reader.leaving();
      await pumpEventQueue();
      expect((await kept(longWay)).lastChapter, 3);
      expect((await kept(longWay)).place, isNull);
      expect(reader.line, isA<UndoneLine>());
    });

    test('the last one of a complete fic finishes it', () async {
      await api!.hoard(idOf(studyInRain));
      await api!.progress(idOf(studyInRain), chapter: 19);
      await read(studyInRain, 20);
      screen.atEnd = true;

      await wait(5);

      expect((await kept(studyInRain)).status, Shelf.finished);
      expect((reader.line! as MarkedLine).of, 20);
    });

    test('a whole fic on one page is all read at its end, and no place is '
        'kept in it', () async {
      await read(longWay, 7, whole: true);
      screen.through = 0.4;
      await wait(5);
      expect((await kept(longWay)).place, isNull);

      screen.atEnd = true;
      await wait(4);

      expect((await kept(longWay)).lastChapter, 7);
    });
  });

  group('a chapter of a fic outside the hoard', () {
    test('says so, and keeps nothing', () async {
      await read(studyInRain, 3);
      screen.atEnd = true;

      await wait(6);

      expect(reader.line, isA<NotHoardedLine>());
      expect(reader.entry, isNull);
      expect(await api!.lookup([idOf(studyInRain)]), isEmpty);
    });

    test('is hoarded as being read, up to the chapter before', () async {
      await read(studyInRain, 3);

      await reader.hoardIt();

      final entry = await kept(studyInRain);
      expect(entry.status, Shelf.reading);
      expect(entry.lastChapter, 2);
      expect((reader.line! as HoardedLine).entry.lastChapter, 2);
    });

    test('hoarded on its first chapter has nothing read', () async {
      await read(studyInRain, 1);

      await reader.hoardIt();

      expect((await kept(studyInRain)).lastChapter, 0);
      expect((await kept(studyInRain)).status, Shelf.reading);
    });

    test(
      'hoarded at its end is read four seconds after that, not at once',
      () async {
        await read(studyInRain, 3);
        reader.laidOut();
        screen.atEnd = true;
        await wait(20);

        await reader.hoardIt();
        await wait(3);
        expect((await kept(studyInRain)).lastChapter, 2);

        await wait(1);
        expect((await kept(studyInRain)).lastChapter, 3);
      },
    );

    test('a fic the server has never heard of is hoarded with what its page '
        'says', () async {
      final fresh = fic(id: '31337', title: 'Fresh Ink', chapters: 2);
      await read(fresh, 1);

      await reader.hoardIt();

      expect((await kept(fresh)).work.title, 'Fresh Ink');
    });
  });

  group('a fic taken out of the hoard while it is read', () {
    test('leaves the hoard, and the line says it is not hoarded', () async {
      await read(longWay, 4);

      await reader.unhoard();

      expect(await api!.lookup([idOf(longWay)]), isEmpty);
      expect(reader.line, isA<NotHoardedLine>());
      expect(reader.entry, isNull);
      expect(reader.busy, isFalse);
      // The chapter is still there to read.
      expect(reader.chapter?.here, 4);
    });

    test('has nothing kept of it after that: not the chapter read to its '
        'end, not the place in it', () async {
      await read(longWay, 4);
      reader.laidOut();
      await reader.unhoard();

      screen
        ..through = 0.5
        ..atEnd = true;
      await wait(20);

      expect(await api!.lookup([idOf(longWay)]), isEmpty);
      expect(reader.line, isA<NotHoardedLine>());
    });

    test('can be hoarded again, from the chapter before this one', () async {
      await read(longWay, 4);
      await reader.unhoard();

      await reader.hoardIt();

      expect((await kept(longWay)).lastChapter, 3);
      expect((reader.line! as HoardedLine).entry.lastChapter, 3);
    });

    test('after a chapter was marked read, there is no marking left to '
        'undo', () async {
      await read(longWay, 4);
      reader.laidOut();
      screen.atEnd = true;
      await wait(5);
      expect(reader.line, isA<MarkedLine>());

      await reader.unhoard();
      await reader.undo();

      expect(await api!.lookup([idOf(longWay)]), isEmpty);
      expect(reader.line, isA<NotHoardedLine>());
    });

    test('that the server could not be asked to take out stays hoarded, '
        'and the line says what went wrong', () async {
      await read(longWay, 4);
      server.unreachable = true;

      await reader.unhoard();

      expect(reader.line, isA<FailedLine>());
      expect(reader.entry, isNotNull);
      server.unreachable = false;
      expect((await kept(longWay)).lastChapter, 3);
    });

    test('is nothing to do for a fic that is not hoarded', () async {
      await read(studyInRain, 3);
      final before = changes;

      await reader.unhoard();

      expect(reader.line, isA<NotHoardedLine>());
      expect(changes, before);
    });
  });

  group('the place inside a chapter', () {
    test(
      'is told to the server once the page has rested two seconds',
      () async {
        await read(longWay, 4);
        await wait(1);

        screen.through = 0.3;
        await wait(1);
        screen.through = 0.4237;
        await wait(1);
        expect((await kept(longWay)).place, isNull);
        await wait(1);
        expect((await kept(longWay)).place, isNull);

        await wait(1);

        final place = (await kept(longWay)).place!;
        expect(place.chapter, 4);
        expect(place.fraction, 0.424);
        expect((await kept(longWay)).lastChapter, 3);
      },
    );

    test('is not told again while it has barely changed', () async {
      await read(longWay, 4);
      await wait(1);
      screen.through = 0.4;
      await wait(4);
      final at = (await kept(longWay)).place!.at;

      server.now = server.now.add(const Duration(minutes: 1));
      screen.through = 0.405;
      await wait(5);

      expect((await kept(longWay)).place!.at, at);
      expect((await kept(longWay)).place!.fraction, 0.4);
    });

    test('is where the chapter opens next time, and the line offers its '
        'start', () async {
      await api!.keepPlace(idOf(longWay), chapter: 4, fraction: 0.425);

      await read(longWay, 4);
      await wait(1);

      expect(screen.went, [0.425]);
      final line = reader.line! as BackWhereLine;
      expect(line.percent, 43);
      expect(line.chapter, 4);

      await reader.startAgain();

      expect(screen.went, [0.425, 0]);
      expect(reader.line, isA<HoardedLine>());
    });

    test('is not gone back to when the reader has already moved', () async {
      await api!.keepPlace(idOf(longWay), chapter: 4, fraction: 0.425);
      await read(longWay, 4);
      screen.through = 0.1;

      await wait(1);

      expect(screen.went, isEmpty);
      expect(reader.line, isA<HoardedLine>());
    });

    test('kept for another chapter is not this chapter’s', () async {
      await api!.keepPlace(idOf(longWay), chapter: 5, fraction: 0.5);

      await read(longWay, 4);
      await wait(2);

      expect(screen.went, isEmpty);
    });

    test('is told at once when the reader leaves', () async {
      await read(longWay, 4);
      await wait(1);
      screen.through = 0.25;

      reader.leaving();
      await pumpEventQueue();

      expect((await kept(longWay)).place?.fraction, 0.25);
    });

    test('that could not be told is told at the next rest, and the reader '
        'is not bothered with it', () async {
      await read(longWay, 4);
      await wait(1);
      screen.through = 0.4;
      server.unreachable = true;
      await wait(4);
      expect(reader.line, isA<HoardedLine>());

      server.unreachable = false;
      await wait(1);

      expect((await kept(longWay)).place?.fraction, 0.4);
      expect(reader.line, isA<HoardedLine>());
    });

    test('is not kept in a chapter already read, nor once it is marked '
        'read', () async {
      await read(longWay, 2);
      await wait(1);
      screen.through = 0.5;
      await wait(4);
      reader.leaving();
      await pumpEventQueue();
      expect((await kept(longWay)).place, isNull);

      await read(longWay, 4);
      screen.atEnd = true;
      await wait(5);
      screen.through = 0.5;
      await wait(4);
      reader.leaving();
      await pumpEventQueue();
      expect((await kept(longWay)).place, isNull);
    });
  });

  group('the two views', () {
    test('the site’s own page shows where the reader would rather have '
        'it, and the chapter is read and kept from there', () async {
      settings.prefersReaderView = false;
      await read(longWay, 4);

      expect(reader.showsChapter, isFalse);
      expect(reader.canSwitch, isTrue);
      // What the drawn chapter says counts for nothing while it is hidden.
      screen.atEnd = true;
      await wait(6);
      expect((await kept(longWay)).lastChapter, 3);

      site.scroll(through: 0.6);
      await wait(4);
      expect((await kept(longWay)).place?.fraction, 0.6);

      site.scroll(through: 1, atEnd: true);
      await wait(1);
      expect((await kept(longWay)).lastChapter, 4);
    });

    test('switching keeps the choice for next time, and the reader’s '
        'place', () async {
      await read(longWay, 4);
      await wait(1);
      screen.through = 0.5;

      await reader.switchView();

      expect(reader.showsChapter, isFalse);
      expect(site.wentTo, 0.5);
      await settings.kept;
      expect((await ReaderSettings.load(store)).prefersReaderView, isFalse);

      site.scroll(through: 0.7);
      await reader.look();
      await reader.switchView();

      expect(reader.showsChapter, isTrue);
      expect(screen.went, [0.7]);
      await settings.kept;
      expect((await ReaderSettings.load(store)).prefersReaderView, isTrue);
    });

    test('a whole fic on one page: the site’s page looked at and left, '
        'the chapter drawn is where it was left', () async {
      await read(longWay, 7, whole: true);
      await wait(1);
      screen.through = 0.62;

      await reader.switchView();
      expect(reader.showsChapter, isFalse);
      // (The site's page is left where it is: it cannot be put where
      // the drawn one was.)
      expect(site.wentTo, isNull);
      // The drawn chapter goes from the screen, and comes back new.
      screen.through = 0;

      await reader.switchView();

      expect(reader.showsChapter, isTrue);
      expect(screen.went, [0.62]);
    });

    test('a kept place is gone back to in the site’s page too', () async {
      settings.prefersReaderView = false;
      await api!.keepPlace(idOf(longWay), chapter: 4, fraction: 0.3);

      await read(longWay, 4);
      await wait(1);

      expect(site.wentTo, 0.3);
      expect(screen.went, isEmpty);
      expect(reader.line, isA<BackWhereLine>());
    });

    test('a page with no chapter to be read out of it is shown as its '
        'site has it, and the choice of view is left alone', () async {
      await read(longWay, 4, chapter: false);

      expect(reader.showsChapter, isFalse);
      expect(reader.canSwitch, isFalse);
      expect(settings.prefersReaderView, isTrue);
      expect(reader.line, isA<HoardedLine>());

      site.scroll(through: 1, atEnd: true);
      await wait(4);
      expect((await kept(longWay)).lastChapter, 4);
    });

    test('a page that is no chapter, come to from a chapter, is shown as its '
        'site has it after two looks, and the next chapter is back in the '
        'reader view', () async {
      await read(longWay, 4);
      // (A link in the chapter, to somewhere else on the site.)
      await reader.follow(_front);
      expect(reader.showsChapter, isTrue);

      await wait(1);
      expect(reader.showsChapter, isTrue);
      await wait(1);

      expect(reader.showsChapter, isFalse);
      expect(reader.canSwitch, isFalse);
      expect(reader.line, isNull);
      expect(settings.prefersReaderView, isTrue);

      await read(longWay, 4);
      expect(reader.showsChapter, isTrue);
    });

    test('a page that is no fic’s, opened by itself (a site’s search), is '
        'shown as its site has it from the start, however slow it is, and '
        'the choice of view is left alone', () async {
      site.slow = true;
      await reader.open(_search);

      expect(reader.showsChapter, isFalse);
      expect(reader.canSwitch, isFalse);
      expect(settings.prefersReaderView, isTrue);

      // Nothing is said of waiting: the page itself shows how far it is.
      await wait(20);
      expect(reader.showsChapter, isFalse);
      expect(reader.line, isNull);

      // A fic opened from there is back in the reader view.
      site.slow = false;
      await read(longWay, 4);
      expect(reader.showsChapter, isTrue);
    });

    test('a chapter still loading is waited for, and after eight seconds '
        'the reader is told it is, once, until it comes', () async {
      final at = ao3Chapter(longWay, 4);
      site
        ..put(at, storyPage(longWay, here: 4), chapter: chapterOf(longWay, 4))
        ..slow = true
        ..blank = true;
      await reader.open(at);

      await wait(7);
      expect(reader.showsChapter, isTrue);
      expect(reader.line, isNull);

      await wait(1);
      expect(reader.line, isA<SlowLine>());
      expect(reader.showsChapter, isTrue);
      final told = changes;
      await wait(30);
      expect(reader.line, isA<SlowLine>());
      expect(changes, told);

      // It comes: nothing is waited for, and the chapter is read.
      site
        ..blank = false
        ..finish();
      expect(reader.line, isNull);
      await wait(1);
      expect(reader.showsChapter, isTrue);
      expect(reader.chapter, isNotNull);
      expect(reader.line, isA<HoardedLine>());
    });

    test('a page that is no chapter and still loading is waited for too, '
        'and shown as its site has it once it has come', () async {
      await read(longWay, 4);
      site.slow = true;
      await reader.follow(_front);

      await wait(5);
      expect(reader.showsChapter, isTrue);
      await wait(3);
      expect(reader.line, isA<SlowLine>());

      site.finish();
      await wait(2);
      expect(reader.showsChapter, isFalse);
      expect(reader.line, isNull);
    });

    test('a fic’s address that shows something else first says the site '
        'is asking for something', () async {
      final at = ao3Chapter(longWay, 4);
      site.put(at, const OtherPage(ofFic: true));
      await reader.open(at);

      await wait(2);

      expect(reader.showsChapter, isFalse);
      expect(reader.line, isA<SiteAsksLine>());

      // Answered: the same address is now the chapter.
      site.put(at, storyPage(longWay, here: 4), chapter: chapterOf(longWay, 4));
      await reader.open(at);
      await wait(1);

      expect(reader.showsChapter, isTrue);
      expect(reader.line, isA<HoardedLine>());
    });

    test('a fic’s address the site would not give, saying it is asked '
        'too often: the site’s own page is shown, which says so, with '
        'nothing said over it (the site is not asking the reader for '
        'anything)', () async {
      final at = ao3Chapter(longWay, 4);
      site.put(at, const TooOften());
      await reader.open(at);

      await wait(2);

      expect(reader.showsChapter, isFalse);
      expect(reader.line, isNull);

      // Later, the same address is the chapter.
      site.put(at, storyPage(longWay, here: 4), chapter: chapterOf(longWay, 4));
      await reader.open(at);
      await wait(1);

      expect(reader.showsChapter, isTrue);
      expect(reader.line, isA<HoardedLine>());
    });

    test('a page that cannot be looked at yet changes nothing', () async {
      site.blank = true;
      await reader.open(ao3Chapter(longWay, 4));

      await wait(5);

      expect(reader.showsChapter, isTrue);
      expect(reader.line, isNull);
    });
  });

  group('a chapter list that names the chapter meant', () {
    final list = Uri.parse(
      'https://archiveofourown.org/works/1234567/navigate#chapter-4',
    );

    test('sends the reader on to it, and is not something to go back '
        'to', () async {
      final chapter = ao3Chapter(longWay, 4);
      site
        ..put(list, OtherPage(forward: chapter))
        ..put(
          chapter,
          storyPage(longWay, here: 4),
          chapter: chapterOf(longWay, 4),
        );
      await reader.open(_front);
      await reader.open(list);

      await wait(2);

      expect(site.history, [_front, chapter]);
      expect(reader.showsChapter, isTrue);
      expect(reader.chapter?.here, 4);
    });

    test('is waited on for eight seconds before the site’s page is '
        'shown instead', () async {
      final chapter = ao3Chapter(longWay, 4);
      site
        ..put(list, OtherPage(forward: chapter))
        ..put(chapter, const OtherPage(ofFic: true));
      await reader.open(list);

      await wait(8);
      expect(reader.showsChapter, isTrue);

      await wait(3);
      expect(reader.showsChapter, isFalse);
    });

    test('never sends the reader anywhere but a chapter of that fic', () async {
      for (final elsewhere in [
        'https://archiveofourown.org/works/777/chapters/40',
        'https://archiveofourown.org/users/someone',
        'https://example.org/works/1234567/chapters/40',
      ]) {
        site.put(list, OtherPage(forward: Uri.parse(elsewhere)));
        await reader.open(list);

        await wait(2);

        expect(site.showing, list, reason: elsewhere);
      }
    });
  });

  group('who is not signed in', () {
    setUp(() => api = null);

    test('is told so on a fic’s page that cannot be told which fic it '
        'is, too', () async {
      final at = ao3Chapter(longWay, 4);
      site.put(
        at,
        const StoryPage(
          fic: null,
          meta: {},
          here: 1,
          whole: false,
          atEnd: false,
          through: 0,
        ),
        chapter: chapterOf(longWay, 4),
      );
      await reader.open(at);
      await wait(2);

      expect(reader.chapter, isNotNull);
      expect(reader.line, isA<SignInLine>());
    });

    test('still reads, and is told nothing is kept', () async {
      await read(longWay, 4);
      screen.atEnd = true;

      await wait(6);

      expect(reader.chapter, isNotNull);
      expect(reader.line, isA<SignInLine>());
      api = server.client(token: await store.read(StoreKey.token));
      expect((await kept(longWay)).lastChapter, 3);
    });

    test('is asked about once they have signed in', () async {
      await read(longWay, 4);

      api = server.client(token: await store.read(StoreKey.token));
      await wait(1);

      expect(reader.line, isA<HoardedLine>());
    });
  });

  group('when the server', () {
    test('no longer knows the sign-in, the app is told and the line says '
        'to sign in', () async {
      api = server.client(token: 'not-a-sign-in');

      await read(longWay, 4);

      expect(signedOut, 1);
      expect(reader.line, isA<SignInLine>());
    });

    test('cannot be reached, the line says so, and asks again when '
        'told to', () async {
      server.unreachable = true;
      await read(longWay, 4);

      expect((reader.line! as FailedLine).failure, isA<Unreachable>());
      expect(reader.busy, isFalse);
      expect(reader.chapter, isNotNull);
      await wait(3);
      expect(reader.line, isA<FailedLine>());

      server.unreachable = false;
      reader.tryAgain();
      expect(reader.line, isA<LookingLine>());
      await wait(1);

      expect(reader.line, isA<HoardedLine>());
    });

    test('cannot be reached to mark a chapter, it is marked on trying '
        'again', () async {
      await read(longWay, 4);
      server.unreachable = true;
      screen.atEnd = true;
      await wait(5);
      expect(reader.line, isA<FailedLine>());

      server.unreachable = false;
      reader.tryAgain();
      await wait(2);

      expect((await kept(longWay)).lastChapter, 4);
      expect(reader.line, isA<MarkedLine>());
    });

    test('answers about a page the reader has left, the answer is '
        'dropped', () async {
      final at = ao3Chapter(longWay, 4);
      site.put(at, storyPage(longWay, here: 4), chapter: chapterOf(longWay, 4));
      await reader.open(at);
      server.holding = Completer();
      final looking = reader.look();
      await pumpEventQueue();

      await reader.open(_front);
      server.holding!.complete();
      server.holding = null;
      await looking;

      expect(reader.line, isNull);
      expect(reader.entry, isNull);
      expect(reader.busy, isFalse);
    });
  });

  group('a page that lies', () {
    test('about which fic it is shows its chapter, and nothing is kept '
        'or asked', () async {
      final at = ao3Chapter(longWay, 4);
      // What the reading of a page makes of one whose words and address
      // disagree: a story of no fic.
      site.put(
        at,
        const StoryPage(
          fic: null,
          meta: {},
          here: 1,
          whole: false,
          atEnd: true,
          through: 0.5,
        ),
        chapter: chapterOf(longWay, 4),
      );
      await reader.open(at);
      final before = await kept(longWay);

      await wait(8);

      expect(reader.chapter, isNotNull);
      expect(reader.line, isNull);
      expect(await kept(longWay), before);
    });

    test('cannot send the reader to a browser: only a touch can', () async {
      await read(longWay, 4);

      site.leaveFor(Uri.parse('https://example.org/win-a-prize'));
      expect(outside, isEmpty);

      reader.touched();
      site.leaveFor(Uri.parse('https://example.org/the-writers-blog'));
      expect(outside, [Uri.parse('https://example.org/the-writers-blog')]);
    });

    test('where the device says whether a link was pressed, that is what '
        'counts: a touch just before lets nothing out, and a pressed link '
        'needs none', () async {
      await read(longWay, 4);

      reader.touched();
      site.leaveFor(
        Uri.parse('https://example.org/win-a-prize'),
        pressed: false,
      );
      expect(outside, isEmpty);

      server.now = server.now.add(const Duration(minutes: 1));
      site
        ..leaveFor(Uri.parse('https://example.org/blog'), pressed: true)
        ..leaveFor(Uri.parse('https://example.org/more'), pressed: true)
        ..leaveFor(
          Uri.parse('intent://scan/#Intent;scheme=zxing;end'),
          pressed: true,
        );
      expect(outside, [
        Uri.parse('https://example.org/blog'),
        Uri.parse('https://example.org/more'),
      ]);
    });

    test('says when the page is gone for good, once', () async {
      await read(longWay, 4);
      var said = 0;
      reader.addListener(() => said++);
      expect(reader.died, isFalse);

      site
        ..die()
        ..die();

      expect(reader.died, isTrue);
      expect(said, 1);
    });

    test('a touch is good for one outside link, for six seconds, and '
        'never for an app link', () async {
      await read(longWay, 4);
      reader.touched();
      site
        ..leaveFor(Uri.parse('mailto:writer@example.org'))
        ..leaveFor(Uri.parse('https://example.org/second'));
      expect(outside, [Uri.parse('mailto:writer@example.org')]);

      reader.touched();
      server.now = server.now.add(const Duration(seconds: 7));
      site.leaveFor(Uri.parse('https://example.org/late'));
      reader.touched();
      site.leaveFor(Uri.parse('intent://scan/#Intent;scheme=zxing;end'));

      expect(outside, hasLength(1));
    });
  });

  group('links in the chapter', () {
    test('to the fic’s site open in the reader', () async {
      await read(longWay, 4);
      final link = Uri.parse('https://archiveofourown.org/works/777');

      await reader.follow(link);

      expect(site.showing, link);
      expect(outside, isEmpty);
    });

    test('to anywhere else open outside the app, and nothing that is '
        'not a web page opens at all', () async {
      await read(longWay, 4);
      final at = site.showing;

      await reader.follow(Uri.parse('https://example.org/art'));
      await reader.follow(Uri.parse('fichoard://chapter/next'));
      await reader.follow(Uri.parse('http://archiveofourown.org/works/1'));

      expect(site.showing, at);
      expect(outside, [
        Uri.parse('https://example.org/art'),
        Uri.parse('http://archiveofourown.org/works/1'),
      ]);
    });

    test('the next and the previous chapter open in the reader', () async {
      await read(longWay, 4);

      await reader.next();
      expect(site.showing, ao3Chapter(longWay, 5));

      await read(longWay, 4);
      await reader.previous();
      expect(site.showing, ao3Chapter(longWay, 3));
    });

    test('going back goes back a page, until there is none', () async {
      await reader.open(_front);
      await read(longWay, 4);

      expect(await reader.back(), isTrue);
      expect(site.showing, _front);
      expect(await reader.back(), isFalse);
    });

    test('only a fic site’s page is ever opened', () async {
      await reader.open(Uri.parse('https://example.org/works/1'));
      await reader.open(Uri.parse('http://archiveofourown.org/works/1'));

      expect(site.history, isEmpty);
    });
  });

  group('a list of fics', () {
    final listed = [longWay, studyInRain, oldRoads, elsewhere, barricadeDays];
    final second = Uri.parse(
      'https://archiveofourown.org/works/search?page=2&q=rain',
    );

    Future<void> list({List<Map<String, dynamic>>? fics, Uri? next}) async {
      site.put(
        _search,
        ListingPage(
          site: 'ao3',
          fics: [for (final fic in fics ?? listed) Listed(idOf(fic), fic)],
          next: next,
        ),
      );
      await reader.open(_search);
      await wait(1);
    }

    test('with no fic on it has no line, and nothing is asked about it '
        'until it has one', () async {
      await list(fics: []);
      await wait(2);

      expect(reader.showsChapter, isFalse);
      expect(reader.line, isNull);

      // (A page can fill in after it has loaded.)
      site.put(
        _search,
        ListingPage(site: 'ao3', fics: [Listed(idOf(longWay), longWay)]),
      );
      await wait(2);

      final line = reader.line! as ListingLine;
      expect(line.fics, 1);
      expect(line.hoarded, 1);
    });

    test('is shown as its site has it, with what is hoarded drawn beside '
        'each fic', () async {
      await list(next: second);
      await wait(1);

      expect(reader.showsChapter, isFalse);
      expect(reader.canSwitch, isFalse);
      final line = reader.line! as ListingLine;
      expect(line.hoarded, 2);
      expect(line.fics, 5);
      expect(line.next, isTrue);
      expect(reader.unhoarded, 3);
      expect(site.marks!.keys, {'1234567', oldRoads['siteWorkId']});
      expect(site.marks!['1234567']!.toJson(), {
        'status': 'reading',
        'lastChapter': 3,
        'chaptersPosted': 7,
        'newChapters': 2,
      });
    });

    test('teaches the catalogue every fic on it', () async {
      final fresh = fic(id: '31337', title: 'Fresh Ink', chapters: 2);

      await list(fics: [fresh]);

      final found = await api!.hoard(idOf(fresh));
      expect(found.work.title, 'Fresh Ink');
    });

    test('of hundreds is asked about in pieces the server takes', () async {
      await list(
        fics: [
          longWay,
          for (var at = 0; at < 449; at++)
            fic(id: '${50000 + at}', title: 'Fic $at'),
        ],
      );

      final line = reader.line! as ListingLine;
      expect(line.fics, 450);
      expect(line.hoarded, 1);
    });

    test('“+ Hoard” pressed in the page hoards that fic on To read, and '
        'leaves one already hoarded as it is', () async {
      await list();

      reader.touched();
      site.want([studyInRain['siteWorkId'] as String, '1234567']);
      await wait(1);

      expect((await kept(studyInRain)).status, Shelf.toRead);
      expect((await kept(longWay)).status, Shelf.reading);
      expect((await kept(longWay)).lastChapter, 3);
      expect(site.marks!.keys, contains(studyInRain['siteWorkId']));
      expect((reader.line! as ListingLine).hoarded, 3);
    });

    test('a page saying “+ Hoard” was pressed, with no touch, hoards '
        'nothing, and its buttons are drawn afresh', () async {
      await list();
      final drawn = site.drawn;

      site.want([studyInRain['siteWorkId'] as String]);
      await wait(1);

      expect(await api!.lookup([idOf(studyInRain)]), isEmpty);
      expect(site.drawn, drawn + 1);
    });

    test('no more than three are hoarded from the page at a look', () async {
      final many = [
        for (var at = 0; at < 5; at++) fic(id: '${60000 + at}', title: 'F$at'),
      ];
      await list(fics: many);

      reader.touched();
      site.want([for (final fic in many) fic['siteWorkId'] as String]);
      await wait(1);

      expect(await api!.lookup(many.map(idOf).toList()), hasLength(3));
    });

    test('is hoarded whole on the shelf chosen: the fics not hoarded '
        'yet, and those only', () async {
      await list();

      await reader.hoardAll(Shelf.waiting);

      expect((await kept(studyInRain)).status, Shelf.waiting);
      expect((await kept(elsewhere)).status, Shelf.waiting);
      expect((await kept(barricadeDays)).status, Shelf.waiting);
      expect((await kept(longWay)).status, Shelf.reading);
      final line = reader.line! as ListingLine;
      expect(line.hoarded, 5);
      expect(reader.unhoarded, 0);
      expect(site.marks, hasLength(5));
    });

    test('goes on to its next page', () async {
      await list(next: second);

      await reader.nextPage();

      expect(site.showing, second);
    });

    test('with nobody signed in says nothing is kept', () async {
      api = null;

      await list();

      expect(reader.line, isA<SignInLine>());
      expect(site.marks, isNull);
    });

    test('says so when the server cannot be reached, and is asked about '
        'again on trying again', () async {
      server.unreachable = true;
      await list();
      expect(reader.line, isA<FailedLine>());

      server.unreachable = false;
      reader.tryAgain();
      await wait(1);

      expect((reader.line! as ListingLine).hoarded, 2);
    });
  });

  test('nothing is said to a screen that has gone', () async {
    final at = ao3Chapter(longWay, 4);
    site.put(at, storyPage(longWay, here: 4), chapter: chapterOf(longWay, 4));
    final gone = Reader(
      site: site,
      screen: screen,
      settings: settings,
      fics: () => api,
      catalogue: () => api,
      openOutside: (address) async {},
      now: () => server.now,
    );
    await gone.open(at);
    server.holding = Completer();
    final looking = gone.look();
    await pumpEventQueue();

    gone.dispose();
    server.holding!.complete();
    server.holding = null;

    await looking;
    await gone.look();
    expect(site.events, isNull);
  });

  test('the look of the text and the choice of view are kept on the '
      'device', () async {
    settings.look = settings.look.but(size: 22);
    settings.prefersReaderView = false;
    await settings.kept;

    final again = await ReaderSettings.load(store);

    expect(again.look.size, 22);
    expect(again.prefersReaderView, isFalse);
    expect((await ReaderSettings.load(MemoryStore())).look.size, 18);
    expect(
      (await ReaderSettings.load(
        MemoryStore({StoreKey.readerLook: 'not json'}),
      )).prefersReaderView,
      isTrue,
    );
  });

  test('a setting the device would not keep is that one not kept, and no '
      'more: it holds while the app is open, and the next is kept', () async {
    final refusing = _Refusing();
    final mine = await ReaderSettings.load(refusing);

    refusing.full = true;
    mine.look = mine.look.but(size: 22);
    await mine.kept;
    refusing.full = false;
    mine.prefersReaderView = false;
    await mine.kept;

    expect(mine.look.size, 22);
    final again = await ReaderSettings.load(refusing);
    expect(again.look.size, 18);
    expect(again.prefersReaderView, isFalse);
  });

  // (For a screen reader, which reads a chapter out in the voice of the
  // language it is told the chapter is in.)
  group('the language a fic is written in', () {
    test('is not known before a fic is on the page', () {
      expect(reader.language, isNull);
    });

    test('is what its page says it is, as the site names it', () async {
      await read({
        ...fic(id: '9001', title: 'Письма из ниоткуда'),
        'language': 'Русский',
      }, 2);

      expect(reader.language, 'Русский');
    });

    test('is what the hoard holds of the fic, where its page does not '
        'say', () async {
      final letters = fic(id: '9002', title: 'Cartas desde ninguna parte');
      await api!.hoard(
        idOf(letters),
        meta: {...letters, 'language': 'Español'},
      );

      await read(letters, 2);

      expect(reader.language, 'Español');
    });

    test('is not known where neither says: nothing is guessed', () async {
      await read(fic(id: '9003', title: 'Unsaid'), 2);

      expect(reader.language, isNull);
    });
  });
}

/// A device that keeps nothing while it is [full].
class _Refusing extends MemoryStore {
  bool full = false;

  @override
  Future<void> write(StoreKey key, String? value) async {
    if (full) throw Exception('no room');
    await super.write(key, value);
  }
}
