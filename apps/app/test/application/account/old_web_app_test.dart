// A reader of the web app before this one opens this one: what the old app
// kept in the browser is taken over, and then removed from the browser.

import 'dart:convert';

import 'package:fic_hoard/application/account/old_web_app.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_view.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _Browser implements BrowserKept {
  new(this.kept);

  final Map<String, String> kept;

  @override
  String? read(String name) => kept[name];

  @override
  void remove(String name) => kept.remove(name);
}

/// A store that will not keep anything.
class _Refusing implements AppStore {
  @override
  Future<String?> read(StoreKey key) async => null;

  @override
  Future<void> write(StoreKey key, String? value) async =>
      throw StateError('not here');
}

void main() {
  late MemoryStore store;

  setUp(() => store = MemoryStore());

  Future<HoardView> viewFrom(Map<String, Object?> prefs) async {
    final browser = _Browser({
      'fichoard.token': 'old-sign-in',
      'fichoard.prefs': jsonEncode(prefs),
    });
    await adoptOldWebApp(store, browser);
    return HoardView.fromJson(await store.read(StoreKey.hoardView));
  }

  test('the sign-in, the view of the hoard, what not to ask about and the '
      'AO3 name are taken over, and nothing is left in the browser', () async {
    final browser = _Browser({
      'fichoard.token': 'old-sign-in',
      'fichoard.prefs': jsonEncode({
        'shelf': 'to_read',
        'done': 'complete',
        'fandom': 'Sherlock Holmes',
        'site': 'ao3',
        'sort': 'stale',
      }),
      'fichoard.asked': '["ao3:777","ffn:12"]',
      'fichoard.ao3name': ' quillfeather ',
      'something.else': 'not ours',
    });

    await adoptOldWebApp(store, browser);

    expect(await store.read(StoreKey.token), 'old-sign-in');
    final view = HoardView.fromJson(await store.read(StoreKey.hoardView));
    expect(view.shelf, Shelf.toRead);
    expect(view.completion, Completion.complete);
    expect(view.fandom, 'Sherlock Holmes');
    expect(view.site, 'ao3');
    expect(view.order, HoardOrder.oldestUpdate);
    expect(await store.read(StoreKey.asked), '["ao3:777","ffn:12"]');
    expect(await store.read(StoreKey.ao3Name), 'quillfeather');
    expect(browser.kept, {'something.else': 'not ours'});
  });

  test('every shelf and every order has its name in this app', () async {
    const shelves = {
      'all': null,
      'reading': Shelf.reading,
      'to_read': Shelf.toRead,
      'waiting': Shelf.waiting,
      'finished': Shelf.finished,
      'dropped': Shelf.dropped,
    };
    for (final MapEntry(key: old, value: now) in shelves.entries) {
      store = MemoryStore();
      expect((await viewFrom({'shelf': old})).shelf, now, reason: old);
    }
    const orders = {
      'recent': HoardOrder.recentlyRead,
      'updated': HoardOrder.newestUpdate,
      'stale': HoardOrder.oldestUpdate,
      'unread': HoardOrder.mostUnread,
      'shortest': HoardOrder.shortest,
      'longest': HoardOrder.longest,
      'title': HoardOrder.title,
    };
    expect(orders.values.toSet(), HoardOrder.values.toSet());
    for (final MapEntry(key: old, value: now) in orders.entries) {
      store = MemoryStore();
      expect((await viewFrom({'sort': old})).order, now, reason: old);
    }
    const done = {
      'all': Completion.any,
      'complete': Completion.complete,
      'wip': Completion.inProgress,
    };
    for (final MapEntry(key: old, value: now) in done.entries) {
      store = MemoryStore();
      expect((await viewFrom({'done': old})).completion, now, reason: old);
    }
  });

  test('the old app\'s own "nothing chosen" is nothing chosen here', () async {
    final view = await viewFrom({
      'shelf': 'all',
      'done': 'all',
      'fandom': '',
      'site': '',
      'sort': 'recent',
    });

    expect(view.toJson(), const HoardView().toJson());
  });

  test('a sign-in this app already has is not replaced, and the old one is '
      'still removed from the browser', () async {
    await store.write(StoreKey.token, 'this-apps-own');
    await store.write(StoreKey.hoardView, '{"shelf":"finished"}');
    final browser = _Browser({
      'fichoard.token': 'old-sign-in',
      'fichoard.prefs': '{"shelf":"dropped"}',
      'fichoard.asked': '["ao3:1"]',
    });

    await adoptOldWebApp(store, browser);

    expect(await store.read(StoreKey.token), 'this-apps-own');
    expect(await store.read(StoreKey.hoardView), '{"shelf":"finished"}');
    expect(await store.read(StoreKey.asked), isNull);
    expect(browser.kept, isEmpty);
  });

  test("what the old app kept without a sign-in is nobody's: removed, not "
      'taken', () async {
    final browser = _Browser({
      'fichoard.prefs': '{"shelf":"dropped"}',
      'fichoard.ao3name': 'someone',
    });

    await adoptOldWebApp(store, browser);

    for (final key in StoreKey.values) {
      expect(await store.read(key), isNull, reason: key.name);
    }
    expect(browser.kept, isEmpty);
  });

  test('what is damaged is left out, and the sign-in still taken', () async {
    final browser = _Browser({
      'fichoard.token': 'old-sign-in',
      'fichoard.prefs': '{not json',
      'fichoard.asked': '{"not":"a list"}',
      'fichoard.ao3name': '   ',
    });

    await adoptOldWebApp(store, browser);

    expect(await store.read(StoreKey.token), 'old-sign-in');
    expect(await store.read(StoreKey.hoardView), isNull);
    expect(await store.read(StoreKey.asked), isNull);
    expect(await store.read(StoreKey.ao3Name), isNull);
    expect(browser.kept, isEmpty);
  });

  test('whatever goes wrong in it, the app starts: a browser that will '
      'not keep the sign-in', () async {
    final browser = _Browser({'fichoard.token': 'old-sign-in'});

    await adoptOldWebApp(_Refusing(), browser);

    // (Not removed: it may be taken over another time.)
    expect(browser.kept, {'fichoard.token': 'old-sign-in'});
  });

  test('a browser that never had the old app is left as it is', () async {
    final browser = _Browser({'something.else': 'not ours'});

    await adoptOldWebApp(store, browser);

    for (final key in StoreKey.values) {
      expect(await store.read(key), isNull, reason: key.name);
    }
    expect(browser.kept, {'something.else': 'not ours'});
  });
}
