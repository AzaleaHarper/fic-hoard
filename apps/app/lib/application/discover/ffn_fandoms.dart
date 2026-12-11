import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/work/names.dart';

/// What was found of a fandom's page on FanFiction.Net: its address
/// (`page`), or that it has none (`answered`, and no `page`); or nothing
/// found out, the site not answering (`tooOften`: it would not, saying it
/// is asked too often).
typedef FfnFandomPage = ({Uri? page, bool answered, bool tooOften});

/// Where FanFiction.Net lists a fandom's fics (`/cartoon/Owl-House/`):
/// found in its own lists of fandoms, a section at a time (`/cartoon/`),
/// read out of sight on the device as Browse reads the sites. What is
/// found is remembered on the device, so a fandom is looked for once.
class FfnFandoms {
  new(this._lister, {this._store});

  final SiteLister _lister;
  final AppStore? _store;

  // The sections read since the app started: each fandom's page, by its
  // one name ([fandomKey]).
  final _sections = <String, Map<String, Uri>>{};

  // What was found before, by the fandom's one name: its page's address,
  // or empty when it has none.
  Map<String, String>? _kept;

  // What each fandom's page offered in its form that is its own, by the
  // fandom's one name, the one last seen last.
  Map<String, ListChoices>? _offered;

  /// How many fandoms' choices are remembered: those last browsed. (A
  /// fandom's characters can be some hundreds.)
  static const mostRemembered = 20;

  /// FanFiction.Net's page of [fandom] (a name as any site writes it).
  Future<FfnFandomPage> pageOf(String fandom) async {
    final key = fandomKey(fandom);
    final kept = _kept ??= await _load();
    if (kept[key] case final address?) {
      return (
        page: address.isEmpty ? null : Uri.tryParse(address),
        answered: true,
        tooOften: false,
      );
    }
    for (final section in ffnSections(fandom)) {
      var listed = _sections[section];
      if (listed == null) {
        final page = await _lister.read(ffnSection(section));
        if (page is! FandomsPage) {
          return (page: null, answered: false, tooOften: page is TooOften);
        }
        listed = _sections[section] = _fandoms(page);
      }
      if (listed[key] case final page?) {
        await _remember(key, '$page');
        return (page: page, answered: true, tooOften: false);
      }
    }
    await _remember(key, '');
    return (page: null, answered: true, tooOften: false);
  }

  /// What [fandom]'s page offers in its form that is the fandom's own: its
  /// languages and characters, with their codes, as last seen there. Null
  /// before its page was read.
  Future<ListChoices?> choicesOf(String fandom) async =>
      (_offered ??= await _loadOffered())[fandomKey(fandom)];

  /// Remembers that [fandom]'s page offered [choices] (the same in each of
  /// its pages, whatever it was narrowed by). That it offered none is
  /// remembered too, so that it is not read again for them; but a page
  /// that offers none does not take the place of one that did.
  Future<void> offered(String fandom, ListChoices choices) async {
    final offered = _offered ??= await _loadOffered();
    final key = fandomKey(fandom);
    final kept = choices.isEmpty ? offered[key] ?? choices : choices;
    // (Written again only when something changed: what it offers, or
    // which was seen last.)
    if (offered.isNotEmpty &&
        offered.keys.last == key &&
        jsonEncode(offered[key]!.toJson()) == jsonEncode(kept.toJson())) {
      return;
    }
    // The one last seen goes last; only so many are kept.
    offered
      ..remove(key)
      ..[key] = kept;
    while (offered.length > mostRemembered) {
      offered.remove(offered.keys.first);
    }
    await _store?.write(
      StoreKey.ffnChoices,
      jsonEncode({
        for (final MapEntry(:key, :value) in offered.entries)
          key: value.toJson(),
      }),
    );
  }

  /// The fandoms [page] lists, by their one names.
  Map<String, Uri> _fandoms(FandomsPage page) {
    final found = <String, Uri>{};
    for (final (:name, :address) in page.fandoms) {
      found.putIfAbsent(fandomKey(name), () => address);
      // "Gundam Wing/AC": a second title after the stroke; other sites may
      // use the first alone. (One in another alphabet, "Overlord/オーバー
      // ロード", the fandom's one name already leaves out.)
      final slash = name.indexOf('/');
      if (slash > 0) {
        found.putIfAbsent(fandomKey(name.substring(0, slash)), () => address);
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

  Future<Map<String, ListChoices>> _loadOffered() async {
    final kept = await _store?.read(StoreKey.ffnChoices);
    if (kept == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(kept) as Map<String, dynamic>).entries)
          if (value is Map<String, dynamic>) key: ListChoices.fromJson(value),
      };
    } on Object {
      return {};
    }
  }

  Future<void> _remember(String key, String address) async {
    _kept![key] = address;
    await _store?.write(StoreKey.ffnFandoms, jsonEncode(_kept));
  }
}
