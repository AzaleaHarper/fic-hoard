import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/ffn_fandoms.dart';
import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/catalogue_repository.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/domain/discover/saved_search_repository.dart';
import 'package:fic_hoard/domain/discover/steering_repository.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/reader/site_names_repository.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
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

  /// Browse, searching the sites with the catalogue: each place's part
  /// of the list, by place ([searchPlaces]), in that order. Empty: the
  /// list is the catalogue's alone.
  Map<String, PlaceRun> runs = const {};

  /// True when there is more to fetch and nothing in the way of fetching.
  /// (Not for the sites: they are asked for more when the reader says.)
  bool get wantsMore =>
      runs.isEmpty && loaded && !loading && !done && failed == null && !stale;

  /// True when a place searched has more, and nothing is being fetched.
  bool get showsMore =>
      runs.values.any((run) => run.goesOn) &&
      !runs.values.any((run) => run.loading);
}

/// Where Browse can search: the reader's catalogue, and the fic sites.
const searchPlaces = ['server', 'ao3', 'ffn', 'sb', 'sv'];

/// The places searched until the reader chooses: the server and the two
/// largest sites.
const searchFirst = ['server', 'ao3', 'ffn'];

/// One place's part of a search of the sites with the catalogue.
class PlaceRun {
  new(this.place, {this.address, this.why});

  /// `server`, or a site's short name (`ao3`, `ffn`, `sb`, `sv`).
  final String place;

  /// A site's: the page of its own search that was read (to be opened,
  /// for the reader to see it for themselves). Null until it is known
  /// (FanFiction.Net's page of a fandom is looked for first).
  Uri? address;

  /// Why the site is not asked, in the order chosen: it cannot list its
  /// fics that way here.
  NotAsked? why;

  /// What it has given, newest update first. Shown down to where another
  /// place searched may still have something newer.
  List<Suggestion> held = const [];

  /// True once its first page is in.
  bool answered = false;

  /// True while a page is on its way.
  bool loading = false;

  /// True when it has no more.
  bool done = false;

  /// True when the site's page listed no fic: none matched, or it asks
  /// the reader something before it shows them.
  bool listedNothing = false;

  /// True when the site did not answer in time.
  bool noAnswer = false;

  /// True when the site would not give its page, saying it is asked too
  /// often (or said so a short while ago, and was not asked).
  bool tooOften = false;

  /// Why the server could not be asked.
  ApiFailure? failed;

  Uri? _next;
  int _fetched = 0;

  /// True when it stopped short of its end: it waits to be asked again.
  bool get stopped => noAnswer || tooOften || failed != null;

  /// True when there is more of it to ask for.
  bool get goesOn =>
      answered && !done && !stopped && !listedNothing && why == null;
}

/// Finding fics: what is suggested, what is in the catalogue, and what the
/// reader has said to steer both. Kept while the reader moves between
/// places, so that coming back shows what was there.
class Discover extends ChangeNotifier {
  new({
    required this._catalogue,
    required this._steering,
    required this._savedSearches,
    required this._fics,
    required this._hoard,
    this._onSignedOut,
    this._lister,
    this._names,
    this._store,
    this.pageSize = 20,
    this.siteWait = const Duration(seconds: 1),
  });

  final CatalogueRepository _catalogue;
  final SteeringRepository _steering;
  final SavedSearchRepository _savedSearches;
  final HoardRepository _fics;
  final Hoard _hoard;
  final void Function()? _onSignedOut;
  final SiteLister? _lister;
  final SiteNamesRepository? _names;
  final AppStore? _store;

  // Where FanFiction.Net lists a fandom's fics, found as they are needed:
  // as the server knows, or read on the site and told to it.
  late final FfnFandoms? _ffnFandoms = switch (_lister) {
    final lister? => FfnFandoms(lister, names: _names, store: _store),
    null => null,
  };

  /// How many fics are asked for at a time.
  final int pageSize;

  /// How long a search stays as it is before the sites are asked: a page
  /// of a site is not loaded for each word on its way to being typed.
  final Duration siteWait;

  /// True where the device can search the fic sites themselves: it has
  /// what reads their pages, new enough to read them with.
  bool get searchesSites => _lister != null && _sitesReadable;
  bool _sitesReadable = false;

  /// Where Browse searches ([searchPlaces]), as the reader ticked it.
  Set<String> get searchIn => _searchIn;
  // (The forums wait to be ticked: each place ticked is a page read out
  // of sight at every search.)
  Set<String> _searchIn = {...searchFirst};
  bool _searchInLoaded = false;

  /// The searches the reader saved, in the order they saved them: kept
  /// with their account, so the same on every device they sign in on.
  List<SavedSearch> get saved => _saved.all;
  SavedSearches _saved = const SavedSearches();
  bool _savedLoaded = false;
  // Each fetch, save and forget takes a turn: an answer is taken in only
  // while no other has been asked for since (one that arrives late says
  // less than the last).
  int _savedTurn = 0;

  /// The one saved under [name] (case aside), if any.
  SavedSearch? savedNamed(String name) => _saved.named(name);

  /// The saved search that is what Browse asks for now, where it asks it
  /// too (where the device searches the sites); null when none is.
  SavedSearch? get savedNow {
    for (final search in _saved.all) {
      if (!search.asks(_query)) continue;
      if (searchesSites &&
          search.places.isNotEmpty &&
          !setEquals(search.places, _searchIn)) {
        continue;
      }
      return search;
    }
    return null;
  }

  /// True when Browse is a search of the sites with the catalogue: one
  /// list, newest update first. Words or none: with none, it is what each
  /// place ticked has had updated last.
  bool get mixed =>
      searchesSites && _searchIn.any((place) => place != 'server');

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

  /// Names of one [kind] (character, relationship, tag) the catalogue's
  /// fics carry that have [typed] in them, most fics first; within
  /// [fandom] when there is one. What a filter box offers. Nothing when
  /// the server does not answer: what is typed can still be chosen.
  Future<List<CatalogueName>> names(
    String kind, {
    String? fandom,
    String typed = '',
  }) async {
    try {
      return await _catalogue.names(kind, fandom: fandom, typed: typed);
    } on ApiFailure {
      return const [];
    }
  }

  /// Everything the reader has said about single fics, newest first.
  List<Found> get signals => _signals;
  List<Found> _signals = const [];

  /// The tags the reader never wants suggested.
  List<String> get exclusions => _exclusions;
  List<String> _exclusions = const [];

  final _busy = <String>{};

  // The fics a site listed that the catalogue may not have: told to it
  // when the reader does something to one (not when it is listed, which
  // would move what the catalogue's own next page starts at).
  final _listed = <String, Map<String, dynamic>>{};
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
      if (view == DiscoverView.browse) {
        if (!_searchInLoaded) await _loadSearchIn();
        // (Asked at each visit: what reads the pages may have been
        // updated since.)
        final readable = await _lister?.usable() ?? false;
        if (readable != _sitesReadable) {
          _sitesReadable = readable;
          _changed();
        }
      }
      await Future.wait([
        if ((!list.loaded || list.stale) && !list.loading) reload(view),
        if (view == DiscoverView.forYou) loadSteering(),
        if (view == DiscoverView.browse && !_fandomsLoaded) _loadFandoms(),
        if (view == DiscoverView.browse && !_savedLoaded) _loadSaved(),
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
    if (view == DiscoverView.browse && mixed) {
      // (More of a search of the sites is asked for by the reader: see
      // [showMore].)
      if (fresh) await _search();
      return;
    }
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
        ..runs = const {}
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

  // --- searching the sites with the catalogue -------------------------------

  /// Searches only [places] ([searchPlaces]) from now on, and remembers it.
  /// One place at least is searched.
  Future<void> searchOnly(Set<String> places) async {
    final chosen = {
      for (final place in searchPlaces)
        if (places.contains(place)) place,
    };
    if (chosen.isEmpty || setEquals(chosen, _searchIn)) return;
    _searchIn = chosen;
    _searchInLoaded = true;
    _changed();
    await _store?.write(StoreKey.searchIn, chosen.join(','));
    await reload(DiscoverView.browse);
  }

  Future<void> _loadSearchIn() async {
    _searchInLoaded = true;
    final kept = await _store?.read(StoreKey.searchIn);
    if (kept == null) return;
    final places = {
      for (final place in kept.split(','))
        if (searchPlaces.contains(place)) place,
    };
    if (places.isNotEmpty) _searchIn = places;
  }

  // --- searches kept to come back to ---------------------------------------

  /// Keeps what Browse asks for now, and where, as [name]: in the place of
  /// a search saved under that name, or after the others. With no name, it
  /// is named by what it asks for. Answers it as it was kept; a refusal or
  /// no answer is thrown as an [ApiFailure], and nothing is changed.
  Future<SavedSearch> save(String name) async {
    final named = name.trim();
    final search = SavedSearch(
      name: named.isEmpty ? SavedSearch.nameFor(_query) : named,
      query: _query,
      places: searchesSites ? {..._searchIn} : const {},
    );
    final kept = await _savedAnswer(() => _savedSearches.keepSearch(search));
    return kept.named(search.name) ?? search;
  }

  /// Keeps [search] no longer. A refusal or no answer is thrown as an
  /// [ApiFailure], and nothing is changed.
  Future<void> forget(SavedSearch search) async {
    await _savedAnswer(() => _savedSearches.forgetSearch(search.name));
  }

  /// Fetches the saved searches again, where they have been fetched: they
  /// may have been changed on another device meanwhile.
  Future<void> refreshSaved() async {
    if (_savedLoaded) await _loadSaved();
  }

  /// Asks Browse for [search], where it was searched when it was saved
  /// (where this device searches the sites, and one of them at least is
  /// still known).
  Future<void> use(SavedSearch search) async {
    final places = {
      for (final place in searchPlaces)
        if (search.places.contains(place)) place,
    };
    final movesPlaces =
        searchesSites && places.isNotEmpty && !setEquals(places, _searchIn);
    final asked = search.query;
    if (!movesPlaces && asked == _query) return;
    if (movesPlaces) {
      _searchIn = places;
      _searchInLoaded = true;
      await _store?.write(StoreKey.searchIn, places.join(','));
    }
    _query = asked;
    await reload(DiscoverView.browse);
  }

  Future<void> _loadSaved() async {
    try {
      await _savedAnswer(_savedSearches.savedSearches);
    } on ApiFailure {
      // Browse works without them; asked for again at the next visit.
    }
  }

  /// Asks the server about the saved searches, and takes in all it answers
  /// are kept, unless something else has been asked of it since.
  Future<SavedSearches> _savedAnswer(
    Future<SavedSearches> Function() ask,
  ) async {
    final turn = ++_savedTurn;
    final kept = await _guarded(ask);
    if (turn == _savedTurn && !_disposed) {
      _saved = kept;
      _savedLoaded = true;
      _changed();
    }
    return kept;
  }

  /// Searches every place ticked, from the start: the catalogue at once,
  /// the sites once the search has stayed as it is for [siteWait].
  Future<void> _search() async {
    final list = this.list(DiscoverView.browse);
    final turn = ++list._turn;
    final changes = list._changes;
    final query = _query;
    list
      ..again = list.loaded
      ..failed = null
      ..done = false
      ..steered = false
      ..runs = {
        for (final place in searchPlaces)
          if (_searchIn.contains(place) && (place == 'server' || mixed))
            place: _runOf(place, query),
      };
    final server = list.runs['server'];
    // (Not a site that cannot list its fics in the order chosen.)
    final sites = [
      for (final run in list.runs.values)
        if (run.place != 'server' && run.why == null) run,
    ];
    _settle(list);
    _changed();
    // The catalogue at once; the sites once the reader has stopped typing.
    await Future.wait([
      if (server != null) _page(list, server, turn),
      () async {
        if (sites.isEmpty) return;
        if (siteWait > Duration.zero) await Future<void>.delayed(siteWait);
        if (turn != list._turn) return;
        await Future.wait([for (final run in sites) _page(list, run, turn)]);
      }(),
    ]);
    if (turn == list._turn) list.stale = changes != list._changes;
  }

  /// [place]'s part of a search for [query]: where its list is, or why it
  /// is not asked. FanFiction.Net's, with a fandom chosen and nothing
  /// typed, is the fandom's own page, looked for when it is first asked.
  PlaceRun _runOf(String place, BrowseQuery query) {
    if (place == 'server') return PlaceRun(place);
    if (_ffnPageWanted(place, query)) return PlaceRun(place);
    final ask = listingIn(
      place,
      query.q,
      filters: query.chosen,
      order: query.sort,
    );
    return PlaceRun(place, address: ask.address, why: ask.why)
      ..done = ask.why != null;
  }

  bool _ffnPageWanted(String place, BrowseQuery query) =>
      place == 'ffn' &&
      query.q.isEmpty &&
      query.chosen.fandom != null &&
      _ffnFandoms != null;

  /// Asks each place searched that has more for its next page: each whose
  /// part of the list is nearly all shown (the one holding the list back
  /// always is).
  Future<void> showMore() async {
    final list = this.list(DiscoverView.browse);
    if (!list.showsMore) return;
    final turn = list._turn;
    final shown = {for (final item in list.items) item.work.key};
    await Future.wait([
      for (final run in list.runs.values)
        if (run.goesOn &&
            run.held.where((item) => !shown.contains(item.work.key)).length <
                pageSize)
          _page(list, run, turn),
    ]);
  }

  /// Asks [place] again, where it stopped short.
  Future<void> retryPlace(String place) async {
    final list = this.list(DiscoverView.browse);
    final run = list.runs[place];
    if (run == null || !run.stopped || run.loading) return;
    await _page(list, run, list._turn);
  }

  Future<void> _page(FoundList list, PlaceRun run, int turn) async {
    run
      ..loading = true
      ..failed = null
      ..noAnswer = false
      ..tooOften = false;
    _settle(list);
    _changed();
    try {
      final List<Suggestion> got;
      // FanFiction.Net's page of the fandom chosen, looked for first.
      if (run.place != 'server' && run.address == null && run.why == null) {
        final fandom = _query.chosen.fandom!;
        final found = await _ffnFandoms!.pageOf(fandom);
        if (turn != list._turn) return;
        if (!found.answered) {
          if (found.tooOften) {
            run.tooOften = true;
          } else {
            run.noAnswer = true;
          }
          return;
        }
        // The fandom's own languages and characters, each with the code
        // its page's address takes, from its page's form: read from its
        // page first where the filters name one and it was never read.
        var choices = await _ffnFandoms.choicesOf(fandom);
        if (turn != list._turn) return;
        // (Only where it can be asked in the order chosen.)
        if (listingIn(
              run.place,
              '',
              order: _query.sort,
              ffnFandom: found.page,
            ).address
            case final page?
            when found.page != null &&
                choices == null &&
                ffnWantsOwnCodes(_query.chosen)) {
          final seen = await _lister!.read(page);
          // (What it offers is the fandom's, whatever is asked for now: kept
          // even for a search since changed.)
          switch (seen) {
            case ListingPage(choices: final offered):
              await _ffnFandoms.offered(fandom, offered);
              choices = offered;
            case TooOften():
              run.tooOften = true;
              return;
            case null:
              run.noAnswer = true;
              return;
            // (Not a list: asked for what every fandom's form takes.)
            case _:
          }
          if (turn != list._turn) return;
        }
        final ask = listingIn(
          run.place,
          _query.q,
          filters: _query.chosen,
          order: _query.sort,
          ffnFandom: found.page,
          ffnLanguages: choices?.languages ?? const {},
          ffnCharacters: choices?.characters ?? const {},
        );
        run
          ..address = ask.address
          ..why = ask.why
          ..done = ask.why != null;
        if (ask.why != null) {
          run.answered = true;
          return;
        }
      }
      if (run.place == 'server') {
        final page = await _catalogue.search(
          _query,
          limit: pageSize,
          offset: run._fetched,
        );
        if (turn != list._turn) return;
        got = [for (final work in page.works) Suggestion(work: work)];
        run
          .._fetched += page.works.length
          ..done = page.works.isEmpty || run._fetched >= page.total;
        list.inLibrary = page.inLibrary;
      } else {
        final seen = await _lister!.read(run._next ?? run.address!);
        if (turn != list._turn) return;
        switch (seen) {
          case ListingPage(:final fics, :final next, :final choices):
            // (What a fandom's page offers, kept as it changes.)
            if (_ffnPageWanted(run.place, _query)) {
              await _ffnFandoms!.offered(_query.chosen.fandom!, choices);
            }
            got = await _fromSite(run.place, fics);
            if (turn != list._turn) return;
            run
              .._next = next
              ..done = next == null;
          case null:
            got = const [];
            run.noAnswer = true;
          // (Not the end of its list, wherever in it that is said.)
          case TooOften():
            got = const [];
            run.tooOften = true;
          case _:
            got = const [];
            // A page after the first that lists nothing: the end.
            if (run.answered) {
              run.done = true;
            } else {
              run.listedNothing = true;
            }
        }
      }
      run
        ..held = [...run.held, ...got]
        ..answered = run.answered || !(run.noAnswer || run.tooOften);
    } on ApiFailure catch (failure) {
      if (turn != list._turn) return;
      if (failure is ApiError && failure.signedOut) _onSignedOut?.call();
      run.failed = failure;
    } finally {
      if (turn == list._turn) {
        run.loading = false;
        _merge(list);
        _changed();
      }
    }
  }

  /// What a site listed, as fics: kept to the filters (a site's search
  /// cannot be asked for all of them; FanFiction.Net's for none), and each
  /// marked with the shelf it is on, if it is hoarded. The server not
  /// answering takes nothing away.
  Future<List<Suggestion>> _fromSite(String site, List<Listed> fics) async {
    final chosen = _query.chosen;
    final works = <Found>[];
    for (final listed in fics) {
      // Which fic, and where it is, from its address on the list: what
      // the page says of it is the rest.
      final meta = {
        ...listed.meta,
        'site': listed.fic.site,
        'siteWorkId': listed.fic.siteWorkId,
        'url': '${ficAddress(listed.fic)}',
      };
      final Found work;
      try {
        work = Found.fromJson({...meta, 'meta': meta});
      } on Object {
        continue;
      }
      if (!chosen.accepts(work)) continue;
      // A site that cannot be asked for words (a forum's story library):
      // what it lists is kept to them here, by name, writer and tags.
      final words = _query.q;
      if (!siteSearchesWords(site) &&
          !mentionsAll(
            [
              work.title,
              ...work.details.authors,
              ...work.details.fandoms,
              ...work.details.characters,
              ...work.details.tags,
            ].join(' '),
            words,
          )) {
        continue;
      }
      works.add(work);
      _listed[work.key] = meta;
    }
    if (works.isEmpty) return const [];
    final shelves = <String, Entry>{};
    try {
      for (final entry in await _fics.lookup([
        for (final work in works) work.id,
      ])) {
        shelves['${entry.work.site}:${entry.work.siteWorkId}'] = entry;
      }
    } on ApiFailure {
      // Shown all the same: what is not known is not marked.
    }
    return [
      for (final work in works)
        Suggestion(
          work: switch (shelves[work.key]) {
            final entry? => work.copyWith(shelf: entry.status),
            null => work,
          },
        ),
    ];
  }

  void _settle(FoundList list) {
    final loading = list.runs.values.any((run) => run.loading);
    final runs = list.runs.values;
    list
      ..loading = loading
      // In: once a place has answered, or every place has been asked.
      ..loaded =
          list.loaded ||
          runs.any((run) => run.answered) ||
          (runs.isNotEmpty && !loading)
      ..again = list.again && loading && !runs.any((run) => run.answered);
  }

  /// One list from every place's part, in the order chosen (newest update
  /// first, most liked first, ...), and only as far down as nothing a
  /// place has yet to give could come before. (A place still on its first
  /// page holds nothing back: the list is put together as each comes in.)
  /// A fic found in more than one place is shown once, as the catalogue
  /// has it where it does. One its site gives no value for (no date, no
  /// count) comes last, once every place has given all it has.
  void _merge(FoundList list) {
    final order = _query.sort;
    final all = <String, Suggestion>{};
    for (final run in list.runs.values) {
      for (final item in run.held) {
        all.putIfAbsent(item.work.key, () => item);
      }
    }
    // The last of each place's part so far: nothing after the first of
    // them is sure of its place yet.
    Found? frontier;
    var everything = true;
    for (final run in list.runs.values) {
      if (!run.goesOn) {
        if (run.loading || run.stopped) everything = false;
        continue;
      }
      everything = false;
      final valued = [
        for (final item in run.held)
          if (order.valueOf(item.work) != null) item.work,
      ];
      if (valued.isEmpty) continue;
      final last = valued.reduce((a, b) => order.compare(a, b) >= 0 ? a : b);
      if (frontier == null || order.compare(last, frontier) < 0) {
        frontier = last;
      }
    }
    final placed = [
      for (final item in all.values)
        if (order.valueOf(item.work) != null)
          if (frontier == null || order.compare(item.work, frontier) <= 0) item,
    ]..sort((a, b) => order.compare(a.work, b.work));
    list
      ..items = [
        ...placed,
        if (everything)
          for (final item in all.values)
            if (order.valueOf(item.work) == null) item,
      ]
      ..total = all.length
      ..done = list.runs.values.every((run) => run.done || run.listedNothing);
    _settle(list);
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
        if (list.runs['server'] case final server?
            when server.held.any((other) => other.work.key == item.work.key)) {
          server._fetched = server._fetched > 0 ? server._fetched - 1 : 0;
        }
        _hoardingFrom = view;
        try {
          _hoard.adopt(entry);
        } finally {
          _hoardingFrom = null;
        }
        if (view == DiscoverView.browse && list.runs.isEmpty) {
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
        for (final run in list.runs.values) {
          run.held = [
            for (final other in run.held)
              if (other.work.key != item.work.key) other,
          ];
        }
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
    List<Suggestion> changed(List<Suggestion> items) => [
      for (final other in items)
        if (other.work.key == item.work.key)
          other.copyWith(work: work)
        else
          other,
    ];
    for (final list in _lists.values) {
      list.items = changed(list.items);
      for (final run in list.runs.values) {
        run.held = changed(run.held);
      }
    }
  }

  /// One thing at a time per fic: a second press while the first is on its
  /// way does nothing.
  Future<T?> _on<T>(Suggestion item, Future<T> Function() action) async {
    if (!_busy.add(item.work.key)) return null;
    try {
      if (_listed[item.work.key] case final meta?) {
        await _catalogue.observe([meta]);
        _listed.remove(item.work.key);
      }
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
