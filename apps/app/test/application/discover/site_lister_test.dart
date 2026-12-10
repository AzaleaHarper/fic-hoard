// Reading a site's search out of sight: a list is what it lists; a page
// that goes on by itself (a site checking first) is waited for; one that
// stays is the answer; a page that never loads, a window that dies, and a
// read overtaken by another are no answer.

import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/application/offline/chapter_fetcher.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';

final Uri _search = siteListing('ao3', 'lantern');
final Uri _checked = Uri.parse('https://archiveofourown.org/works/search?ok=1');

void main() {
  late List<FakeSite> windows;
  late HiddenSiteLister lister;

  setUp(() {
    windows = [];
    // (Each window made is kept, to be looked at.)
    lister = HiddenSiteLister(
      () {
        final window = FakeSite()
          ..pages.addAll(_pages)
          ..goesOn.addAll(_goesOn);
        windows.add(window);
        return window;
      },
      // (By the clock, on purpose: a page that does NOT finish is given up
      // on after `within`, which only time can show.)
      within: const Duration(milliseconds: 400),
      settle: const Duration(milliseconds: 60),
    );
    _pages.clear();
    _goesOn.clear();
  });

  test('a list is what it lists', () async {
    _pages[_search] = listingOf([longWay]);

    final seen = await lister.read(_search);

    expect(seen, isA<ListingPage>());
    expect((seen! as ListingPage).fics.single.fic, idOf(longWay));
    expect(windows.single.history, [_search]);
  });

  test('a page that is not a list is waited on a moment, and is the answer '
      'when it stays', () async {
    final seen = await lister.read(_search);
    expect(seen, isA<OtherPage>());
  });

  test('a page the site would not give, saying it is asked too often, is '
      'the answer', () async {
    _pages[_search] = const TooOften();

    expect(await lister.read(_search), isA<TooOften>());
  });

  test('a page that goes on by itself to the list is read there', () async {
    _pages[_checked] = listingOf([longWay]);
    _goesOn[_search] = _checked;

    final seen = await lister.read(_search);

    expect(seen, isA<ListingPage>());
    expect(windows.single.history, [_search, _checked]);
  });

  test('a page that never loads is no answer', () async {
    _pages[_search] = listingOf([longWay]);
    final read = lister.read(_search);
    windows.single.slow = true;
    // (Too late for the first: made slow before the next.)
    expect(await read, isA<ListingPage>());

    expect(await lister.read(_search), isNull);
  });

  test('one window for each site, kept; one that dies is made again', () async {
    _pages[_search] = listingOf([longWay]);
    await lister.read(_search);
    await lister.read(siteListing('ffn', 'lantern'));
    await lister.read(_search);
    expect(windows, hasLength(2));

    windows.first.die();
    expect(await lister.read(_search), isA<ListingPage>());
    expect(windows, hasLength(3));
  });

  test(
    'a window that dies while its page loads is no answer, at once',
    () async {
      // (Given an hour: only the window's death can end this read in time.)
      final patient = HiddenSiteLister(
        () {
          final window = FakeSite()
            ..pages.addAll(_pages)
            ..goesOn.addAll(_goesOn);
          windows.add(window);
          return window;
        },
        within: const Duration(hours: 1),
        settle: const Duration(milliseconds: 60),
      );
      _pages[_search] = listingOf([longWay]);
      await patient.read(_search);
      final window = windows.single..slow = true;
      final read = patient.read(_search);
      // Its page asked for: the read is waiting on it.
      while (window.history.length < 2) {
        await Future<void>.delayed(Duration.zero);
      }

      window.die();

      expect(await read.timeout(const Duration(seconds: 5)), isNull);
    },
  );

  test('a read overtaken by another of the same site is no answer', () async {
    _pages[_search] = listingOf([longWay]);
    final first = lister.read(_search);
    final again = lister.read(_search);

    expect(await first, isNull);
    expect(await again, isA<ListingPage>());
  });

  test('only a fic site is read', () async {
    expect(await lister.read(Uri.parse('https://example.org/search')), isNull);
    expect(windows, isEmpty);
  });

  test('a page that never answers what it is asked is no answer, in its '
      'time; and the next search is read in a window made anew', () async {
    _pages[_search] = listingOf([longWay]);
    for (final asked in ['open', 'look']) {
      await lister.read(_search); // (A window to hang.)
      final made = windows.length;
      windows.last.hangs.add(asked);
      final clock = Stopwatch()..start();

      expect(await lister.read(_search), isNull, reason: asked);
      expect(clock.elapsed, lessThan(const Duration(seconds: 2)));

      final next = await lister.read(_search);
      expect(next, isA<ListingPage>(), reason: asked);
      expect(windows.length, made + 1, reason: asked);
    }
  });

  group('with the pages asked of a site out of sight kept apart', () {
    late DateTime clock;
    late List<Duration> paused;
    late SitePacer pacer;
    late HiddenSiteLister paced;

    setUp(() {
      clock = DateTime.utc(2026, 12, 9, 12);
      paused = [];
      pacer = SitePacer(
        now: () => clock,
        pause: (gap) async {
          paused.add(gap);
          clock = clock.add(gap);
        },
      );
      paced = HiddenSiteLister(
        () {
          final window = FakeSite()..pages.addAll(_pages);
          windows.add(window);
          return window;
        },
        pacer: pacer,
        within: const Duration(milliseconds: 400),
        settle: const Duration(milliseconds: 60),
      );
      _pages[_search] = listingOf([longWay]);
      _pages[_checked] = listingOf([studyInRain]);
    });

    test('a second list of the same site waits a second after the first '
        'was asked for; another site’s waits for nothing', () async {
      await paced.read(_search);
      expect(paused, isEmpty);

      await paced.read(siteListing('ffn', 'lantern'));
      expect(paused, isEmpty);

      expect(await paced.read(_checked), isA<ListingPage>());
      expect(paused, [const Duration(seconds: 1)]);
    });

    test('a read overtaken while it waits its turn is not asked for at '
        'all', () async {
      await paced.read(_search);
      windows.single.history.clear();

      final first = paced.read(_search);
      final second = paced.read(_checked);

      expect(await first, isNull);
      expect(await second, isA<ListingPage>());
      expect(windows.single.history, [_checked]);
    });

    test('a chapter read for a download waits for a list Browse has just '
        'asked the same site for, and the other way round', () async {
      final at = ao3Chapter(longWay, 2);
      final site = FakeSite()
        ..put(at, storyPage(longWay, here: 2), chapter: chapterOf(longWay, 2));
      final fetcher = HiddenChapterFetcher(
        () => site,
        pacer: pacer,
        within: const Duration(milliseconds: 300),
        settle: const Duration(milliseconds: 50),
      );

      await paced.read(_search);
      expect(await fetcher.fetch(at), isA<FetchedChapter>());
      expect(paused, [const Duration(seconds: 3)]);

      paused.clear();
      await paced.read(_checked);
      expect(paused, [const Duration(seconds: 1)]);
    });

    group('a site that says it is being asked too often', () {
      const fiveMinutes = Duration(minutes: 5);
      final at = ao3Chapter(longWay, 2);
      late FakeSite site;
      late HiddenChapterFetcher fetcher;

      setUp(() {
        site = FakeSite();
        fetcher = HiddenChapterFetcher(
          () => site,
          pacer: pacer,
          within: const Duration(milliseconds: 300),
          settle: const Duration(milliseconds: 50),
        );
      });

      test('to a download: it is left alone for five minutes by Browse '
          'too, each saying why and neither asking it; then both ask '
          'again', () async {
        site.put(at, const TooOften());

        final told = await fetcher.fetch(at);

        final until = clock.add(fiveMinutes);
        expect((told! as LeftAlone).until, until);

        // Neither asks it meanwhile, nor waits to.
        site.history.clear();
        clock = until.subtract(const Duration(seconds: 1));
        expect(await paced.read(_search), isA<TooOften>());
        expect(windows, isEmpty, reason: 'Browse opened no page');
        expect(((await fetcher.fetch(at))! as LeftAlone).until, until);
        expect(site.history, isEmpty);
        expect(paused, isEmpty);
        expect(pacer.leftAloneUntil('ao3'), until, reason: 'not said again');

        clock = until;
        site.put(
          at,
          storyPage(longWay, here: 2),
          chapter: chapterOf(longWay, 2),
        );
        expect(await fetcher.fetch(at), isA<FetchedChapter>());
        expect(await paced.read(_search), isA<ListingPage>());
      });

      test('a read overtaken while it waited its turn is no answer all the '
          'same, whatever its site said meanwhile', () async {
        await paced.read(_search);

        final first = paced.read(_search);
        // (The one that overtakes it has its turn by now, and is asked.)
        final second = paced.read(_checked);
        // (Said to another asker while the first still waits.)
        pacer.tooOften('ao3');

        expect(await first, isNull);
        expect(await second, isA<ListingPage>());
      });

      test('to Browse: it is left alone by a download too; another site '
          'is asked as ever', () async {
        _pages[_search] = const TooOften();
        site.put(
          at,
          storyPage(longWay, here: 2),
          chapter: chapterOf(longWay, 2),
        );

        expect(await paced.read(_search), isA<TooOften>());

        final until = clock.add(fiveMinutes);
        expect(pacer.leftAloneUntil('ao3'), until);
        expect(((await fetcher.fetch(at))! as LeftAlone).until, until);
        expect(site.history, isEmpty);

        final ffn = siteListing('ffn', 'lantern');
        _pages[ffn] = listingOf([studyInRain]);
        expect(await paced.read(ffn), isA<ListingPage>());
      });
    });
  });
}

final _pages = <Uri, SitePage>{};
final _goesOn = <Uri, Uri>{};
