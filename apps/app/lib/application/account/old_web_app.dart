import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_view.dart';

/// What a browser keeps for a page between visits, by name.
abstract interface class BrowserKept {
  String? read(String name);

  void remove(String name);
}

/// The names the web app before this one kept things under in the browser.
const ({String ao3Name, String asked, String prefs, String token})
oldWebAppNames = (
  token: 'fichoard.token',
  prefs: 'fichoard.prefs',
  asked: 'fichoard.asked',
  ao3Name: 'fichoard.ao3name',
);

/// A reader who used the web app before this one opens this one for the
/// first time: their sign-in, how they had their hoard shown, and what
/// they asked not to be asked again are taken over, so that nothing
/// changes for them but the app. What the old app kept is then removed
/// from the browser: a sign-in left lying there would outlive signing out.
///
/// Nothing is taken over when this app already has a sign-in of its own.
/// Whatever goes wrong in it, the app starts: someone whose old sign-in
/// could not be taken over signs in again.
Future<void> adoptOldWebApp(AppStore store, BrowserKept browser) async {
  try {
    await _adopt(store, browser);
  } on Object {
    // (Nothing to say it to: the app has not started.)
  }
}

Future<void> _adopt(AppStore store, BrowserKept browser) async {
  const names = oldWebAppNames;
  final token = browser.read(names.token);
  if (token != null &&
      token.isNotEmpty &&
      await store.read(StoreKey.token) == null) {
    await store.write(StoreKey.token, token);
    await adoptOldPages(store, {
      for (final name in [names.prefs, names.asked, names.ao3Name])
        name: browser.read(name),
    });
  }
  [
    names.token,
    names.prefs,
    names.asked,
    names.ao3Name,
  ].forEach(browser.remove);
}

/// What the old app's pages kept in the browser beside the sign-in
/// ([kept], by the names in [oldWebAppNames]), as this app keeps it: how
/// the hoard was shown, what not to be asked about again, and the
/// reader's name on Archive of Our Own. For the reader whose sign-in is
/// taken over: nothing this app already has is replaced.
Future<void> adoptOldPages(AppStore store, Map<String, String?> kept) async {
  const names = oldWebAppNames;
  final ao3 = kept[names.ao3Name]?.trim() ?? '';
  final theirs = {
    StoreKey.hoardView: _view(kept[names.prefs])?.toJson(),
    StoreKey.asked: _asked(kept[names.asked]),
    StoreKey.ao3Name: ao3.isEmpty ? null : ao3,
  };
  for (final MapEntry(:key, :value) in theirs.entries) {
    if (value != null && await store.read(key) == null) {
      await store.write(key, value);
    }
  }
}

const Map<String, Shelf> _shelves = {
  'reading': Shelf.reading,
  'to_read': Shelf.toRead,
  'waiting': Shelf.waiting,
  'finished': Shelf.finished,
  'dropped': Shelf.dropped,
};

const Map<String, HoardOrder> _orders = {
  'recent': HoardOrder.recentlyRead,
  'updated': HoardOrder.newestUpdate,
  'stale': HoardOrder.oldestUpdate,
  'unread': HoardOrder.mostUnread,
  'shortest': HoardOrder.shortest,
  'longest': HoardOrder.longest,
  'title': HoardOrder.title,
};

/// How the old app wrote down how the hoard was shown, as this one does.
/// Null when there is nothing usable: the hoard is then shown as to anyone
/// new.
HoardView? _view(String? prefs) {
  try {
    final kept = jsonDecode(prefs ?? '') as Map<String, dynamic>;
    String? text(String key) {
      final value = kept[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    return HoardView(
      shelf: _shelves[text('shelf')],
      completion: switch (text('done')) {
        null || 'all' => Completion.any,
        'complete' => Completion.complete,
        _ => Completion.inProgress,
      },
      fandom: text('fandom'),
      site: text('site'),
      order: _orders[text('sort')] ?? HoardOrder.recentlyRead,
    );
  } on Object {
    return null;
  }
}

/// The fics not to be asked about: the same list in both apps, taken only
/// if it is one.
String? _asked(String? kept) {
  try {
    final list = (jsonDecode(kept ?? '') as List).whereType<String>().toList();
    return list.isEmpty ? null : jsonEncode(list);
  } on Object {
    return null;
  }
}
