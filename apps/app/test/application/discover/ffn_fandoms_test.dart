// What the app finds of FanFiction.Net's fandom pages, and of what each
// one's form offers that is the fandom's own (its languages and characters,
// with their codes): as the server knows it, for every device signed in to
// it and every fandom; read on the site where it does not know, and told to
// it; and found on the device alone where the server cannot be asked.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/ffn_fandoms.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/reader/site_names_repository.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_site.dart';

/// The device's store, counting what is read from it and written to it.
class _Counting implements AppStore {
  final _kept = MemoryStore();
  int reads = 0;
  int written = 0;

  @override
  Future<String?> read(StoreKey key) {
    reads++;
    return _kept.read(key);
  }

  @override
  Future<void> write(StoreKey key, String? value) {
    written++;
    return _kept.write(key, value);
  }
}

/// The server, as a device asks it: what each request is, and a part of it
/// that fails or answers otherwise where a test says.
class _Asked implements SiteNamesRepository {
  new(this._server);

  final SiteNamesRepository _server;

  /// Each request, in order: its name and the section or page it is for.
  final asked = <String>[];

  /// Thrown by every request while set.
  ApiFailure? failing;

  /// Thrown by [ffnListed] alone while set.
  ApiFailure? failingToList;

  /// When set, what [ffnFandom] answers, whatever it is asked.
  FfnFandomFound? answering;

  @override
  Future<FfnFandomFound> ffnFandom(String fandom, List<String> sections) {
    asked.add('fandom $fandom');
    if (failing case final failure?) throw failure;
    if (answering case final answer?) return Future.syncValue(answer);
    return _server.ffnFandom(fandom, sections);
  }

  @override
  Future<void> ffnListed(
    String section,
    List<({String name, Uri address})> fandoms,
  ) {
    asked.add('listed $section');
    if (failing ?? failingToList case final failure?) throw failure;
    return _server.ffnListed(section, fandoms);
  }

  @override
  Future<void> ffnOffered(Uri page, ListChoices choices) {
    asked.add('offered ${page.path}');
    if (failing case final failure?) throw failure;
    return _server.ffnOffered(page, choices);
  }
}

void main() {
  late FakeHoard server;
  late FakeLister sites;
  late _Counting store;
  late _Asked asked;

  Uri cartoon(String name) =>
      Uri.https('www.fanfiction.net', '/cartoon/$name/');
  final house = cartoon('Lantern-House');
  final toon = cartoon('Example-Toon');
  final cartoons = FandomsPage(
    site: 'ffn',
    fandoms: [
      (name: 'Example Toon', address: toon),
      (name: 'Lantern House', address: house),
    ],
  );

  // A device signed in to the server as someone of its own, with what is
  // on that device ([store], or a store of its own).
  _Asked device([String who = 'wren']) =>
      _Asked(server.client(token: server.join(who)));
  // (The app started on a device: only what is on it, and the server.)
  FfnFandoms started({SiteNamesRepository? names, AppStore? on}) =>
      FfnFandoms(sites, names: names ?? asked, store: on ?? store);

  ListChoices only(String character) =>
      ListChoices(characters: {character: '7'});

  setUp(() {
    server = FakeHoard();
    sites = FakeLister();
    for (final section in ffnSections('')) {
      sites.put(
        ffnSection(section),
        section == 'cartoon' ? cartoons : otherFandoms(section),
      );
    }
    store = _Counting();
    asked = device();
  });

  test("a fandom's page is found in the site's list once, by any device: "
      'the list read is told to the server, whole', () async {
    final found = await started().pageOf('The Lantern House (Cartoon)');
    expect((found.page, found.answered), (house, true));
    expect(sites.asked, [ffnSection('cartoon')]);
    expect(asked.asked, [
      'fandom The Lantern House (Cartoon)',
      'listed cartoon',
      'fandom The Lantern House (Cartoon)',
    ]);

    // Another reader's phone: nothing more read on the site, for that
    // fandom or another in the same list.
    final other = started(names: device('ash'), on: MemoryStore());
    expect((await other.pageOf('Lantern House (Cartoon)')).page, house);
    expect((await other.pageOf('Example Toon (Cartoon)')).page, toon);
    expect(sites.asked, [ffnSection('cartoon')]);
  });

  test('a fandom found, or found to have no page, is asked of no one again '
      'while the app runs', () async {
    final fandoms = started();
    for (final name in ['Lantern House (Cartoon)', 'Nowhere']) {
      final first = await fandoms.pageOf(name);
      final before = (asked.asked.length, sites.asked.length);
      final again = await fandoms.pageOf(name);
      expect((again.page, again.answered), (first.page, true), reason: name);
      expect((asked.asked.length, sites.asked.length), before, reason: name);
    }
  });

  test('what a fandom’s form offers is told to the server, and every device '
      'has it after: for every fandom, not only the last browsed', () async {
    final many = [for (var n = 1; n <= 30; n++) 'Fandom $n'];
    sites.put(
      ffnSection('cartoon'),
      FandomsPage(
        site: 'ffn',
        fandoms: [
          (name: 'Lantern House', address: house),
          for (final name in many)
            (name: name, address: cartoon(name.replaceAll(' ', '-'))),
        ],
      ),
    );
    final fandoms = started();
    for (final name in ['Lantern House', ...many]) {
      await fandoms.pageOf('$name (Cartoon)');
      await fandoms.offered(name, only('One of $name'));
    }

    final other = started(names: device('ash'), on: MemoryStore());
    for (final name in ['Lantern House', ...many]) {
      expect(await other.choicesOf(name), isNull, reason: 'before its page');
      await other.pageOf('$name (Cartoon)');
      expect((await other.choicesOf(name))?.characters, {
        'One of $name': '7',
      }, reason: name);
    }
  });

  test('that a page offered none is known too, so it is not read for them '
      'again; it does not take the place of what one offered', () async {
    final fandoms = started();
    await fandoms.pageOf('Example Toon (Cartoon)');
    await fandoms.offered('Example Toon', const ListChoices());
    await fandoms.pageOf('Lantern House (Cartoon)');
    await fandoms.offered('Lantern House', only('Wren A.'));
    await fandoms.offered('Lantern House', const ListChoices());
    expect((await fandoms.choicesOf('Lantern House'))?.characters, {
      'Wren A.': '7',
    });

    FfnFandoms again() => started(names: device('ash'), on: MemoryStore());
    final other = again();
    await other.pageOf('Example Toon (Cartoon)');
    expect((await other.choicesOf('Example Toon'))?.isEmpty, isTrue);
    await other.pageOf('Lantern House (Cartoon)');
    expect((await other.choicesOf('Lantern House'))?.characters, {
      'Wren A.': '7',
    });

    // (A page that offers others: they are what it offers now.)
    await fandoms.offered('Lantern House', only('Ash B.'));
    final third = again();
    await third.pageOf('Lantern House (Cartoon)');
    expect((await third.choicesOf('Lantern House'))?.characters, {
      'Ash B.': '7',
    });
  });

  test('told the server only what is new to it', () async {
    final fandoms = started();
    await fandoms.pageOf('Lantern House (Cartoon)');
    asked.asked.clear();
    await fandoms.offered('Lantern House', only('Wren A.'));
    await fandoms.offered('Lantern House', only('Wren A.'));
    await fandoms.offered('Lantern House', const ListChoices());
    expect(asked.asked, ['offered /cartoon/Lantern-House/']);

    // (What the server said is not told back to it.)
    final ash = device('ash');
    final other = started(names: ash, on: MemoryStore());
    await other.pageOf('Lantern House (Cartoon)');
    await other.offered('Lantern House', only('Wren A.'));
    expect(ash.asked, ['fandom Lantern House (Cartoon)']);
    await other.offered('Lantern House', only('Ash B.'));
    expect(ash.asked.last, 'offered /cartoon/Lantern-House/');
  });

  test('a list the server had long ago is read again for a fandom it does '
      'not have: the site adds fandoms', () async {
    // (Every list read: one fandom in none of them.)
    await started().pageOf('Nowhere');
    sites.asked.clear();

    final newer = cartoon('Newer-Toon');
    sites.put(
      ffnSection('cartoon'),
      FandomsPage(
        site: 'ffn',
        fandoms: [...cartoons.fandoms, (name: 'Newer Toon', address: newer)],
      ),
    );
    server.now = server.now.add(FakeHoard.ffnListKept);
    final notYet = await started().pageOf('Newer Toon (Cartoon)');
    expect((notYet.page, notYet.answered), (null, true));
    expect(sites.asked, isEmpty, reason: 'for a week');

    server.now = server.now.add(const Duration(minutes: 1));
    expect((await started().pageOf('Newer Toon (Cartoon)')).page, newer);
    expect(sites.asked, [ffnSection('cartoon')]);
  });

  test(
    'a section’s list with no fandoms in it is not believed (every '
    'section has some): nothing is told of it, and it is read again',
    () async {
      sites.put(
        ffnSection('cartoon'),
        const FandomsPage(site: 'ffn', fandoms: []),
      );
      final fandoms = started();
      final found = await fandoms.pageOf('Lantern House (Cartoon)');
      expect(
        (found.page, found.answered, found.tooOften),
        (null, false, false),
      );
      expect(asked.asked, ['fandom Lantern House (Cartoon)']);

      // (Nor on a device the server cannot be asked from.)
      final alone = FfnFandoms(sites, store: MemoryStore());
      final unknown = await alone.pageOf('Lantern House (Cartoon)');
      expect((unknown.page, unknown.answered), (null, false));

      sites.put(ffnSection('cartoon'), cartoons);
      sites.asked.clear();
      expect((await fandoms.pageOf('Lantern House (Cartoon)')).page, house);
      expect(sites.asked, [ffnSection('cartoon')]);
      expect(asked.asked, [
        'fandom Lantern House (Cartoon)',
        'fandom Lantern House (Cartoon)',
        'listed cartoon',
        'fandom Lantern House (Cartoon)',
      ]);
    },
  );

  test('a fandom in no list asked about: answered, with no page', () async {
    final found = await started().pageOf('Nowhere');
    expect((found.page, found.answered, found.tooOften), (null, true, false));
    expect(sites.asked, [
      for (final s in ffnSections('Nowhere')) ffnSection(s),
    ]);

    sites.asked.clear();
    final again = await started(
      names: device('ash'),
      on: MemoryStore(),
    ).pageOf('Nowhere');
    expect((again.page, again.answered), (null, true));
    expect(sites.asked, isEmpty);
  });

  test('the site not giving its list, or saying it is asked too often: '
      'nothing found out, and nothing told; the list is read again, once, '
      'when next wanted', () async {
    final fandoms = started();
    sites.put(ffnSection('cartoon'), null);
    final silent = await fandoms.pageOf('Lantern House (Cartoon)');
    expect((silent.answered, silent.tooOften), (false, false));

    sites.put(ffnSection('cartoon'), const TooOften());
    final busy = await fandoms.pageOf('Lantern House (Cartoon)');
    expect((busy.answered, busy.tooOften), (false, true));
    expect(asked.asked.where((one) => one.startsWith('listed')), isEmpty);

    sites.put(ffnSection('cartoon'), cartoons);
    expect((await fandoms.pageOf('Lantern House (Cartoon)')).page, house);
    expect(sites.asked, List.filled(3, ffnSection('cartoon')));
  });

  group('where the server cannot be asked', () {
    test('the site is read all the same, and the page is remembered on the '
        'device', () async {
      asked.failing = const Unreachable('no route');
      expect((await started().pageOf('Lantern House (Cartoon)')).page, house);
      expect((await started().pageOf('Lantern House (Cartoon)')).page, house);
      expect(sites.asked, [ffnSection('cartoon')]);

      // A fandom it does not have: remembered too.
      expect((await started().pageOf('Nowhere')).page, isNull);
      sites.asked.clear();
      final again = await started().pageOf('Nowhere');
      expect((again.page, again.answered), (null, true));
      expect(sites.asked, isEmpty);
    });

    test('the site not giving its list: nothing found out, and the list is '
        'read again when next wanted', () async {
      asked.failing = const Unreachable('no route');
      final fandoms = started();
      sites.put(ffnSection('cartoon'), const TooOften());
      final busy = await fandoms.pageOf('Lantern House (Cartoon)');
      expect((busy.page, busy.answered, busy.tooOften), (null, false, true));

      sites.put(ffnSection('cartoon'), cartoons);
      expect((await fandoms.pageOf('Lantern House (Cartoon)')).page, house);
      expect(sites.asked, List.filled(2, ffnSection('cartoon')));
    });

    test('an older server, which keeps none of this', () async {
      asked.failing = const ApiError(
        status: 404,
        code: 'not_found',
        message: 'There is nothing here.',
      );
      expect((await started().pageOf('Lantern House (Cartoon)')).page, house);
      await started().offered('Lantern House', only('Wren A.'));
    });

    test('a list read for the server is not read again when telling it '
        'fails', () async {
      asked.failingToList = const Unreachable('gone');
      expect((await started().pageOf('Lantern House (Cartoon)')).page, house);
      expect(sites.asked, [ffnSection('cartoon')]);
    });

    test('a server that asks for the same list again and again is not '
        'followed for ever', () async {
      asked.answering = const FfnSectionToRead('cartoon');
      expect((await started().pageOf('Lantern House (Cartoon)')).page, house);
      expect(sites.asked, [ffnSection('cartoon')]);
      expect(
        asked.asked.where((one) => one.startsWith('fandom')),
        hasLength(ffnSections('Lantern House').length + 1),
      );
    });

    test('what a page offers is known while the app runs, and told the '
        'server once it can be', () async {
      final fandoms = started();
      await fandoms.pageOf('Lantern House (Cartoon)');
      asked.failing = const Unreachable('no route');
      await fandoms.offered('Lantern House', only('Wren A.'));
      expect((await fandoms.choicesOf('Lantern House'))?.characters, {
        'Wren A.': '7',
      });
      asked.failing = null;
      await fandoms.offered('Lantern House', only('Ash B.'));
      final other = started(names: device('ash'), on: MemoryStore());
      await other.pageOf('Lantern House (Cartoon)');
      expect((await other.choicesOf('Lantern House'))?.characters, {
        'Ash B.': '7',
      });
    });
  });

  test('a fandom FanFiction.Net lists with a second title after a stroke is '
      'found by the first, as other sites write it; one in another alphabet '
      'by the name before it', () async {
    Uri anime(String path) => Uri.https('www.fanfiction.net', '/anime/$path/');
    sites.put(
      ffnSection('anime'),
      FandomsPage(
        site: 'ffn',
        fandoms: [
          (name: 'Gundam Wing/AC', address: anime('Gundam-Wing-AC')),
          (name: 'Gundam Wing/Other', address: anime('Gundam-Wing-Other')),
          (name: 'Overlord/オーバーロード', address: anime('Overlord')),
        ],
      ),
    );
    for (final names in [asked, null]) {
      final fandoms = FfnFandoms(sites, names: names, store: MemoryStore());
      // (The first listed keeps the first title.)
      expect(
        (await fandoms.pageOf('Gundam Wing (Anime)')).page,
        anime('Gundam-Wing-AC'),
        reason: names == null ? 'on the device' : 'by the server',
      );
      expect(
        (await fandoms.pageOf('オーバーロード | Overlord (Anime)')).page,
        anime('Overlord'),
      );
    }
  });

  test('the device is read once while the app runs, and written only when '
      'something changed', () async {
    asked.failing = const Unreachable('no route');
    final fandoms = started();
    await fandoms.pageOf('Lantern House (Cartoon)');
    await fandoms.pageOf('Lantern House (Cartoon)');
    await fandoms.pageOf('Example Toon (Cartoon)');
    expect((store.reads, store.written), (1, 2));

    // (The app started again, the server answering: what it says is what
    // the device keeps already.)
    asked.failing = null;
    await started().pageOf('Lantern House (Cartoon)');
    expect((store.reads, store.written), (2, 2));
  });

  test('what is damaged on the device is nothing known; what is sound '
      'beside it still is', () async {
    asked.failing = const Unreachable('no route');
    for (final damaged in ['{not json', '[]', '{"lantern house": 7}']) {
      final kept = MemoryStore();
      await kept.write(StoreKey.ffnFandoms, damaged);
      sites.asked.clear();
      expect(
        (await started(on: kept).pageOf('Lantern House (Cartoon)')).page,
        house,
      );
      expect(sites.asked, [ffnSection('cartoon')], reason: damaged);
    }

    final kept = MemoryStore();
    await kept.write(
      StoreKey.ffnFandoms,
      '{"lantern house": 7, "example toon": "$toon"}',
    );
    sites.asked.clear();
    expect(
      (await started(on: kept).pageOf('Example Toon (Cartoon)')).page,
      toon,
    );
    expect(sites.asked, isEmpty);
  });
}
