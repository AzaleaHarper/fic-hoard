import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/reader/site_names_repository.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/work/names.dart';

/// What was found of a fandom's page on FanFiction.Net: its address
/// (`page`), or that it has none (`answered`, and no `page`); or nothing
/// found out, the site not answering (`tooOften`: it would not, saying it
/// is asked too often).
typedef FfnFandomPage = ({Uri? page, bool answered, bool tooOften});

/// Where FanFiction.Net lists a fandom's fics (`/cartoon/Owl-House/`), and
/// what that page's form offers to narrow its list by that is the fandom's
/// own: its languages and characters, each with its code there.
///
/// Asked of the server first ([SiteNamesRepository]): what any device
/// signed in to it has read on the site, for every fandom. What it has not
/// had is read on the site, out of sight on the device as Browse reads the
/// sites (a section's list of fandoms, such as /cartoon/, at a time), and
/// told to it. Where the server cannot be asked (none answers, or one older
/// than this app), the site is read all the same, and the pages found are
/// remembered on the device.
class FfnFandoms {
  new(this._lister, {this._names, this._store});

  final SiteLister _lister;
  final SiteNamesRepository? _names;
  final AppStore? _store;

  // Each fandom's page as found since the app started, by the fandom's one
  // name ([fandomKey]): null for one with none.
  final _found = <String, Uri?>{};

  // The sections' lists read since the app started, or being read, by
  // section: one read for all who want it.
  final _reading = <String, Future<SitePage?>>{};

  // The same lists, as each fandom's page by its one name and by its first
  // title alone ([firstTitleKey]).
  final _sections = <String, Map<String, Uri>>{};

  // What was found on this device before, by the fandom's one name: its
  // page's address, or empty when it has none.
  Map<String, String>? _kept;

  // What each fandom's form offers, by the fandom's one name: as found
  // since the app started; and what the server has of it, as far as this
  // device knows.
  final _offered = <String, ListChoices>{};
  final _told = <String, ListChoices>{};

  /// FanFiction.Net's page of [fandom] (a name as any site writes it).
  Future<FfnFandomPage> pageOf(String fandom) async {
    final key = fandomKey(fandom);
    if (_found.containsKey(key)) return _answer(_found[key]);
    if (_names case final names?) {
      if (await _asked(names, fandom, key) case final asked?) return asked;
    }
    final kept = _kept ??= await _load();
    if (kept[key] case final address?) {
      return _answer(
        _found[key] = address.isEmpty ? null : Uri.tryParse(address),
      );
    }
    for (final section in ffnSections(fandom)) {
      final read = await _section(section);
      if (read is! FandomsPage) return _unanswered(read);
      if ((_sections[section] ??= _fandoms(read))[key] case final page?) {
        return await _foundNow(key, page);
      }
    }
    return await _foundNow(key, null);
  }

  /// What the server says of [fandom]'s page, the sections it has not had
  /// read on the site and told to it first; null where it cannot be asked.
  Future<FfnFandomPage?> _asked(
    SiteNamesRepository names,
    String fandom,
    String key,
  ) async {
    final sections = ffnSections(fandom);
    try {
      // (Each section once, and once more to be told where it is: a server
      // that asks for more is not followed.)
      for (var turn = 0; turn <= sections.length; turn++) {
        switch (await names.ffnFandom(fandom, sections)) {
          case FfnFandomAt(:final page, :final choices):
            if (choices != null) _offered[key] = _told[key] = choices;
            return await _foundNow(key, page);
          case FfnFandomNowhere():
            return await _foundNow(key, null);
          case FfnSectionToRead(:final section):
            final read = await _section(section);
            if (read is! FandomsPage) return _unanswered(read);
            await names.ffnListed(section, read.fandoms);
        }
      }
    } on ApiFailure {
      // (Looked for on the device instead.)
    }
    return null;
  }

  /// [section]'s list of fandoms: as read since the app started, or read
  /// now. Anything else when the site does not give it (null: a list with
  /// no fandoms in it).
  Future<SitePage?> _section(String section) async {
    final reading = _reading.putIfAbsent(
      section,
      () => _lister.read(ffnSection(section)),
    );
    final page = await reading;
    if (page is FandomsPage && page.fandoms.isNotEmpty) return page;
    // (One the site did not give is read again when next wanted. Nor is a
    // list with no fandoms in it believed: every section has some, and the
    // server would take it that this one has none, for every device.)
    _reading.removeWhere((_, read) => read == reading);
    return page is FandomsPage ? null : page;
  }

  /// What [fandom]'s page offers in its form that is the fandom's own: its
  /// languages and characters, with their codes, as the server or the page
  /// last said. Null before either has.
  Future<ListChoices?> choicesOf(String fandom) async =>
      _offered[fandomKey(fandom)];

  /// Takes it that [fandom]'s page offered [choices] (the same in each of
  /// its pages, whatever it was narrowed by), and tells the server, where
  /// it does not have it. That it offered none is taken too, so that it is
  /// not read again for them; but a page that offers none does not take
  /// the place of one that did.
  Future<void> offered(String fandom, ListChoices choices) async {
    final key = fandomKey(fandom);
    final kept = choices.isEmpty ? _offered[key] ?? choices : choices;
    _offered[key] = kept;
    if (_told[key] case final told? when _same(told, kept)) return;
    if ((_names, _found[key]) case (final names?, final page?)) {
      try {
        await names.ffnOffered(page, kept);
        _told[key] = kept;
      } on ApiFailure {
        // (Told when one of its pages is read again.)
      }
    }
  }

  static bool _same(ListChoices one, ListChoices other) =>
      jsonEncode(one.toJson()) == jsonEncode(other.toJson());

  static FfnFandomPage _answer(Uri? page) =>
      (page: page, answered: true, tooOften: false);

  static FfnFandomPage _unanswered(SitePage? read) =>
      (page: null, answered: false, tooOften: read is TooOften);

  /// [page] (null: none) is where [key]'s fandom is: so while the app runs,
  /// and on the device for when the server cannot be asked.
  Future<FfnFandomPage> _foundNow(String key, Uri? page) async {
    _found[key] = page;
    final kept = _kept ??= await _load();
    final address = page?.toString() ?? '';
    if (kept[key] != address) {
      kept[key] = address;
      await _store?.write(StoreKey.ffnFandoms, jsonEncode(kept));
    }
    return _answer(page);
  }

  /// The fandoms [page] lists, by their one names, and by their first
  /// titles alone ("Gundam Wing/AC" is "Gundam Wing" elsewhere).
  static Map<String, Uri> _fandoms(FandomsPage page) {
    final found = <String, Uri>{};
    for (final (:name, :address) in page.fandoms) {
      found.putIfAbsent(fandomKey(name), () => address);
      if (firstTitleKey(name) case final first?) {
        found.putIfAbsent(first, () => address);
      }
    }
    return found;
  }

  Future<Map<String, String>> _load() async {
    final kept = await _store?.read(StoreKey.ffnFandoms);
    if (kept == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(kept) as Map<String, dynamic>).entries)
          if (value is String) key: value,
      };
    } on Object {
      return {};
    }
  }
}
