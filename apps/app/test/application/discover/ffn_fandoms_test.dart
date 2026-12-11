// What the app remembers on the device of FanFiction.Net's fandom pages:
// what each one's form offers that is the fandom's own (its languages and
// characters, with their codes), for the fandoms last browsed.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/ffn_fandoms.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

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

void main() {
  late _Counting store;
  setUp(() => store = _Counting());

  // (The app started again: only what is on the device.)
  FfnFandoms started() => FfnFandoms(FakeLister(), store: store);

  ListChoices only(String character) =>
      ListChoices(characters: {character: '7'});

  test('a fandom FanFiction.Net lists with a second title after a stroke is '
      'found by the first, as other sites write it; one in another alphabet '
      'by the name before it', () async {
    Uri anime(String path) => Uri.https('www.fanfiction.net', '/anime/$path/');
    final lister = FakeLister()
      ..put(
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
    final fandoms = FfnFandoms(lister, store: store);

    // (The first listed keeps the first title.)
    expect(
      (await fandoms.pageOf('Gundam Wing (Anime)')).page,
      anime('Gundam-Wing-AC'),
    );
    expect(
      (await fandoms.pageOf('オーバーロード | Overlord (Anime)')).page,
      anime('Overlord'),
    );
    expect(lister.asked, [ffnSection('anime')]);
  });

  test("what a fandom's page offered is remembered on the device, by the "
      "fandom's one name", () async {
    await started().offered('The Lantern House (Cartoon)', only('Wren A.'));

    final again = started();
    expect((await again.choicesOf('Lantern House'))?.characters, {
      'Wren A.': '7',
    });
    expect(await again.choicesOf('Elsewhere'), isNull);
  });

  test('that a page offered none is remembered too, so it is not read for '
      'them again; it does not take the place of what one offered', () async {
    final fandoms = started();
    await fandoms.offered('Bare', const ListChoices());
    expect((await started().choicesOf('Bare'))?.isEmpty, isTrue);

    await fandoms.offered('Lantern House', only('Wren A.'));
    await fandoms.offered('Lantern House', const ListChoices());
    expect((await started().choicesOf('Lantern House'))?.characters, {
      'Wren A.': '7',
    });
    // (A page that offers others: they are what it offers now.)
    await fandoms.offered('Lantern House', only('Ash B.'));
    expect((await started().choicesOf('Lantern House'))?.characters, {
      'Ash B.': '7',
    });
  });

  test('only the fandoms last browsed are remembered', () async {
    final fandoms = started();
    for (var n = 1; n <= FfnFandoms.mostRemembered; n++) {
      await fandoms.offered('Fandom $n', only('One of $n'));
    }
    // The first seen again: the last now.
    await fandoms.offered('Fandom 1', only('One of 1'));
    await fandoms.offered('Fandom 21', only('One of 21'));

    final again = started();
    expect(await again.choicesOf('Fandom 2'), isNull);
    for (final n in [1, 3, 20, 21]) {
      expect((await again.choicesOf('Fandom $n'))?.characters, {
        'One of $n': '7',
      }, reason: '$n');
    }
  });

  test('written again only when something changed: what a page offers, or '
      'which fandom was seen last', () async {
    final fandoms = started();
    await fandoms.offered('Lantern House', only('Wren A.'));
    expect(store.written, 1);

    await fandoms.offered('Lantern House', only('Wren A.'));
    await fandoms.offered('Lantern House', const ListChoices());
    expect(store.written, 1);

    await fandoms.offered('Elsewhere', only('Ash B.'));
    await fandoms.offered('Lantern House', only('Wren A.'));
    expect(store.written, 3);
  });

  test('the device is read for them once while the app runs, however often '
      'they are asked for or change', () async {
    final fandoms = started();
    await fandoms.offered('Lantern House', only('Wren A.'));
    expect(await fandoms.choicesOf('Lantern House'), isNotNull);
    await fandoms.offered('Elsewhere', only('Ash B.'));
    expect(await fandoms.choicesOf('Elsewhere'), isNotNull);
    expect(store.reads, 1);
  });

  test('what is damaged on the device is nothing known', () async {
    for (final damaged in ['{not json', '[]', '{"lantern house": "a page"}']) {
      await store.write(StoreKey.ffnChoices, damaged);
      expect(
        await started().choicesOf('Lantern House'),
        isNull,
        reason: damaged,
      );
    }
  });
}
