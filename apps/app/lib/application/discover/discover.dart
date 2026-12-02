import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/catalogue_repository.dart';
import 'package:fic_hoard/domain/discover/steering_repository.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:flutter/foundation.dart';

/// Discover's two lists.
enum DiscoverView {
  /// Fics suggested for what they share with the reader's shelves.
  forYou,

  /// The whole catalogue, searched and filtered.
  browse,
}

/// One of Discover's lists: fics the reader does not have, fetched a page
/// at a time as the reader nears its end.
class FoundList {
  /// The fics fetched so far, as the reader has left them: a suggestion
  /// hoarded or steered stays where it is, changed.
  List<Suggestion> items = const [];

  /// How many fics the server has for this list.
  int total = 0;

  /// For you: how many fics the server has seen at all.
  int catalogue = 0;

  /// Browse: how many fics match and are in the hoard already.
  int inLibrary = 0;

  /// True once a first page has been fetched: until then an empty list is
  /// not "there is nothing".
  bool loaded = false;

  /// True while a page is on its way.
  bool loading = false;

  /// True while the list is being fetched from its start again (another
  /// search, another order) and what it holds is still what was fetched
  /// before.
  bool again = false;

  /// True when the server has no more of it.
  bool done = false;

  /// Why the last page could not be fetched. The list waits to be asked
  /// again: it never tries by itself.
  ApiFailure? failed;

  /// True when the shelves have changed since it was fetched: it is fetched
  /// again at the next visit.
  bool stale = false;

  /// True when the reader has steered since it was fetched: what is
  /// suggested may have changed, and "Refresh" is offered.
  bool steered = false;

  // How far into the server's list the next page starts.
  int _fetched = 0;

  // Each request takes a number: an answer overtaken by a later request
  // is dropped.
  int _turn = 0;

  // How many times the shelves have changed under it: an answer asked for
  // before the last change is out of date when it arrives.
  int _changes = 0;

  /// True when there is more to fetch and nothing in the way of fetching.
  bool get wantsMore => loaded && !loading && !done && failed == null && !stale;
}

/// Finding fics: what is suggested, what is in the catalogue, and what the
/// reader has said to steer both. Kept while the reader moves between
/// places, so that coming back shows what was there.
class Discover extends ChangeNotifier {
  new({
    required this._catalogue,
    required this._steering,
    required this._fics,
    required this._hoard,
    this._onSignedOut,
    this.pageSize = 20,
  });

  final CatalogueRepository _catalogue;
  final SteeringRepository _steering;
  final HoardRepository _fics;
  final Hoard _hoard;
  final void Function()? _onSignedOut;

  /// How many fics are asked for at a time.
  final int pageSize;

  final Map<DiscoverView, FoundList> _lists = {
    DiscoverView.forYou: FoundList(),
    DiscoverView.browse: FoundList(),
  };

  FoundList list(DiscoverView view) => _lists[view]!;

  /// What Browse is asked for.
  BrowseQuery get query => _query;
  BrowseQuery _query = const BrowseQuery();

  /// The fandoms Browse can be narrowed to. Empty until fetched.
  List<Fandom> get fandoms => _fandoms;
  List<Fandom> _fandoms = const [];
  bool _fandomsLoaded = false;

  /// Everything the reader has said about single fics, newest first.
  List<Found> get signals => _signals;
  List<Found> _signals = const [];

  /// The tags the reader never wants suggested.
  List<String> get exclusions => _exclusions;
  List<String> _exclusions = const [];

  final _busy = <String>{};
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// The shelves changed: what was fetched from them is out of date, and
  /// is fetched again when the reader is next looking at it. Not the list
  /// a fic was just hoarded from: that one shows the fic as hoarded, where
  /// it was, and is not refilled under the reader's finger.
  void shelvesChanged() {
    for (final MapEntry(key: view, value: list) in _lists.entries) {
      if (view == _hoardingFrom) continue;
      list._changes++;
      if (list.loaded) list.stale = true;
    }
    _changed();
  }

  DiscoverView? _hoardingFrom;

  /// The reader has come to [view]: fetches what it has never fetched, or
  /// what has gone stale. What is shown stays until the answer arrives.
  Future<void> visit(DiscoverView view) async {
    // One visit at a time: a screen may say so more than once in a moment.
    if (!_visiting.add(view)) return;
    try {
      // A screen says it has been come to while it is being drawn: what
      // follows changes what is drawn, so it waits for that to be done.
      await null;
      if (_disposed) return;
      final list = this.list(view);
      await Future.wait([
        if ((!list.loaded || list.stale) && !list.loading) reload(view),
        if (view == DiscoverView.forYou) loadSteering(),
        if (view == DiscoverView.browse && !_fandomsLoaded) _loadFandoms(),
      ]);
      // The shelves changed while the answer was on its way: it is asked
      // for again, until what is shown is what the shelves now say.
      while (!_disposed && list.stale && !list.loading) {
        await reload(view);
      }
    } finally {
      _visiting.remove(view);
    }
  }

  final _visiting = <DiscoverView>{};

  /// Starts [view]'s list again from its first page.
  Future<void> reload(DiscoverView view) => _fetch(view, fresh: true);

  /// Adds the next page to the end of [view]'s list, if there is one and
  /// nothing is in the way.
  Future<void> more(DiscoverView view) async {
    if (list(view).wantsMore) await _fetch(view, fresh: false);
  }

  /// Asks again for what could not be fetched: the list, or its next page.
  Future<void> retry(DiscoverView view) =>
      _fetch(view, fresh: !list(view).loaded);

  Future<void> _fetch(DiscoverView view, {required bool fresh}) async {
    final list = this.list(view);
    final turn = ++list._turn;
    final changes = list._changes;
    final from = fresh ? 0 : list._fetched;
    list
      ..loading = true
      ..again = fresh && list.loaded
      ..failed = null;
    _changed();
    try {
      final List<Suggestion> page;
      final int total;
      if (view == DiscoverView.forYou) {
        final got = await _catalogue.suggestions(limit: pageSize, offset: from);
        if (turn != list._turn) return;
        page = got.recommendations;
        total = got.total;
        list.catalogue = got.catalogue;
      } else {
        final got = await _catalogue.search(
          _query,
          limit: pageSize,
          offset: from,
        );
        if (turn != list._turn) return;
        page = [for (final work in got.works) Suggestion(work: work)];
        total = got.total;
        list.inLibrary = got.inLibrary;
      }
      // A fic that moved up the server's list between two pages is not
      // shown twice.
      final have = {if (!fresh) ...list.items.map((item) => item.work.key)};
      final added = [
        for (final item in page)
          if (have.add(item.work.key)) item,
      ];
      list
        ..items = fresh ? added : [...list.items, ...added]
        .._fetched = from + page.length
        ..total = total
        ..done = page.isEmpty || from + page.length >= total
        ..loaded = true
        // Out of date already, if the shelves changed while it was on its
        // way: whoever is looking at it asks again.
        ..stale = changes != list._changes
        ..steered = false;
    } on ApiFailure catch (failure) {
      if (turn != list._turn) return;
      if (failure is ApiError && failure.signedOut) _onSignedOut?.call();
      // A list that was never fetched stays "not known", not "empty".
      list
        ..failed = failure
        ..stale = false;
    } finally {
      if (turn == list._turn) {
        list
          ..loading = false
          ..again = false;
        _changed();
      }
    }
  }

  /// Asks Browse for something else. Nothing happens when it is what is
  /// asked already.
  Future<void> ask(BrowseQuery query) async {
    final asked = query.copyWith(q: query.q.trim());
    if (asked == _query) return;
    _query = asked;
    await reload(DiscoverView.browse);
  }

  /// Fetches what the reader has said. Discover works without it: a
  /// failure here is not shown.
  Future<void> loadSteering() async {
    try {
      final signals = await _steering.signals();
      _exclusions = await _steering.exclusions();
      _signals = signals;
      _changed();
    } on ApiFailure {
      // What was shown stays.
    }
  }

  Future<void> _loadFandoms() async {
    try {
      _fandoms = await _catalogue.fandoms();
      _fandomsLoaded = true;
      _changed();
    } on ApiFailure {
      // Browse works without the fandom filter; asked again next visit.
    }
  }

  // --- what the reader does to a fic in a list ------------------------------

  /// Hoards [item]. No shelf is named: a new fic lands on To read, and one
  /// hoarded since the list was fetched stays on the shelf it is on. Null:
  /// something else is being done to this fic.
  Future<Entry?> hoard(DiscoverView view, Suggestion item) =>
      _on(item, () async {
        final entry = await _fics.hoard(item.work.id);
        final list = this.list(view);
        _replace(item, item.work.copyWith(shelf: entry.status));
        // The server's list no longer has it: the next page starts one
        // earlier. The other list catches up at its next visit.
        list._fetched = list._fetched > 0 ? list._fetched - 1 : 0;
        _hoardingFrom = view;
        try {
          _hoard.adopt(entry);
        } finally {
          _hoardingFrom = null;
        }
        if (view == DiscoverView.browse) {
          list
            ..total = list.total > 0 ? list.total - 1 : 0
            ..inLibrary = list.inLibrary + 1;
        }
        return entry;
      });

  /// Says [signal] about [item], or takes it back if that is what is said
  /// already. Answers what is now said (a record, so that "nothing" is not
  /// taken for "did not happen"); null: something else is being done.
  Future<({Steer? signal})?> steer(
    DiscoverView view,
    Suggestion item,
    Steer signal,
  ) => _on(item, () async {
    final said = await _steering.steer(
      item.work.id,
      item.work.signal == signal ? null : signal,
    );
    _replace(
      item,
      item.work.copyWith(signal: said.signal, aspects: said.aspects),
    );
    list(view).steered = true;
    _changed();
    await loadSteering();
    return (signal: said.signal);
  });

  /// Says "not interested" in [item]: it leaves the list, and is never
  /// suggested again. False: something else is being done to this fic.
  Future<bool> hide(DiscoverView view, Suggestion item) async =>
      await _on(item, () async {
        await _steering.hide(item.work.id);
        final list = this.list(view);
        list
          ..items = [
            for (final other in list.items)
              if (other.work.key != item.work.key) other,
          ]
          ..total = list.total > 0 ? list.total - 1 : 0
          .._fetched = list._fetched > 0 ? list._fetched - 1 : 0;
        _changed();
        await loadSteering();
        return true;
      }) ??
      false;

  void _replace(Suggestion item, Found work) {
    for (final list in _lists.values) {
      list.items = [
        for (final other in list.items)
          if (other.work.key == item.work.key)
            other.copyWith(work: work)
          else
            other,
      ];
    }
  }

  /// One thing at a time per fic: a second press while the first is on its
  /// way does nothing.
  Future<T?> _on<T>(Suggestion item, Future<T> Function() action) async {
    if (!_busy.add(item.work.key)) return null;
    try {
      return await action();
    } on ApiError catch (e) {
      if (e.signedOut) _onSignedOut?.call();
      rethrow;
    } finally {
      _busy.remove(item.work.key);
      _changed();
    }
  }

  // --- what steers suggestions ----------------------------------------------

  /// Keeps the tags in [typed] (separated by commas) as never to be
  /// suggested, in place of those kept before.
  Future<void> exclude(String typed) async {
    _exclusions = await _guarded(
      () => _steering.exclude([
        for (final tag in typed.split(','))
          if (tag.trim().isNotEmpty) tag.trim(),
      ]),
    );
    _changed();
    await reload(DiscoverView.forYou);
  }

  /// Takes back everything said about [said].
  Future<void> clear(Found said) async {
    await _guarded(() => _steering.clearSignal(said.id));
    _signals = [
      for (final other in _signals)
        if (other.key != said.key) other,
    ];
    _hoard.unsteered(said.key);
    _changed();
    await reload(DiscoverView.forYou);
  }

  Future<T> _guarded<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on ApiError catch (e) {
      if (e.signedOut) _onSignedOut?.call();
      rethrow;
    }
  }
}
