import 'dart:async';

import 'package:fic_hoard/application/offline/chapter_fetcher.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';

void main() {
  late FakeSite site;
  late HiddenChapterFetcher fetcher;

  setUp(() {
    site = FakeSite();
    fetcher = HiddenChapterFetcher(
      () => site,
      // (By the clock, on purpose: a page that does NOT finish is given up
      // on after `within`, which only time can show.)
      within: const Duration(milliseconds: 300),
      settle: const Duration(milliseconds: 50),
    );
  });

  test("a chapter's page gives the chapter as the page told it, and as it "
      'is drawn', () async {
    final at = ao3Chapter(longWay, 2);
    site.put(at, storyPage(longWay, here: 2), chapter: chapterOf(longWay, 2));
    site.answers[at] = '{"told":"chapter 2"}';

    final got = await fetcher.fetch(at);

    expect(got, isA<FetchedChapter>());
    final chapter = got! as FetchedChapter;
    expect(chapter.answer, '{"told":"chapter 2"}');
    expect(chapter.chapter.here, 2);
    expect(chapter.page.fic, idOf(longWay));
    expect(site.showing, at);
  });

  test('a page that asks something first is not a chapter', () async {
    final at = ao3Chapter(longWay, 2);
    site.put(at, const OtherPage(ofFic: true));

    final got = await fetcher.fetch(at);

    expect(got, isA<NoChapter>());
    expect(((got! as NoChapter).page as OtherPage).ofFic, isTrue);
  });

  test('a page the site would not give, saying it is asked too often, is '
      'no chapter and no trouble of the fic’s: the site is left alone for '
      'five minutes, and until when is said', () async {
    final at = ao3Chapter(longWay, 2);
    site.put(at, const TooOften());
    const fiveMinutes = Duration(minutes: 5);

    final from = DateTime.now();
    final got = await fetcher.fetch(at);
    final to = DateTime.now();

    expect(got, isA<LeftAlone>());
    final until = (got! as LeftAlone).until;
    expect(until.isBefore(from.add(fiveMinutes)), isFalse);
    expect(until.isAfter(to.add(fiveMinutes)), isFalse);
  });

  test('a site that never finishes the page has no answer', () async {
    site.slow = true;
    final at = ao3Chapter(longWay, 2);
    site.put(at, storyPage(longWay, here: 2), chapter: chapterOf(longWay, 2));

    expect(await fetcher.fetch(at), isNull);
  });

  test("a forum's next chapter on the same page, where only the \"#\" "
      'changes and nothing loads, is read all the same', () async {
    final thread = fic(site: 'sb', id: '4242', chapters: 14, planned: null);
    Uri on(int n) => Uri.parse(
      'https://forums.spacebattles.com/threads/4242/reader/page-2#chapter-$n',
    );
    for (final n in [11, 12]) {
      site.put(
        on(n),
        storyPage(thread, here: n),
        chapter: chapterOf(thread, n, at: on),
      );
    }
    expect(await fetcher.fetch(on(11)), isA<FetchedChapter>());

    final next = await fetcher.fetch(on(12));

    expect((next! as FetchedChapter).chapter.here, 12);
    expect(site.asked, [on(11)], reason: 'the site is asked once');
  });

  for (final (what, there) in <(String, SitePage)>[
    ('the site would not give, saying it is asked too often', const TooOften()),
    ('asked something first', const OtherPage(ofFic: true)),
  ]) {
    test("a forum's next chapter on the same page, where the page there is "
        'one that $what: it is not read again as it stands (only the "#" '
        'changing asks the site for nothing), but asked for', () async {
      final thread = fic(site: 'sb', id: '4242', chapters: 14, planned: null);
      Uri on(int n) => Uri.parse(
        'https://forums.spacebattles.com/threads/4242/reader/page-2#chapter-$n',
      );
      site
        ..put(on(11), there)
        // (What the site answers when it is asked again.)
        ..put(
          on(12),
          storyPage(thread, here: 12),
          chapter: chapterOf(thread, 12, at: on),
        );
      expect(await fetcher.fetch(on(11)), isNot(isA<FetchedChapter>()));

      final next = await fetcher.fetch(on(12));

      expect(next, isA<FetchedChapter>());
      expect((next! as FetchedChapter).chapter.here, 12);
      expect(site.asked, [on(11), on(12)]);
    });
  }

  for (final (what, again) in [('another page', false), ('the same', true)]) {
    test('a page asked for after one that was read ($what) is not read '
        'before it has finished loading: what shows until then is the '
        'page before', () async {
      final first = ao3Chapter(longWay, 2);
      final second = again ? first : ao3Chapter(longWay, 3);
      site
        ..put(
          first,
          storyPage(longWay, here: 2),
          chapter: chapterOf(longWay, 2),
        )
        ..put(
          second,
          storyPage(longWay, here: again ? 2 : 3),
          chapter: chapterOf(longWay, again ? 2 : 3),
        );
      await fetcher.fetch(first);
      site.slow = true;

      var done = false;
      unawaited(fetcher.fetch(second).then((_) => done = true));
      await pumpEventQueue();
      expect(site.asked, [first, second]);
      expect(done, isFalse, reason: 'the page has not finished loading');

      site.finish();
      await pumpEventQueue();
      expect(done, isTrue);
    });
  }

  test('a page asked for again so is waited for to its end, as any page '
      'is', () async {
    final thread = fic(site: 'sb', id: '4242', chapters: 14, planned: null);
    Uri on(int n) => Uri.parse(
      'https://forums.spacebattles.com/threads/4242/reader/page-2#chapter-$n',
    );
    site
      ..put(on(11), const OtherPage(ofFic: true))
      ..put(
        on(12),
        storyPage(thread, here: 12),
        chapter: chapterOf(thread, 12, at: on),
      );
    await fetcher.fetch(on(11));
    site.slow = true;

    Fetched? next;
    var done = false;
    unawaited(
      fetcher.fetch(on(12)).then((fetched) {
        next = fetched;
        done = true;
      }),
    );
    await pumpEventQueue();
    expect(site.asked, [on(11), on(12)]);
    expect(done, isFalse, reason: 'the page has not finished loading');

    site.finish();
    await pumpEventQueue();
    expect(next, isA<FetchedChapter>());
  });

  test('an address that is no fic site is not opened', () async {
    expect(await fetcher.fetch(Uri.parse('https://example.org/a')), isNull);
    expect(site.showing, isNull);
  });

  test('a page that never answers what it is asked is no answer, in its '
      'time; and the next fetch is in a window made anew', () async {
    var made = 0;
    final fetching = HiddenChapterFetcher(
      () {
        made++;
        return site;
      },
      within: const Duration(milliseconds: 300),
      settle: const Duration(milliseconds: 50),
    );
    final at = ao3Chapter(longWay, 2);
    site.put(at, storyPage(longWay, here: 2), chapter: chapterOf(longWay, 2));
    for (final asked in ['address', 'open', 'look', 'chapterToKeep']) {
      expect(await fetching.fetch(at), isA<FetchedChapter>(), reason: asked);
      final windows = made;
      site.hangs.add(asked);
      final clock = Stopwatch()..start();

      expect(await fetching.fetch(at), isNull, reason: asked);
      expect(clock.elapsed, lessThan(const Duration(seconds: 2)));

      site.hangs.clear();
      expect(await fetching.fetch(at), isA<FetchedChapter>(), reason: asked);
      expect(made, windows + 1, reason: asked);
    }
  });
}
