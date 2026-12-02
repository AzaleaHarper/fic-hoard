// A phone that had the Android app before this one: what it kept is taken
// over the first time this one is opened, and then removed.

import 'dart:convert';

import 'package:fic_hoard/application/account/old_android_app.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/reader/reader_settings.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_view.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _Old implements OldAppKept {
  new(this.kept);

  Map<String, Object?> kept;
  int forgotten = 0;

  /// What its pages kept, and the servers that was asked for.
  Map<String, String?> pages = {};
  final asked = <Uri>[];

  @override
  Future<Map<String, String?>> takePages(Uri server) async {
    asked.add(server);
    final had = pages;
    pages = {};
    return had;
  }

  @override
  Future<Map<String, Object?>> take() async => kept;

  @override
  Future<void> forget() async {
    forgotten++;
    kept = {};
  }
}

class _NoPages extends _Old {
  new(super.kept);

  @override
  Future<Map<String, String?>> takePages(Uri server) async =>
      throw StateError('no web view on this phone');
}

/// A phone that will not say what the old app kept.
class _Broken implements OldAppKept {
  @override
  Future<Map<String, Object?>> take() async =>
      throw StateError('the phone did not answer');

  @override
  Future<Map<String, String?>> takePages(Uri server) async =>
      throw StateError('nor that');

  @override
  Future<void> forget() async => throw StateError('nor here');
}

const _server = 'https://hoard.example';

void main() {
  test('the server, the sign-in and how the reader view was set are taken '
      'over, and what the old app kept is removed', () async {
    final store = MemoryStore();
    final old = _Old({
      'server': _server,
      'session': 'fh_abc-DEF_123',
      'reader.theme': 'sepia',
      'reader.font': 'sans',
      'reader.size': 21,
      'reader.weight': 500,
      'reader.spacing': '1.75',
      'reader.margin': 40,
      'reader.justify': true,
      'reader.colours': false,
      'reader.view': false,
    });

    await adoptOldAndroidApp(store, old);

    expect(await store.read(StoreKey.server), _server);
    expect(await store.read(StoreKey.token), 'fh_abc-DEF_123');
    final settings = await ReaderSettings.load(store);
    expect(
      settings.look,
      const TextLook(
        paper: Paper.sepia,
        font: ReaderFont.inter,
        size: 21,
        weight: 500,
        spacing: 1.75,
        margin: 40,
        justified: true,
        colours: false,
      ),
    );
    expect(settings.prefersReaderView, isFalse);
    expect(old.forgotten, 1);
    expect(old.kept, isEmpty);
  });

  test(
    'its three typefaces become the ones this app has in their place',
    () async {
      for (final (was, now) in [
        ('serif', ReaderFont.literata),
        ('sans', ReaderFont.inter),
        ('mono', ReaderFont.atkinsonMono),
        ('comic', ReaderFont.atkinson),
      ]) {
        final store = MemoryStore();

        await adoptOldAndroidApp(store, _Old({'reader.font': was}));

        expect((await ReaderSettings.load(store)).look.font, now, reason: was);
      }
    },
  );

  test('a reader who had changed nothing in the reader view has it as '
      'anyone new does', () async {
    final store = MemoryStore();

    await adoptOldAndroidApp(store, _Old({'server': _server}));

    expect(await store.read(StoreKey.readerLook), isNull);
    expect(await store.read(StoreKey.readerView), isNull);
    expect(await store.read(StoreKey.token), isNull);
    expect((await ReaderSettings.load(store)).prefersReaderView, isTrue);
  });

  test(
    'settings that are not what it kept them as are the usual ones',
    () async {
      final store = MemoryStore();

      await adoptOldAndroidApp(
        store,
        _Old({
          'reader.theme': 'neon',
          'reader.size': 400,
          'reader.weight': 450,
          'reader.spacing': 'wide',
          'reader.margin': 'x',
        }),
      );

      final look = (await ReaderSettings.load(store)).look;
      expect(look, const TextLook(size: 32));
    },
  );

  test('nothing this app already has is replaced, and the old app’s is '
      'still removed', () async {
    final look = jsonEncode(const TextLook(size: 24).toJson());
    final store = MemoryStore({
      StoreKey.server: 'https://mine.example',
      StoreKey.token: 'fh_mine',
      StoreKey.readerLook: look,
    });
    final old = _Old({
      'server': _server,
      'session': 'fh_old',
      'reader.size': 14,
    });

    await adoptOldAndroidApp(store, old);

    expect(await store.read(StoreKey.server), 'https://mine.example');
    expect(await store.read(StoreKey.token), 'fh_mine');
    expect(await store.read(StoreKey.readerLook), look);
    expect(old.forgotten, 1);
  });

  test('a server chosen here already is not given the old app’s '
      'sign-in', () async {
    final store = MemoryStore({StoreKey.server: 'https://mine.example'});

    await adoptOldAndroidApp(
      store,
      _Old({'server': _server, 'session': 'fh_old'}),
    );

    expect(await store.read(StoreKey.server), 'https://mine.example');
    expect(await store.read(StoreKey.token), isNull);
  });

  test(
    'a sign-in is taken only with its server, and only if it is one',
    () async {
      for (final kept in <Map<String, Object?>>[
        {'session': 'fh_abc'},
        {'server': 'not an address', 'session': 'fh_abc'},
        {'server': 'ftp://hoard.example', 'session': 'fh_abc'},
        {'server': 7, 'session': 'fh_abc'},
      ]) {
        final store = MemoryStore();

        await adoptOldAndroidApp(store, _Old(kept));

        expect(await store.read(StoreKey.server), isNull, reason: '$kept');
        expect(await store.read(StoreKey.token), isNull, reason: '$kept');
      }
      for (final session in <Object?>['', 'abc', 'fh_', 'fh_a b', 7, null]) {
        final store = MemoryStore();

        await adoptOldAndroidApp(
          store,
          _Old({'server': _server, 'session': session}),
        );

        expect(await store.read(StoreKey.server), _server);
        expect(await store.read(StoreKey.token), isNull, reason: '$session');
      }
    },
  );

  group('what the old app’s pages kept', () {
    const pages = {
      'fichoard.prefs': '{"shelf":"waiting","sort":"title"}',
      'fichoard.asked': '["ao3:7","ffn:9"]',
      'fichoard.ao3name': ' reader_on_ao3 ',
    };

    test('goes with the sign-in: how the hoard was shown, what not to ask '
        'about, and the name on Archive of Our Own', () async {
      final store = MemoryStore();
      final old = _Old({'server': _server, 'session': 'fh_abc'})..pages = pages;

      await adoptOldAndroidApp(store, old);

      expect(old.asked, [Uri.parse(_server)]);
      final view = HoardView.fromJson(await store.read(StoreKey.hoardView));
      expect(view.shelf, Shelf.waiting);
      expect(view.order, HoardOrder.title);
      expect(await store.read(StoreKey.asked), '["ao3:7","ffn:9"]');
      expect(await store.read(StoreKey.ao3Name), 'reader_on_ao3');
      expect(old.forgotten, 1);
    });

    test('is nobody’s without a sign-in: removed, not taken', () async {
      final store = MemoryStore();
      final old = _Old({'server': _server})..pages = pages;

      await adoptOldAndroidApp(store, old);

      expect(old.asked, [Uri.parse(_server)]);
      expect(old.pages, isEmpty);
      for (final key in [
        StoreKey.hoardView,
        StoreKey.asked,
        StoreKey.ao3Name,
      ]) {
        expect(await store.read(key), isNull, reason: key.name);
      }
    });

    test('is not asked for when this app has its own server already', () async {
      final store = MemoryStore({StoreKey.server: 'https://other.example'});
      final old = _Old({'server': _server, 'session': 'fh_abc'})..pages = pages;

      await adoptOldAndroidApp(store, old);

      expect(old.asked, isEmpty);
      expect(await store.read(StoreKey.hoardView), isNull);
    });

    test('a phone that will not give it up: the server, the sign-in and '
        'the reader view are taken all the same', () async {
      final store = MemoryStore();
      final old = _NoPages({
        'server': _server,
        'session': 'fh_abc',
        'reader.size': 21,
      });

      await adoptOldAndroidApp(store, old);

      expect(await store.read(StoreKey.server), _server);
      expect(await store.read(StoreKey.token), 'fh_abc');
      expect(await store.read(StoreKey.readerLook), isNotNull);
      expect(old.forgotten, 1);
    });
  });

  test('whatever goes wrong in it, the app starts', () async {
    final store = MemoryStore();

    await adoptOldAndroidApp(store, _Broken());

    for (final key in StoreKey.values) {
      expect(await store.read(key), isNull, reason: key.name);
    }
  });

  test('a phone that never had the old app: nothing happens', () async {
    final store = MemoryStore();
    final old = _Old({});

    await adoptOldAndroidApp(store, old);

    expect(old.forgotten, 0);
    for (final key in StoreKey.values) {
      expect(await store.read(key), isNull, reason: key.name);
    }
  });
}
