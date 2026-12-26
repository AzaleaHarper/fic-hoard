import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/updates/fic_reader.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';

void main() {
  late FakeSite site;
  late DateTime clock;
  late List<Duration> paused;
  late SitePacer pacer;
  late HiddenFicReader reader;
  var windows = 0;
  final id = idOf(longWay);
  final at = ficAddress(id);

  setUp(() {
    site = FakeSite();
    clock = DateTime.utc(2026, 6, 15, 12);
    paused = [];
    windows = 0;
    pacer = SitePacer(
      now: () => clock,
      pause: (gap) async {
        paused.add(gap);
        clock = clock.add(gap);
      },
    );
    reader = HiddenFicReader(
      () {
        windows++;
        return site;
      },
      pacer: pacer,
      // (By the clock, on purpose: a page that does NOT finish is given up
      // on after `within`, which only time can show.)
      within: const Duration(milliseconds: 300),
      settle: const Duration(milliseconds: 30),
    );
  });

  Future<SitePage?> read([WorkId? fic]) =>
      reader.read(fic ?? id, still: () => true);

  test('the fic’s own page is read, one page a fic', () async {
    site.put(at, storyPage(longWay, here: 1));
    final page = await read();
    expect((page! as StoryPage).meta, longWay);
    expect(site.asked, [at]);
  });

  test('pages of one site are three seconds apart, with whatever else asks '
      'it out of sight', () async {
    site.put(at, storyPage(longWay, here: 1));
    await pacer.turn('ao3', Duration.zero);
    await read();
    await read();
    expect(paused, const [Duration(seconds: 3), Duration(seconds: 3)]);
    expect(windows, 1);
  });

  test('a page that goes on to the fic’s is waited for', () async {
    final check = Uri.parse('https://archiveofourown.org/works/1234567/hello');
    site
      ..put(at, const OtherPage(ofFic: true))
      ..goesOn[at] = check
      ..put(check, storyPage(longWay, here: 1));
    expect(await read(), isA<StoryPage>());
  });

  test('a page that asks something first is the answer', () async {
    site.put(at, const OtherPage(ofFic: true));
    expect(await read(), isA<OtherPage>());
  });

  test('another fic’s page says nothing of this one', () async {
    site.put(at, storyPage(threeRooms, here: 1));
    expect(await read(), isNull);
  });

  test('asked too often: the site is left alone, for as long as it says '
      'where it says longer, and is not asked for the next fic', () async {
    site.put(at, const TooOften(wait: Duration(hours: 2)));
    expect(await read(), isA<TooOften>());
    expect(pacer.leftAloneUntil('ao3'), clock.add(const Duration(hours: 2)));
    expect(await read(idOf(threeRooms)), isA<TooOften>());
    expect(site.asked, [at]);
  });

  test('no answer is none, and a window that died is made again', () async {
    site.slow = true;
    expect(await read(), isNull);
    site
      ..slow = false
      ..put(at, storyPage(longWay, here: 1))
      ..hangs.add('look');
    expect(await read(), isNull);
    site.hangs.clear();
    expect(await read(), isA<StoryPage>());
    expect(windows, 2);
  });

  test('not wanted any more: not asked for', () async {
    expect(await reader.read(id, still: () => false), isNull);
    expect(site.asked, isEmpty);
  });

  test('what shows a page here is said where it is too old to read one, '
      'and only there', () async {
    expect(await reader.tooOld(), isNull);
    WebViewPart? part;
    reader = HiddenFicReader(
      () => site,
      pacer: pacer,
      webView: () async => part,
    );
    part = const WebViewPart(package: 'part', version: 104);
    expect(await reader.tooOld(), same(part));
    part = const WebViewPart(package: 'part', version: 105);
    expect(await reader.tooOld(), isNull);
    part = null;
    expect(await reader.tooOld(), isNull);
  });

  test('a site this app does not know is not asked', () async {
    expect(await read(const WorkId(site: 'new', siteWorkId: '1')), isNull);
    expect(windows, 0);
  });
}
