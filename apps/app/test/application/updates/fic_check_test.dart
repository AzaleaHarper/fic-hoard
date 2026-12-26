// A check of the reader's fics for new chapters, against a stand-in server
// and stand-in sites: what it asks for, what it tells, and that cut off
// anywhere it loses no news and tells none twice.
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/application/updates/fic_check.dart';
import 'package:fic_hoard/application/updates/fic_reader.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue_repository.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/domain/updates/check_record.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/generated/app_localizations_en.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/updates/news_notice.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_checks.dart';
import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';

/// The app is ended here and now, by the phone.
class _Ended extends Error;

/// Counts what a check does outside itself, and ends it at the [endAt]th.
class _Steps {
  int done = 0;
  int? endAt;

  /// What happens as the hoard is asked for.
  void Function() atLibrary = () {};
  void step() {
    if (++done == endAt) throw _Ended();
  }
}

class _Sites implements FicReader {
  new(this._steps);

  final _Steps _steps;

  /// What each fic's page is. None: the site does not answer.
  final pages = <WorkId, SitePage>{};
  final asked = <WorkId>[];
  WebViewPart? old;

  @override
  Future<WebViewPart?> tooOld() async => old;

  /// What happens while a page is on its way.
  void Function(WorkId fic)? meanwhile;

  @override
  Future<SitePage?> read(WorkId fic, {required bool Function() still}) async {
    _steps.step();
    asked.add(fic);
    meanwhile?.call(fic);
    return pages[fic];
  }
}

class _Server implements HoardRepository, CatalogueRepository {
  new(this._api, this._steps);

  final HoardApi _api;
  final _Steps _steps;

  @override
  Future<List<Entry>> library({Shelf? shelf}) async {
    _steps
      ..step()
      ..atLibrary();
    return await _api.library();
  }

  @override
  Future<void> observe(List<Map<String, dynamic>> works) async {
    _steps.step();
    await _api.observe(works);
    _steps.step();
  }

  @override
  dynamic noSuchMethod(Invocation asked) => super.noSuchMethod(asked);
}

class _Store extends MemoryStore {
  new(this._steps);

  final _Steps _steps;

  @override
  Future<void> write(StoreKey key, String? value) async {
    _steps.step();
    await super.write(key, value);
  }
}

class _Phone extends FakeChecks {
  new(this._steps);

  final _Steps _steps;

  @override
  Future<void> remember(String told, {required String? after}) async {
    _steps.step();
    await super.remember(told, after: after);
  }

  @override
  Future<void> tell({
    required String title,
    required List<String> lines,
    required List<String> fics,
    required String told,
  }) async {
    _steps.step();
    await super.tell(title: title, lines: lines, fics: fics, told: told);
    _steps.step();
  }
}

/// One phone of a reader: what it keeps, what it shows, and its checks.
class _Device {
  new(this.hoard, this.token, this.sites, this.steps)
    : store = _Store(steps),
      phone = _Phone(steps);

  final FakeHoard hoard;
  final String token;
  final _Sites sites;
  final _Steps steps;
  final _Store store;
  final _Phone phone;
  DateTime Function()? clock;
  bool online = true;
  Duration took = Duration.zero;

  late FicCheck current;

  Future<CheckEnd> check() {
    final server = _Server(hoard.client(token: token), steps);
    return (current = FicCheck(
      fics: server,
      catalogue: server,
      store: store,
      device: phone,
      reader: sites,
      online: () async => online,
      words: (news) => newsNotice(AppLocalizationsEn(), news),
      now: clock ?? () => hoard.now,
      elapsed: () => took,
    )).run();
  }

  List<String> get lines => [for (final n in phone.notices) ...n.lines];

  Future<CheckRecord?> last() async =>
      CheckRecord.fromJson(await store.read(StoreKey.lastCheck));
}

Map<String, dynamic> _wip(
  String id, {
  String site = 'ao3',
  int chapters = 5,
  bool complete = false,
}) => fic(
  id: id,
  site: site,
  title: 'Fic $id',
  chapters: chapters,
  planned: complete ? chapters : 12,
  complete: complete,
  updatedAt: chapters == 5 ? '2026-05-01' : '2026-06-${10 + chapters - 5}',
);

void main() {
  late FakeHoard hoard;
  late String token;
  late _Steps steps;
  late _Sites sites;
  late _Device device;
  late HoardApi api;

  void posted(Map<String, dynamic> now) =>
      sites.pages[idOf(now)] = storyPage(now, here: 1);

  void days(int count) => hoard.now = hoard.now.add(Duration(days: count));

  setUp(() async {
    hoard = FakeHoard();
    token = hoard.join('reader');
    api = hoard.client(token: token);
    steps = _Steps();
    sites = _Sites(steps);
    device = _Device(hoard, token, sites, steps);
    for (final id in ['1', '2', '3']) {
      await api.observe([_wip(id)]);
      await api.hoard(WorkId(site: 'ao3', siteWorkId: id));
      posted(_wip(id));
    }
    days(1);
  });

  test('every fic that is due has its page read once; the reader is told '
      'once, of those with news alone', () async {
    posted(_wip('1', chapters: 7));
    posted(_wip('3', chapters: 6, complete: true));

    expect(await device.check(), CheckEnd.done);

    expect(sites.asked.map((id) => id.siteWorkId), ['1', '2', '3']);
    expect(device.phone.notices, hasLength(1));
    expect(device.phone.notices.single.title, '2 fics have news');
    expect(
      device.lines,
      unorderedEquals([
        'Fic 1: 2 new chapters',
        'Fic 3: 1 new chapter, now complete',
      ]),
    );
    expect(
      device.phone.notices.single.fics,
      unorderedEquals(['ao3:1', 'ao3:3']),
    );
    final last = (await device.last())!;
    expect((last.read, last.news, last.unread), (3, 2, 0));

    // (Asked again at once: nothing is due, and nothing new to tell.)
    sites.asked.clear();
    expect(await device.check(), CheckEnd.done);
    days(1);
    expect(await device.check(), CheckEnd.done);
    expect(sites.asked.map((id) => id.siteWorkId), [
      '1',
      '2',
    ], reason: 'the third is complete');
    expect(device.phone.notices, hasLength(1));
  });

  test('nothing new: no notification', () async {
    expect(await device.check(), CheckEnd.done);
    expect(device.phone.notices, isEmpty);
    expect((await device.last())!.news, 0);
  });

  test('what was already new when checking was turned on is not told, and '
      'what was read today by anyone is not asked for', () async {
    await api.observe([_wip('1', chapters: 7)]);
    expect(await device.check(), CheckEnd.done);
    expect(sites.asked.map((id) => id.siteWorkId), ['2', '3']);
    expect(device.phone.notices, isEmpty);
  });

  test('checking turned off while it runs: nothing is told, and nothing '
      'kept of it', () async {
    posted(_wip('1', chapters: 7));
    sites.meanwhile = (_) => device.phone.kept = null;
    expect(await device.check(), CheckEnd.done);
    expect(device.phone.notices, isEmpty);
    expect(device.phone.kept, isNull);
  });

  test('what Home has shown while it runs is not told', () async {
    posted(_wip('1', chapters: 7));
    posted(_wip('2', chapters: 6));
    sites.meanwhile = (fic) {
      // (The first fic's news is with the server by now, and on Home.)
      if (fic.siteWorkId == '2') device.phone.kept = '{"ao3:1":[7,false]}';
    };
    await device.check();
    expect(device.lines, ['Fic 2: 1 new chapter']);
  });

  test('news somebody else found is told all the same', () async {
    await device.check();
    days(1);
    await api.observe([_wip('2', chapters: 6)]);
    sites.asked.clear();
    await device.check();
    expect(device.lines, ['Fic 2: 1 new chapter']);
    expect((await device.last())!.nothingDue, isFalse);
  });

  test('nothing due, and news somebody else found: both are kept of the '
      'check', () async {
    await device.check();
    await api.observe([_wip('2', chapters: 6)]);
    sites.asked.clear();
    await device.check();
    expect(sites.asked, isEmpty);
    final last = (await device.last())!;
    expect((last.nothingDue, last.read, last.news), (true, 0, 1));

    // (Nor is anything said then of a phone that could read none.)
    sites.old = const WebViewPart(package: 'part', version: 69);
    await device.check();
    expect((await device.last())!.oldWebView, isNull);
  });

  test('a phone that can read no page asks for none, says with what, and '
      'reads them once it can', () async {
    sites.old = const WebViewPart(package: 'part', version: 69);
    await device.check();
    await api.observe([_wip('2', chapters: 6)]);
    expect(await device.check(), CheckEnd.done);
    expect(sites.asked, isEmpty);
    expect(device.lines, ['Fic 2: 1 new chapter']);
    final last = (await device.last())!;
    expect(last.oldWebView, (package: 'part', version: 69));
    expect((last.nothingDue, last.read, last.unread), (false, 0, 0));

    sites.old = null;
    await device.check();
    expect(sites.asked.map((id) => id.siteWorkId), ['1', '3']);
    expect((await device.last())!.oldWebView, isNull);
  });

  group('cut off', () {
    // Each place a check does something outside itself, one after another:
    // ended there, asked for again, and once more the day after.
    Future<int> stepsOfOne() async {
      await device.check();
      return steps.done;
    }

    test(
      'anywhere, by the phone: no news is lost and none told twice',
      () async {
        posted(_wip('1', chapters: 7));
        posted(_wip('2', chapters: 6));
        final all = await stepsOfOne();
        expect(all, greaterThan(15));

        for (var at = 1; at <= all; at++) {
          final hoard = FakeHoard();
          final token = hoard.join('reader');
          final api = hoard.client(token: token);
          final steps = _Steps();
          final sites = _Sites(steps);
          final device = _Device(hoard, token, sites, steps);
          for (final id in ['1', '2', '3']) {
            await api.observe([_wip(id)]);
            await api.hoard(WorkId(site: 'ao3', siteWorkId: id));
          }
          for (final now in [
            _wip('1', chapters: 7),
            _wip('2', chapters: 6),
            _wip('3'),
          ]) {
            sites.pages[idOf(now)] = storyPage(now, here: 1);
          }
          hoard.now = hoard.now.add(const Duration(days: 1));

          steps.endAt = at;
          await expectLater(device.check(), throwsA(isA<_Ended>()));
          steps.endAt = null;
          await device.check();
          hoard.now = hoard.now.add(const Duration(days: 1));
          await device.check();

          expect(device.lines..sort(), [
            'Fic 1: 2 new chapters',
            'Fic 2: 1 new chapter',
          ], reason: 'ended at step $at of $all');
        }
      },
    );

    test('while it asks for the hoard again: nothing is told until the '
        'next', () async {
      posted(_wip('1', chapters: 7));
      // (It is asked for first of all, and again before anything is told.)
      var asked = 0;
      steps.atLibrary = () {
        if (++asked == 2) device.current.cut();
      };
      expect(await device.check(), CheckEnd.cut);
      expect(sites.asked, hasLength(3));
      expect(device.phone.notices, isEmpty);

      expect(await device.check(), CheckEnd.done);
      expect(sites.asked, hasLength(3), reason: 'read already');
      expect(device.lines, ['Fic 1: 2 new chapters']);
    });

    test('by the phone, politely: nothing more is asked of anybody, and '
        'nothing told until the next', () async {
      posted(_wip('1', chapters: 7));
      posted(_wip('2', chapters: 6));
      sites.meanwhile = (fic) {
        if (fic.siteWorkId == '2') device.current.cut();
      };
      expect(await device.check(), CheckEnd.cut);
      expect(sites.asked, hasLength(2));
      expect(device.phone.notices, isEmpty);
      expect(await device.last(), isNull);

      sites
        ..meanwhile = null
        ..asked.clear();
      expect(await device.check(), CheckEnd.done);
      expect(sites.asked.map((id) => id.siteWorkId), ['2', '3']);
      expect(device.phone.notices, hasLength(1));
      expect(device.lines, hasLength(2));
    });

    test('by the connection, a page not come: it is asked for again as soon '
        'as there is one', () async {
      posted(_wip('1', chapters: 7));
      sites.meanwhile = (fic) {
        if (fic.siteWorkId == '2') {
          device.online = false;
          sites.pages.remove(fic);
        }
      };
      expect(await device.check(), CheckEnd.cut);
      expect(device.phone.notices, isEmpty);

      device.online = true;
      sites
        ..meanwhile = null
        ..asked.clear();
      posted(_wip('2', chapters: 6));
      expect(await device.check(), CheckEnd.done);
      expect(sites.asked.map((id) => id.siteWorkId), ['2', '3']);
      expect(device.lines, hasLength(2));
    });

    test('by the server not answering, what a page said not told it: the '
        'page is asked for again', () async {
      posted(_wip('1', chapters: 7));
      sites.meanwhile = (_) => hoard.unreachable = true;
      expect(await device.check(), CheckEnd.cut);
      hoard.unreachable = false;
      sites
        ..meanwhile = null
        ..asked.clear();
      expect(await device.check(), CheckEnd.done);
      expect(sites.asked.first.siteWorkId, '1');
      expect(device.lines, ['Fic 1: 2 new chapters']);
    });

    test('by its time: what was found is told, and there is more', () async {
      posted(_wip('1', chapters: 7));
      posted(_wip('3', chapters: 6));
      sites.meanwhile = (_) => device.took += const Duration(minutes: 5);
      expect(await device.check(), CheckEnd.more);
      expect(sites.asked, hasLength(2));
      expect(device.lines, ['Fic 1: 2 new chapters']);

      device.took = Duration.zero;
      expect(await device.check(), CheckEnd.done);
      expect(sites.asked, hasLength(3));
      expect(device.lines, ['Fic 1: 2 new chapters', 'Fic 3: 1 new chapter']);
    });
  });

  test(
    'signed out somewhere else: said, and nothing asked of a site',
    () async {
      hoard.endSignIns();
      expect(await device.check(), CheckEnd.signedOut);
      expect(sites.asked, isEmpty);
    },
  );

  test('a page the server will not have does not keep the others from being '
      'read', () async {
    posted(_wip('3', chapters: 6));
    sites.meanwhile = (fic) => hoard.failing = fic.siteWorkId == '1'
        ? const ApiError(status: 400, code: 'bad_request', message: 'No.')
        : null;
    expect(await device.check(), CheckEnd.done);
    expect(device.lines, ['Fic 3: 1 new chapter']);
    expect((await device.last())!.unread, 1);
  });

  group('two phones of one reader', () {
    test('ask a site once between them, and each tells once', () async {
      final other = _Device(hoard, token, sites, steps);
      // (Both have checked before.)
      await device.check();
      await other.check();
      days(1);
      sites.asked.clear();
      posted(_wip('1', chapters: 7));

      await device.check();
      await other.check();
      await device.check();
      await other.check();

      expect(sites.asked, hasLength(3), reason: 'the first asked for all');
      expect(device.lines, ['Fic 1: 2 new chapters']);
      expect(other.lines, ['Fic 1: 2 new chapters']);
    });

    test('read on one, it is not told on the other', () async {
      final other = _Device(hoard, token, sites, steps);
      await device.check();
      await other.check();
      days(1);
      posted(_wip('1', chapters: 7));
      await device.check();
      await api.progress(idOf(_wip('1')), chapter: 7);
      await other.check();
      expect(other.lines, isEmpty);
    });
  });

  group('a clock that jumps', () {
    late DateTime clock;
    setUp(() {
      clock = hoard.now;
      device.clock = () => clock;
    });

    test('a year ahead: each fic is asked for once, not at every check, and '
        'nothing is told twice; put right again, the same', () async {
      posted(_wip('1', chapters: 7));
      await device.check();
      clock = clock.add(const Duration(days: 365));
      sites.asked.clear();
      await device.check();
      await device.check();
      expect(sites.asked, hasLength(3));

      clock = hoard.now;
      sites.asked.clear();
      await device.check();
      expect(sites.asked, isEmpty, reason: 'its server was told today');
      expect(device.lines, ['Fic 1: 2 new chapters']);

      days(1);
      clock = hoard.now;
      posted(_wip('2', chapters: 6));
      await device.check();
      expect(device.lines.last, 'Fic 2: 1 new chapter');
      expect(device.lines, hasLength(2));
    });

    test('a year back: the fics are still checked, a day apart', () async {
      clock = clock.subtract(const Duration(days: 365));
      await device.check();
      await device.check();
      expect(sites.asked, hasLength(3));
      clock = clock.add(const Duration(days: 1));
      posted(_wip('1', chapters: 7));
      await device.check();
      expect(sites.asked, hasLength(6));
      expect(device.lines, ['Fic 1: 2 new chapters']);
    });

    test('while it runs: nothing is asked for twice', () async {
      sites.meanwhile = (_) => clock = clock.add(const Duration(days: 30));
      expect(await device.check(), CheckEnd.done);
      expect(sites.asked, hasLength(3));
    });
  });

  group('a site that says it is asked too often', () {
    setUp(() async {
      final ffn = _wip('9', site: 'ffn');
      hoard.now = hoard.now.subtract(const Duration(hours: 2));
      await api.observe([ffn]);
      await api.hoard(idOf(ffn));
      hoard.now = hoard.now.add(const Duration(days: 1));
    });

    for (final (what, wait, hours) in [
      ('without a waiting time', null, 12),
      ('with a short one', const Duration(minutes: 2), 12),
      ('with a long one', const Duration(hours: 18), 18),
    ]) {
      test('$what: none of its fics is asked for, in this check or one soon '
          'after; other sites are', () async {
        final first = _wip('1');
        sites.pages[idOf(first)] = TooOften(wait: wait);
        posted(_wip('9', site: 'ffn', chapters: 6));

        expect(await device.check(), CheckEnd.done);
        expect(sites.asked.map((id) => '${id.site} ${id.siteWorkId}'), [
          'ao3 1',
          'ffn 9',
        ]);
        expect(device.lines, ['Fic 9: 1 new chapter']);

        hoard.now = hoard.now.add(Duration(hours: hours, minutes: -1));
        await device.check();
        expect(sites.asked, hasLength(2));

        posted(first);
        hoard.now = hoard.now.add(const Duration(minutes: 1));
        await device.check();
        expect(sites.asked.skip(2).map((id) => id.siteWorkId), [
          '1',
          '2',
          '3',
        ], reason: 'due all the while');
      });
    }
  });

  test('a fic that is gone, or that its site shows only to who is signed '
      'in, is no news; what the site asks is said', () async {
    sites.pages[idOf(_wip('1'))] = const OtherPage(ofFic: true, gone: true);
    sites.pages[idOf(_wip('2'))] = const OtherPage();
    expect(await device.check(), CheckEnd.done);
    expect(device.phone.notices, isEmpty);
    final last = (await device.last())!;
    expect((last.read, last.unread), (1, 1));
    expect(last.asks, {
      'ao3': (fics: 1, url: 'https://archiveofourown.org/works/2'),
    });

    // (Not due again today; it is still said.)
    await device.check();
    expect(sites.asked, hasLength(3));
    expect((await device.last())!.asks, hasLength(1));

    // Answered: it is read, and said no more.
    days(1);
    posted(_wip('2'));
    await device.check();
    expect((await device.last())!.asks, isEmpty);
  });

  test('a site that does not answer twice running is asked for no more in '
      'that check', () async {
    sites.pages.clear();
    expect(await device.check(), CheckEnd.done);
    expect(sites.asked, hasLength(2));
    expect((await device.last())!.unread, 2);
  });
}
