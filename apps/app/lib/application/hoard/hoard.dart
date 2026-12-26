import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/catalogue_repository.dart';
import 'package:fic_hoard/domain/discover/next_part.dart';
import 'package:fic_hoard/domain/discover/steering_repository.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/hoard/hoard_view.dart';
import 'package:fic_hoard/domain/hoard/importing.dart';
import 'package:fic_hoard/domain/work/series.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter/foundation.dart';

/// The reader's hoard as the app holds it: what the server last said, and
/// everything the reader can do to it.
///
/// Each action is a `Future` that completes when the server has answered
/// and the hoard here has taken the answer in. It completes with `false`,
/// having done nothing, when another action was still on its way (a second
/// press of a button is not a second request), and throws the server's
/// refusal as an [ApiFailure].
class Hoard extends ChangeNotifier {
  new({
    required this._fics,
    required this._steering,
    required this._store,
    this._catalogue,
    this._now = DateTime.now,
    this._onSignedOut,
    this._onChanged,
  });

  final HoardRepository _fics;
  final SteeringRepository _steering;
  final AppStore _store;

  /// Where the next part of a series is looked for when it is not in the
  /// hoard. Null: nowhere.
  final CatalogueRepository? _catalogue;
  final DateTime Function() _now;

  /// Told when the server says the sign-in is no longer good.
  final VoidCallback? _onSignedOut;

  /// Told when something about the shelves has changed: what is suggested
  /// from them is then out of date.
  final VoidCallback? _onChanged;

  /// The moment it is. Screens word their dates ("3 days ago") from this.
  DateTime get now => _now();

  /// Every fic in the hoard. Null until the server has first answered.
  List<Entry>? get entries => _entries;
  List<Entry>? _entries;

  /// Why the hoard could not be fetched, when it could not.
  ApiFailure? get problem => _problem;
  ApiFailure? _problem;

  /// True while the hoard is being fetched.
  bool get loading => _loading;
  bool _loading = false;

  /// How the reader has their hoard shown. A filter kept from before that
  /// no longer matches anything (the last fic of a fandom unhoarded) is
  /// off, not left hiding the hoard.
  HoardView get view {
    var view = _view;
    if (_entries == null) return view;
    // (Every shelf and no filter: none hides the fics put on top.)
    if (_hasOnTop) view = HoardView(order: view.order);
    if (view.fandom != null && !fandoms.contains(view.fandom)) {
      view = view.inFandom(null);
    }
    if (view.site != null && !sites.contains(view.site)) {
      view = view.onSite(null);
    }
    return view;
  }

  HoardView _view = const HoardView();

  /// What is typed in the hoard's search box. Not kept between runs.
  String get query => _query;
  String _query = '';

  Set<String> _asked = {};
  Set<String> _passed = {};
  bool _acting = false;

  /// Fetches the hoard, and what the device kept about how to show it.
  Future<void> load() async {
    _loading = true;
    _puts++;
    _changed();
    try {
      _view = HoardView.fromJson(await _store.read(StoreKey.hoardView));
      _asked = _readAsked(await _store.read(StoreKey.asked));
      _passed = _readAsked(await _store.read(StoreKey.seriesPassed));
      _entries = await _guarded(_fics.library);
      _problem = null;
      _settle();
      _settleHome();
    } on ApiFailure catch (e) {
      _problem = e;
    } finally {
      _loading = false;
      _changed();
    }
    await _lookForNext(again: true);
  }

  /// Fetches the hoard again without a word: what is shown stays until the
  /// answer is in, and a server that does not answer changes nothing. For
  /// when the reader comes back to the app, having read somewhere else.
  /// True when what came back was not what was held.
  Future<bool> refresh() async {
    final changed = await _refresh();
    // (Even when the hoard is as it was: the reader may have been on a
    // series' page, and the catalogue has its next part since.)
    if (_entries != null && !_disposed) await _lookForNext(again: true);
    return changed;
  }

  Future<bool> _refresh() async {
    final held = _entries;
    if (held == null || _loading || _acting || _refreshing) return false;
    _refreshing = true;
    final puts = _puts;
    try {
      final fetched = await _guarded(_fics.library);
      // Something was done here while the answer was on its way: what is
      // held is newer than what was fetched.
      // (Or the hoard was ended meanwhile: there is nobody left to tell.)
      if (_disposed ||
          puts != _puts ||
          _acting ||
          listEquals(fetched, _entries)) {
        return false;
      }
      _fetched(fetched, inOrder: true);
      _onChanged?.call();
      _changed();
      return true;
    } on ApiFailure {
      return false;
    } finally {
      _refreshing = false;
    }
  }

  bool _refreshing = false;

  // --- what arrives while the reader is part-way down the list -------------

  /// Whether the reader is part-way down the hoard's list, as its screen
  /// says with every scroll. While they are, a fic that arrives from
  /// somewhere else (hoarded on another device, or by the browser script)
  /// waits until it is asked for, and no fic changes its place: the list
  /// does not move under them.
  bool partWayDown = false;

  // The fics that have arrived and are not shown yet.
  Set<String> _waiting = const {};

  /// How many fics have arrived and wait to be shown, of those the hoard
  /// would list the way it is shown now.
  int get arrived => _waiting.isEmpty
      ? 0
      : view
            .apply(_entries ?? const [], query: _query)
            .where((e) => _waiting.contains(e.key))
            .length;

  /// Shows what has arrived, and puts every fic in its place again: the
  /// reader asked for it, or has gone to the hoard anew.
  void catchUp() {
    partWayDown = false;
    partWayDownHome = false;
    if (_waiting.isEmpty && !_unsettled && !_homeUnsettled) return;
    _settle();
    _settleHome();
    _changed();
    // (A part finished somewhere else counts as finished here from now.)
    unawaited(_lookForNext());
  }

  /// The same of Home, whose lists its screen shows one under the other.
  bool partWayDownHome = false;

  // The fics that something done somewhere else (a chapter posted, a fic
  // read on another device) would bring to Home, take from it or put in
  // another of its lists, while the reader is part-way down it: each as
  // Home still has it, and null for one that Home does not have.
  Map<String, Entry?> _asHomeHas = const {};

  // Whether Home's lists were left out of order, to keep still.
  bool _homeUnsettled = false;

  /// How many fics Home would show in another place, or shows nowhere
  /// yet, and wait to be asked for.
  int get homeArrived => _asHomeHas.length;

  // Whether something was fetched and left out of order, to keep still.
  bool _unsettled = false;

  /// Takes in the whole hoard as the server now has it; [inOrder], with
  /// every fic put in its place again. Not while the reader is part-way
  /// down a list that has something in it: then every fic stays where it
  /// is, and one that was not held waits ([arrived]).
  ///
  /// Home keeps still in the same way ([homeArrived]), but for the fics
  /// [acted] on: what the reader does there is shown.
  void _fetched(
    List<Entry> all, {
    required bool inOrder,
    Set<String> acted = const {},
  }) {
    final before = {for (final e in _entries ?? const <Entry>[]) e.key: e};
    final held = before.keys.toSet();
    final keepStill = partWayDown && shown.isNotEmpty;
    final homeStill = partWayDownHome && held.isNotEmpty;
    final offered = homeStill ? _offeredNext : const <String>{};
    _entries = all;
    if (homeStill) {
      final heldHome = _asHomeHas;
      // (What Home would offer with nothing held back.)
      _asHomeHas = const {};
      final toOffer = _offeredNext;
      final asHomeHas = <String, Entry?>{};
      for (final e in all) {
        if (acted.contains(e.key)) continue;
        final has = heldHome.containsKey(e.key)
            ? heldHome[e.key]
            : before[e.key];
        if (_onHome(has, offered) != _onHome(e, toOffer)) {
          asHomeHas[e.key] = has;
        }
      }
      _asHomeHas = asHomeHas;
      _homeUnsettled = true;
    } else if (inOrder) {
      _settleHome();
    }
    if (keepStill) {
      _waiting = {
        for (final e in all)
          if (_waiting.contains(e.key) || !held.contains(e.key)) e.key,
      };
      _unsettled = true;
    } else if (inOrder) {
      _settle();
    }
  }

  // How many times what is held has been changed here (by the reader, or
  // fetched afresh): a refresh asked for before then is out of date.
  int _puts = 0;

  // --- what the screens show ---------------------------------------------

  /// True for a fic with something new that the reader may still want:
  /// new chapters, or newly complete, and not finished with or dropped.
  static bool hasNews(Entry e) =>
      e.status != Shelf.dropped &&
      e.status != Shelf.finished &&
      (e.newChapters > 0 || e.newlyComplete);

  /// Fics with something new since the reader last looked.
  List<Entry> get news => _entries?.where(hasNews).toList() ?? const [];

  /// Those of them that Home shows: all, but those that came while the
  /// reader is part-way down it ([homeArrived]).
  List<Entry> get homeNews => _some(hasNews);

  /// Fics being read with chapters left, and no news (those are in
  /// [homeNews]: nothing is listed twice).
  List<Entry> get toContinue => _some(_isToContinue);

  static bool _isToContinue(Entry e) =>
      e.status == Shelf.reading && e.unreadChapters > 0 && !hasNews(e);

  /// True when something being read is listed under [homeNews] instead.
  bool get readingHasNews =>
      homeNews.any((e) => e.status == Shelf.reading && e.unreadChapters > 0);

  /// Finished within the last month with nothing said about it yet: the
  /// moment to ask "more like this?". Asked once.
  List<Entry> get justFinished => _some(_isJustFinished);

  bool _isJustFinished(Entry e) =>
      _finishedLately(e) && e.signal == null && !_asked.contains(e.key);

  bool _finishedLately(Entry e) {
    final finished = DateTime.tryParse(e.finishedAt ?? '');
    return e.status == Shelf.finished &&
        finished != null &&
        now.difference(finished).inDays <= 30;
  }

  // Which of Home's lists [e] is in: 0 for none of them. [next] are the
  // fics offered as the next part of a series.
  int _onHome(Entry? e, Set<String> next) => e == null
      ? 0
      : hasNews(e)
      ? 1
      : _isToContinue(e)
      ? 2
      : _isJustFinished(e)
      ? 3
      : next.contains(e.key)
      ? 4
      : 0;

  // The fics of the hoard Home offers as the next part of a series.
  Set<String> get _offeredNext => {
    for (final next in nextParts) ?next.hoarded?.key,
  };

  /// What comes next in each series the reader finished a part of within
  /// the last month. Not a part they have begun, read, dropped or set
  /// waiting, are not interested in, or chose not to be offered; nor one
  /// that [news] lists already.
  List<NextPart> get nextParts {
    final offered = <String>{};
    return [
      for (final step in _steps)
        if (_offer(step) case final next?)
          // (A fic that is next in two series is offered once.)
          if (offered.add(next.hoarded?.key ?? next.found?.key ?? next.key))
            next,
    ];
  }

  /// [step] as it is offered; null when it is not.
  NextPart? _offer(NextPart step) {
    if (step.hoarded case final next?) {
      return next.status == Shelf.toRead && !hasNews(next) ? step : null;
    }
    // Until the catalogue has been asked, nothing is said of a part that is
    // not in the hoard: that nobody has seen it would be taken back a
    // moment later.
    final all = _found;
    if (all == null) return null;
    final found = all[(step.part.id, step.position)];
    if (found == null) return step;
    return found.hidden
        ? null
        : NextPart(
            after: step.after,
            part: step.part,
            position: step.position,
            found: found,
          );
  }

  /// The step after each part finished lately, with the next part where
  /// the hoard has it.
  List<NextPart> get _steps => [
    for (final e in _some(_finishedLately))
      for (final part in e.work.details.series)
        if (part.position case final position?
            when !_passed.contains('${e.key} ${part.id}'))
          NextPart(
            after: e,
            part: part,
            position: position + 1,
            hoarded: _homeHas
                .where(
                  (other) => other.work.details.series.any(
                    (its) => its.id == part.id && its.position == position + 1,
                  ),
                )
                .firstOrNull,
          ),
  ];

  // The next parts the catalogue holds that the hoard does not, by series
  // and part. Null until it has been asked.
  Map<(String, int), Found>? _found;
  Set<(String, int)> _lookedFor = const {};
  int _looks = 0;

  /// Asks the catalogue for the next parts that are not in the hoard, when
  /// there are any: anew with [again], otherwise only when they are not
  /// the ones asked about last. A server that does not answer (or is from
  /// before it could say) changes nothing.
  Future<void> _lookForNext({bool again = false}) async {
    final catalogue = _catalogue;
    if (catalogue == null || _disposed) return;
    final wanted = {
      for (final step in _steps)
        if (step.hoarded == null) (step.part.id, step.position),
    };
    if (wanted.isEmpty || !again && setEquals(wanted, _lookedFor)) return;
    _lookedFor = wanted;
    final look = ++_looks;
    Map<(String, int), Found> found;
    try {
      final parts = await _guarded(catalogue.nextParts);
      found = {
        // (While Home keeps still, a part hoarded somewhere else meanwhile
        // stays on it as it was.)
        if (_homeUnsettled) ...?_found,
        for (final part in parts) (part.series, part.position): part.work,
      };
    } on ApiFailure {
      found = _found ?? const {};
    }
    if (look != _looks || _found != null && mapEquals(found, _found)) return;
    _found = found;
    _changed();
  }

  /// Stops offering the parts now in [nextParts].
  Future<void> passSeries() async {
    _passed = {..._passed, ...nextParts.map((next) => next.key)};
    _changed();
    await _keep(StoreKey.seriesPassed, _passed);
  }

  /// Hoards [next], a next part the hoard does not have, on To read.
  Future<bool> hoardNext(Found next) =>
      _act(() async => _put(await _fics.hoard(next.id)));

  /// The fics the hoard screen shows: all that match, but those that have
  /// arrived and wait to be asked for ([arrived]).
  /// Those put on top ([putOnTop]) come first.
  List<Entry> get shown {
    final all = _inPlace(
      view.apply(
        _waiting.isEmpty
            ? _entries ?? const []
            : [...?_entries?.where((e) => !_waiting.contains(e.key))],
        query: _query,
      ),
      _places,
    );
    if (_onTop.isEmpty) return all;
    return [
      ...all.where((e) => _onTop.contains(e.key)),
      ...all.where((e) => !_onTop.contains(e.key)),
    ];
  }

  /// How many of [shown], its first ones, were put on top.
  int get shownOnTop =>
      _onTop.isEmpty ? 0 : shown.where((e) => _onTop.contains(e.key)).length;

  Set<String> _onTop = const {};

  bool get _hasOnTop =>
      _onTop.isNotEmpty &&
      (_entries ?? const []).any((e) => _onTop.contains(e.key));

  /// Lists [fics] (`site:id`), which a notification named, before the rest
  /// of the hoard, all of it, whichever shelf and filters the reader last
  /// chose: those are kept, and are back once they choose another view or
  /// [putBack] these.
  void putOnTop(Iterable<String> fics) {
    _onTop = fics.toSet();
    _query = '';
    catchUp();
    _changed();
  }

  /// Puts the fics on top back in their places, and the hoard as the reader
  /// last had it.
  void putBack() {
    _onTop = const {};
    _settle();
    _changed();
  }

  /// How many fics are on [shelf] (null: in the whole hoard).
  int count(Shelf? shelf) => (_entries ?? const [])
      .where((e) => shelf == null || e.status == shelf)
      .length;

  /// Every fandom in the hoard, by name.
  List<String> get fandoms =>
      {...?_entries?.expand((e) => e.work.fandoms)}.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  /// The fandoms of the reader's fics (on [site] alone, where one is
  /// given), the one they keep most fics of first (then by name), at most
  /// [most] of them.
  List<String> fandomsOn(String? site, {int most = 6}) {
    final kept = <String, int>{};
    for (final e in _entries ?? const <Entry>[]) {
      if (site != null && e.work.site != site) continue;
      for (final fandom in e.work.fandoms) {
        kept[fandom] = (kept[fandom] ?? 0) + 1;
      }
    }
    return (kept.keys.toList()..sort(
          (a, b) => kept[a] != kept[b]
              ? kept[b]!.compareTo(kept[a]!)
              : a.toLowerCase().compareTo(b.toLowerCase()),
        ))
        .take(most)
        .toList();
  }

  /// Every site the hoard has fics from.
  List<String> get sites => {...?_entries?.map((e) => e.work.site)}.toList();

  // The fics as Home has them: without what waits to be shown there.
  List<Entry> get _homeHas => [
    for (final e in _entries ?? const <Entry>[])
      ?_asHomeHas.containsKey(e.key) ? _asHomeHas[e.key] : e,
  ];

  // Those of them that pass [test].
  List<Entry> _some(bool Function(Entry) test) =>
      _inPlace(_homeHas.where(test).toList()..sort(byRecent), _recentPlaces);

  // Where each fic stood when the screens were last put in order: in the
  // hoard's order, and most recently read first. A fic the reader acts on
  // keeps its place (marking a chapter read does not send its card to the
  // top from under their hand) until the hoard is fetched, searched or
  // shown another way. A fic hoarded since has no place yet: it is first.
  Map<String, int> _places = const {};
  Map<String, int> _recentPlaces = const {};

  void _settle() {
    // (Everything in its place: nothing waits to be shown.)
    _waiting = const {};
    _unsettled = false;
    final entries = _entries ?? const <Entry>[];
    _places = _placesOf(view.unfiltered.onShelf(null).apply(entries));
  }

  void _settleHome() {
    _asHomeHas = const {};
    _homeUnsettled = false;
    _recentPlaces = _placesOf([...?_entries]..sort(byRecent));
  }

  static Map<String, int> _placesOf(List<Entry> ordered) => {
    for (final (place, e) in ordered.indexed) e.key: place,
  };

  static List<Entry> _inPlace(List<Entry> ordered, Map<String, int> places) {
    // [ordered] is already in the order asked for: that decides between
    // fics that have no place yet.
    final asked = {for (final (at, e) in ordered.indexed) e.key: at};
    return ordered..sort((a, b) {
      final byPlace = (places[a.key] ?? -1).compareTo(places[b.key] ?? -1);
      return byPlace != 0 ? byPlace : asked[a.key]!.compareTo(asked[b.key]!);
    });
  }

  // --- how it is shown ------------------------------------------------------

  /// Shows the hoard as [view], and keeps that for the next run.
  Future<void> show(HoardView view) async {
    _view = view;
    _onTop = const {};
    _settle();
    _settleHome();
    _changed();
    await _store.write(StoreKey.hoardView, view.toJson());
  }

  void search(String query) {
    _query = query;
    _settle();
    _settleHome();
    _changed();
  }

  /// Does not ask "more like this?" about [fics] of [justFinished] again.
  Future<void> stopAsking(Iterable<Entry> fics) async {
    _asked = {..._asked, ...fics.map((e) => e.key)};
    _changed();
    await _keep(StoreKey.asked, _asked);
  }

  Future<void> _keep(StoreKey key, Set<String> said) {
    // The newest 500: a list that only grows is not kept for ever.
    final kept = said.toList();
    return _store.write(
      key,
      jsonEncode(kept.sublist(kept.length > 500 ? kept.length - 500 : 0)),
    );
  }

  // --- what the reader does -------------------------------------------------

  /// Hoards the fic at the link in [text] (a share often carries a title
  /// with the link somewhere in it), on [shelf]. A fic already hoarded is
  /// left exactly as it is: `had` says so. Null: another action was on its
  /// way.
  Future<({Entry entry, bool had})?> add(String text, Shelf shelf) async {
    ({Entry entry, bool had})? result;
    await _act(() async {
      final link =
          RegExp(r'https?://\S+').firstMatch(text)?.group(0) ?? text.trim();
      // First without a shelf: that adds a new fic and leaves one already
      // hoarded exactly as it is.
      var entry = await _fics.hoard(WorkRef.url(link));
      final had = _entries?.any((e) => e.key == entry.key) ?? false;
      if (!had && entry.status != shelf) {
        entry = await _fics.move(entry.work.id, shelf);
      }
      _put(entry);
      result = (entry: entry, had: had);
    });
    return result;
  }

  /// Asks the server what bringing [found] in would do. Nothing changes.
  Future<ImportCheck> checkList(FoundWorks found) => _guarded(() async {
    final fresh = <String>{};
    final have = <String>{};
    var unsupported = 0;
    for (final part in found.parts) {
      final preview = await _fics.previewImport(part);
      fresh.addAll(preview.fresh);
      have.addAll(preview.have);
      unsupported += preview.unsupportedCount;
    }
    return ImportCheck(fresh: fresh, have: have, unsupportedCount: unsupported);
  });

  /// Brings [found] into the hoard: an export's fics on the shelves they
  /// come with, a list's on [shelf]. It only adds. Answers how many came
  /// in; null: another action was on its way.
  Future<int?> bringIn(FoundWorks found, Shelf shelf) async {
    int? added;
    await _act(() async {
      var count = 0;
      try {
        for (final part in found.parts) {
          final done = await _fics.importWorks(
            part,
            shelf: found.export ? null : shelf,
          );
          count += done.added;
        }
      } finally {
        // A long list goes in pieces: whatever came in before a refusal
        // is in the hoard, and is shown.
        try {
          _entries = await _fics.library();
          _settle();
          _settleHome();
        } on ApiFailure {
          // What is shown stays as it was.
        }
      }
      added = count;
    });
    return added;
  }

  /// Says the reader has reached [chapter]. Going back needs [reread].
  Future<bool> reach(Entry e, int chapter, {bool reread = false}) => _act(
    () async =>
        _put(await _fics.progress(e.work.id, chapter: chapter, reread: reread)),
  );

  Future<bool> move(Entry e, Shelf shelf) =>
      _act(() async => _put(await _fics.move(e.work.id, shelf)));

  Future<bool> rate(Entry e, int? rating) =>
      _act(() async => _put(await _fics.rate(e.work.id, rating)));

  Future<bool> annotate(Entry e, String? note) =>
      _act(() async => _put(await _fics.annotate(e.work.id, note)));

  Future<bool> unhoard(Entry e) => _act(() async {
    await _fics.unhoard(e.work.id);
    _entries = [...?_entries?.where((held) => held.key != e.key)];
  });

  /// Stops showing [e] (or, without it, everything) as new. The fics stay.
  Future<bool> markSeen([Entry? e]) => _act(() async {
    // (All that Home shows: not what came since, which nobody has seen.)
    final seen = e != null ? [e] : homeNews;
    final all = e == null && _asHomeHas.isEmpty;
    await _fics.markSeen(works: all ? null : [for (final e in seen) e.work.id]);
    _fetched(
      await _fics.library(),
      inOrder: false,
      acted: {for (final e in seen) e.key},
    );
  });

  Future<bool> steer(Entry e, Steer? signal) =>
      _act(() async => _steered(e, await _steering.steer(e.work.id, signal)));

  Future<bool> steerBy(Entry e, List<String> aspects) => _act(
    () async => _steered(e, await _steering.steerBy(e.work.id, aspects)),
  );

  void _steered(Entry e, Steering said) {
    final held = _entries?.where((h) => h.key == e.key).firstOrNull ?? e;
    _put(held.copyWith(signal: said.signal, aspects: said.aspects));
  }

  /// Takes in what the server now says about one fic.
  void _put(Entry entry) {
    _puts++;
    final entries = [...?_entries];
    final at = entries.indexWhere((e) => e.key == entry.key);
    if (at < 0) {
      entries.insert(0, entry);
    } else {
      entries[at] = entry;
    }
    _entries = entries;
    // (What the reader does to a fic here is shown: it does not wait.)
    if (_waiting.contains(entry.key)) {
      _waiting = {..._waiting}..remove(entry.key);
    }
    if (_asHomeHas.containsKey(entry.key)) {
      _asHomeHas = {..._asHomeHas}..remove(entry.key);
    }
  }

  /// Takes in a fic hoarded somewhere else in the app (from Discover).
  void adopt(Entry entry) {
    _put(entry);
    _onChanged?.call();
    _changed();
    unawaited(_lookForNext());
  }

  /// What was said about the fic called [key] has been taken back
  /// somewhere else in the app.
  void unsteered(String key) {
    final held = _entries?.where((e) => e.key == key).firstOrNull;
    if (held == null) return;
    _put(held.copyWith(signal: null, aspects: const []));
    _changed();
  }

  Future<bool> _act(Future<void> Function() action) async {
    if (_acting) return false;
    _acting = true;
    // Whatever it does to what is held (unhoarding takes a fic out, marking
    // seen fetches it all again), an answer asked for before it is older.
    _puts++;
    try {
      await _guarded(action);
      if (!_disposed) _onChanged?.call();
      return true;
    } finally {
      _acting = false;
      _changed();
      // (A part finished just now has a next one to look for. What was
      // done is done: it does not wait for that.)
      if (!_disposed) unawaited(_lookForNext());
    }
  }

  // Ended (the reader signed out) while the server was still answering:
  // what it answers is told to nobody.
  void _changed() {
    if (!_disposed) notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<T> _guarded<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on ApiError catch (e) {
      if (e.signedOut) _onSignedOut?.call();
      rethrow;
    }
  }

  static Set<String> _readAsked(String? kept) {
    try {
      return {...(jsonDecode(kept ?? '[]') as List).whereType<String>()};
    } on Object {
      // A damaged list is an empty one.
      return {};
    }
  }
}
