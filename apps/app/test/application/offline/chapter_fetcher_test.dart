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
