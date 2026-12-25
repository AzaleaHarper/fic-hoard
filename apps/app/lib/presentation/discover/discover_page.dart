import 'dart:async';
import 'dart:math';

import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/discover/browse_address.dart';
import 'package:fic_hoard/presentation/discover/browse_filters.dart';
import 'package:fic_hoard/presentation/discover/found_card.dart';
import 'package:fic_hoard/presentation/discover/save_search_dialog.dart';
import 'package:fic_hoard/presentation/hoard/add_dialog.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/chip_button.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/fold.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:fic_hoard/presentation/shared/tab_chip.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/told_in_turn.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Where each of Discover's lists is.
extension DiscoverPlace on DiscoverView {
  String get path => switch (this) {
    DiscoverView.forYou => '/discover',
    DiscoverView.browse => '/discover/browse',
  };
}

/// How long the search box waits after the last letter before it asks: a
/// word being typed is not searched for letter by letter.
const searchPause = Duration(milliseconds: 350);

/// Finding fics the reader does not have: suggested for what they share
/// with the reader's shelves, or looked for in everything the server has
/// seen.
class DiscoverPage extends StatefulWidget {
  const new({required this.view, super.key});

  final DiscoverView view;

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  late final Discover _discover = context.read<Discover>();
  late final GoRouterDelegate _route = GoRouter.of(context).routerDelegate;
  late final _search = TextEditingController(text: _discover.query.q);
  late final _never = TextEditingController(
    text: _discover.exclusions.join(', '),
  );
  String _neverFor = '';
  Timer? _pause;

  // How many fics the list had when more of it was asked for: what came
  // is said to a screen reader, to whom a list growing further down says
  // nothing.
  int? _before;
  bool _anew = false;

  // What keeps this screen's search and its address saying the same.
  final _both = SearchAndAddress();

  @override
  void initState() {
    super.initState();
    _neverFor = _never.text;
    _route.addListener(_visited);
    _discover.addListener(_follow);
    _visited();
  }

  @override
  void dispose() {
    _pause?.cancel();
    _route.removeListener(_visited);
    _discover.removeListener(_follow);
    _search.dispose();
    _never.dispose();
    super.dispose();
  }

  // Every screen of the app stays in being behind the one shown: this one
  // fetches when the reader comes to it, not when something changes while
  // they are elsewhere.
  void _visited() {
    if (_route.currentConfiguration.uri.path == widget.view.path) {
      unawaited(_discover.visit(widget.view));
    }
    _keepInAddress();
  }

  // What Browse is asked for is part of its address: a reload, a bookmark
  // and a link someone shares come back to the search. The two are made
  // to say the same whenever either changes, and when the screen is come
  // to: an address that says a search is then the search to show.
  //
  // (A moment later: this is said while the address is changing, or the
  // search is. And before a visit asks the server for anything: a search
  // come to by its address is the first thing fetched, not the second.)
  void _keepInAddress() {
    if (widget.view != DiscoverView.browse) return;
    scheduleMicrotask(() {
      if (!mounted) return;
      final here = _route.currentConfiguration.uri;
      if (here.path != widget.view.path) return;
      switch (_both.settle(
        address: searchAskedBy(here),
        search: _discover.query,
      )) {
        // A search asked for from outside (the browser's Back to an
        // earlier one, a link): the one to show.
        case (Settle.show, final search):
          _search.text = search.q;
          unawaited(_discover.ask(search));
        // In place of the address before it, not after it: Back goes
        // where it went.
        case (Settle.write, final search):
          final said = searchInAddress(search);
          final to = Uri(
            path: here.path,
            queryParameters: said.isEmpty ? null : said,
          );
          Router.neglect(context, () => GoRouter.of(context).go('$to'));
        case null:
      }
    });
  }

  // The tags kept arrive after the screen is drawn, and change when they
  // are saved: the box follows, unless the reader has typed in it since.
  void _follow() {
    // The shelves changed while the reader is looking at this list (a fic
    // hoarded by its link): it is fetched again now, there being no next
    // visit to wait for.
    final list = _discover.list(widget.view);
    if (list.stale && !list.loading) _visited();
    _keepInAddress();
    _sayWhatCame(list);
    final kept = _discover.exclusions.join(', ');
    if (kept == _neverFor) return;
    if (_never.text == _neverFor) _never.text = kept;
    _neverFor = kept;
  }

  void _sayWhatCame(FoundList list) {
    final count = list.items.length;
    if (list.loading || list.runs.values.any((run) => run.loading)) {
      // (A list fetched from its start is another list: the count at its
      // top says that one.)
      if (list.again || !list.loaded) _anew = true;
      _before ??= count;
      return;
    }
    final before = _before;
    final anew = _anew;
    _before = null;
    _anew = false;
    if (before == null || anew || count <= before || !mounted) return;
    // (Only where the reader is: the other list is behind this one.)
    if (_route.currentConfiguration.uri.path != widget.view.path) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        AppLocalizations.of(context).discoverMoreArrived(count - before),
        Directionality.of(context),
      ),
    );
  }

  // Whatever else is being changed (a filter, the order), the words asked
  // for are the ones in the box now: typed a moment ago, they have not
  // been asked for yet, and the wait that would have asked ends here.
  void _ask(BrowseQuery query) {
    _pause?.cancel();
    unawaited(_discover.ask(query.copyWith(q: _search.text)));
  }

  // A saved search, used: all of it is asked for, the words in the box
  // too (whatever was typed there and not yet asked for is not).
  void _use(SavedSearch search) {
    _pause?.cancel();
    _search.text = search.query.q;
    unawaited(_discover.use(search));
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: HoardColors.of(context).muted,
    );
    final discover = context.watch<Discover>();
    final hoard = context.watch<Hoard>();
    final view = widget.view;
    final list = discover.list(view);
    final query = discover.query;
    final narrowed = query.narrowed;

    final String empty;
    final noHoard = hoard.entries?.isEmpty ?? true;
    if (view == DiscoverView.forYou) {
      empty = noHoard
          ? words.discoverEmptyNoHoard
          : words.discoverEmptyYou(list.catalogue);
    } else {
      empty = narrowed
          ? words.browseNoMatch
          : list.inLibrary > 0
          ? words.browseAllHoarded
          : words.browseNothingSeen;
    }

    return PlaceBody(
      cards: true,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ScreenHeading(
              2,
              child: Text(
                words.tabDiscover,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            Semantics(
              role: SemanticsRole.navigation,
              container: true,
              explicitChildNodes: true,
              label: words.discoverViews,
              child: Wrap(
                spacing: 8,
                children: [
                  for (final (other, name) in [
                    (DiscoverView.forYou, words.discoverForYou),
                    (DiscoverView.browse, words.discoverBrowse),
                  ])
                    PlaceLink(
                      other.path,
                      child: TabChip(
                        name: name,
                        chosen: other == view,
                        // (The one chosen is where the reader is: its
                        // address may say more than its name does, a
                        // search, and pressing it takes none of that
                        // away, nor adds a step for Back.)
                        onChosen: () {
                          if (other != view) context.go(other.path);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (view == DiscoverView.forYou)
          _steering(context, discover)
        else ...[
          ..._filters(context, discover),
          // Browse is one search, of every place ticked. To start from,
          // the reader's own fandoms: one pressed is the search's fandom.
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _search,
            builder: (context, typed, _) {
              final chosen = Filters.parse(discover.query.filters);
              final fandoms = typed.text.trim().isEmpty && chosen.fandom == null
                  ? hoard.fandomsOn(null)
                  : const <String>[];
              return fandoms.isEmpty
                  ? const SizedBox.shrink()
                  : _YourFandoms(
                      fandoms: fandoms,
                      onChosen: (fandom) => _ask(
                        discover.query.copyWith(
                          filters: chosen.withFandom(fandom).line,
                        ),
                      ),
                    );
            },
          ),
          if (list.runs.isNotEmpty && discover.mixed)
            const SizedBox(height: 12),
          _Heading(
            list.runs.isEmpty
                ? words.browseSeenTitle
                // (Nothing typed: what every place ticked has updated last.)
                : discover.query.q.isEmpty
                ? words.browseNewestTitle
                : words.browseFoundTitle,
          ),
        ],
        if (view == DiscoverView.browse)
          _countAndSort(context, discover)
        else if (list.loaded)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SaidAsItChanges(
                  child: Text(
                    words.discoverSuggestions(list.total),
                    style: muted,
                  ),
                ),
                if (list.steered)
                  OutlinedButton(
                    onPressed: list.loading
                        ? null
                        : () => discover.reload(view),
                    child: Text(words.discoverRefresh),
                  ),
              ],
            ),
          ),
        if (view == DiscoverView.browse && list.loaded) ...[
          if (narrowed && list.inLibrary > 0 && list.runs.isEmpty)
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(words.browseHave(list.inLibrary), style: muted),
                PlaceLink(
                  '/hoard',
                  child: TextButton(
                    onPressed: () async {
                      hoard.search(query.q);
                      await hoard.show(hoard.view.unfiltered.onShelf(null));
                      if (context.mounted) context.go('/hoard');
                    },
                    child: Text(words.browseSeeHoard),
                  ),
                ),
              ],
            ),
        ],
        if (list.loaded && list.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Text(empty, textAlign: TextAlign.center),
                // What to do about it, where there is something to do: a
                // screen that only says it is empty is a dead end.
                if (view == DiscoverView.forYou || narrowed) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (view == DiscoverView.browse)
                        // Back to everything: nothing typed, nothing
                        // chosen.
                        OutlinedButton(
                          onPressed: () {
                            _search.clear();
                            _ask(query.copyWith(filters: Filters.none.line));
                          },
                          child: Text(words.browseClear),
                        )
                      else ...[
                        // Suggestions are built from the reader's
                        // shelves: with nothing on them, the first thing
                        // is a fic.
                        if (noHoard)
                          FilledButton(
                            onPressed: () => showAddDialog(context),
                            child: Text(words.hoardAFic),
                          ),
                        // And where to look for fics oneself, meanwhile.
                        PlaceLink(
                          DiscoverView.browse.path,
                          child: OutlinedButton(
                            onPressed: () =>
                                context.go(DiscoverView.browse.path),
                            child: Text(words.discoverGoBrowse),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          )
        else
          for (final item in list.items)
            // Paler while another search or order is on its way: what
            // is shown is still the answer to the last one.
            PlaceCard(
              key: ValueKey('${view.name} ${item.work.key}'),
              child: Opacity(
                opacity: list.again ? 0.5 : 1,
                child: FoundCard(item, view: view),
              ),
            ),
        _Foot(view),
      ],
    );
  }

  /// What steers suggestions, and the way to change it.
  Widget _steering(BuildContext context, Discover discover) {
    final words = AppLocalizations.of(context);
    final folds = context.read<Folds>();
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: HoardColors.of(context).muted);
    final signals = discover.signals;
    Future<void> save() => attempt(context, () async {
      await discover.exclude(_never.text);
      return true;
    }, done: words.steeringSaved);
    return Fold(
      open: folds.isOpen('steering'),
      onChanged: (open) => folds.set('steering', open),
      title: words.steeringTitle(signals.length + discover.exclusions.length),
      children: [
        Quiet(words.steeringHelp),
        const SizedBox(height: 12),
        TextField(
          autofillHints: notFilledIn,
          controller: _never,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => save(),
          decoration: InputDecoration(
            labelText: words.steeringNever,
            hintText: words.steeringNeverHint,
            helperText: words.steeringNeverHelp,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: save, child: Text(words.steeringSave)),
        const SizedBox(height: 12),
        if (signals.isEmpty)
          Quiet(words.steeringNothing)
        else
          for (final said in signals)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // (One thing to a screen reader: the fic, and what was
                  // said of it.)
                  MergeSemantics(
                    child: Column(
                      key: const Key('said'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(said.title.isEmpty ? said.url : said.title),
                        Text(_said(words, said), style: muted),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => attempt(context, () async {
                      await discover.clear(said);
                      return true;
                    }, done: words.steeringCleared),
                    child: Text(
                      words.steeringClear,
                      semanticsLabel: words.actionFor(
                        words.steeringClear,
                        said.title.isEmpty ? said.url : said.title,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  /// What the reader has said about one fic, in words.
  String _said(AppLocalizations words, Found said) {
    final signal = switch (said.signal) {
      null => null,
      Steer.more => words.steerMore,
      Steer.less => words.steerLess,
      Steer.exclude => words.steerExclude,
    };
    final aspects = [
      for (final aspect in said.aspects)
        switch (aspect) {
          'pairing' => words.aspectPairing,
          'tropes' => words.aspectTropes,
          'fandom' => words.aspectFandom,
          'author' => words.aspectAuthor,
          'length' => words.aspectLength,
          _ => aspect,
        },
    ];
    return [
      if (signal != null && aspects.isNotEmpty)
        words.steeringOnly(signal, aspects.join(', '))
      else
        ?signal,
      if (said.hidden) words.steeringNotInterested,
    ].join(' · ');
  }

  /// What Browse is asked for. Each change refills the list under it and
  /// nothing else.
  List<Widget> _filters(BuildContext context, Discover discover) {
    final words = AppLocalizations.of(context);
    final folds = context.read<Folds>();
    return [
      TextField(
        autofillHints: notFilledIn,
        controller: _search,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        onChanged: (typed) {
          _pause?.cancel();
          _pause = Timer(
            searchPause,
            () => _ask(discover.query.copyWith(q: typed)),
          );
        },
        onSubmitted: (typed) => _ask(discover.query.copyWith(q: typed)),
        decoration: InputDecoration(
          // (What is searched: the sites too, where they are ticked.)
          labelText: switch ((
            discover.searchesSites &&
                discover.searchIn.any((place) => place != 'server'),
            discover.searchIn.contains('server'),
          )) {
            (false, _) => words.browseSearch,
            (true, true) => words.browseSearchEverywhere,
            (true, false) => words.browseSearchSites,
          },
          hintText: words.browseSearchHint,
          prefixIcon: const Icon(Icons.search),
        ),
      ),
      _Saved(onUse: _use),
      if (discover.searchesSites) const _SearchIn(),
      BrowseFilters(
        onChanged: (line) => _ask(discover.query.copyWith(filters: line)),
      ),
      Fold(
        open: folds.isOpen('tips'),
        // (Drawn again: what it is called says which way it goes.)
        onChanged: (open) => setState(() => folds.set('tips', open)),
        title: folds.isOpen('tips') ? words.browseTipsHide : words.browseTips,
        children: [
          Quiet(words.browseTipsIntro),
          for (final (example, means) in [
            ('pairing:hermione/draco', words.tipPairing),
            ('character:"luz noceda"', words.tipCharacter),
            ('fandom:"owl house"', words.tipFandom),
            ('tag:"slow burn" -tag:angst', words.tipTag),
            ('author:someone', words.tipAuthor),
            ('words>50k  words<5000', words.tipWords),
            ('rating:teen,mature genre:romance', words.tipRating),
            ('complete:yes site:ao3', words.tipComplete),
          ])
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: example,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(text: '  $means'),
                  ],
                ),
              ),
            ),
        ],
      ),
    ];
  }

  /// How many were found, with the order beside it where both fit on one
  /// line (the order above it where they do not). Every place searched is
  /// asked for the order, and says so where it cannot list its fics that
  /// way.
  ///
  /// Of a search of the sites it is one line: how many fics came, and how
  /// many of the places searched had trouble or were not asked. The line
  /// opens what each place said, with its buttons.
  Widget _countAndSort(BuildContext context, Discover discover) {
    final words = AppLocalizations.of(context);
    final list = discover.list(DiscoverView.browse);
    final query = discover.query;
    final folds = context.read<Folds>();
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: HoardColors.of(context).muted);
    final problem = Theme.of(context).colorScheme.error;
    final sites = list.runs.isNotEmpty;
    final open = sites && folds.isOpen('browse sites');
    final parts = sites ? _sitesLine(words, list) : const <(String, bool)>[];
    final count = sites
        ? [for (final (part, _) in parts) part].join(_between)
        : !list.loaded
        ? ''
        : words.discoverUnhoarded(list.total);
    final options = [
      (BrowseOrder.updated, words.sortNewest),
      (BrowseOrder.published, words.browsePublished),
      (BrowseOrder.liked, words.browseLiked),
      (BrowseOrder.followed, words.browseFollowed),
      (BrowseOrder.commented, words.browseCommented),
      (BrowseOrder.read, words.browseRead),
      (BrowseOrder.longest, words.browseLongest),
      (BrowseOrder.shortest, words.browseShortest),
      (BrowseOrder.title, words.browseTitle),
    ];
    final chosen = options.firstWhere((o) => o.$1 == query.sort).$2;
    return LayoutBuilder(
      builder: (context, room) {
        final sortWide = Choice.widthFor(context, [chosen, words.filterSort]);
        final countWide = (TextPainter(
          text: TextSpan(text: count, style: muted),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout()).width;
        final sort = Choice<BrowseOrder>(
          label: words.filterSort,
          value: query.sort,
          options: options,
          // Open, as wide as its longest name, or the screen.
          menuWidth: min(
            Choice.widthFor(context, [for (final (_, name) in options) name]),
            room.maxWidth,
          ),
          onChanged: (to) => _ask(query.copyWith(sort: to)),
        );
        // To a screen reader: the line, what it opens, and then the order
        // (which is drawn beside the line, or over it).
        final said = ToldInTurn(
          0,
          child: !sites
              ? SaidAsItChanges(child: Text(count, style: muted))
              : Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SaidAsItChanges(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: HoardColors.of(context).muted,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      onPressed: () =>
                          setState(() => folds.set('browse sites', !open)),
                      iconAlignment: IconAlignment.end,
                      icon: Icon(open ? Icons.expand_less : Icons.expand_more),
                      // (Whether it is open, said with the line's own
                      // words: as a card's "More" says it.)
                      label: Semantics(
                        expanded: open,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              for (final (at, (part, trouble))
                                  in parts.indexed) ...[
                                if (at > 0) const TextSpan(text: _between),
                                // (Trouble in the colour a problem is
                                // written in, as each place's own line
                                // says it: the words say it, the colour
                                // is what the eye finds.)
                                TextSpan(
                                  text: part,
                                  style: trouble
                                      ? TextStyle(color: problem)
                                      : null,
                                ),
                              ],
                            ],
                          ),
                          textAlign: TextAlign.start,
                        ),
                      ),
                    ),
                  ),
                ),
        );
        final ordered = ToldInTurn(2, child: sort);
        // (The line's button is as tall as a finger needs, and the words
        // in it are the middle of it.)
        final beside = countWide + (sites ? 48 : 0) + 16 + sortWide;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (beside <= room.maxWidth)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: sites ? 0 : 12),
                        child: said,
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(width: sortWide, child: ordered),
                  ],
                )
              else ...[
                ordered,
                SizedBox(height: sites ? 2 : 8),
                said,
              ],
              if (open)
                ToldInTurn(
                  1,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: _Places(list),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// What stands between the parts of the one line.
  static const _between = ' · ';

  /// The one line about a search of the sites, part by part: how many fics
  /// came, how many of the places searched had trouble, and how many were
  /// not asked. With each part, whether it tells of trouble.
  static List<(String, bool)> _sitesLine(
    AppLocalizations words,
    FoundList list,
  ) {
    final troubled = list.runs.values.where((run) => run.stopped);
    final notAsked = list.runs.values.where((run) => run.why != null).length;
    return [
      (words.browseFoundCount(list.items.length), false),
      if (troubled.isNotEmpty)
        (
          words.browseTrouble(
            troubled.where((run) => run.place != 'server').length,
            troubled.any((run) => run.place == 'server') ? 'yes' : 'no',
          ),
          true,
        ),
      if (notAsked > 0) (words.browseNotAsked(notAsked), false),
    ];
  }
}

/// The end of a list: where it says it is looking, that there is no more,
/// or why it could not go on. Coming near it is what fetches the next
/// page.
/// The reader's own fandoms, most kept first: one pressed is what Browse
/// searches for, everywhere it searches.
class _YourFandoms extends StatelessWidget {
  const new({required this.fandoms, required this.onChosen});

  final List<String> fandoms;
  final ValueChanged<String> onChosen;

  @override
  Widget build(BuildContext context) {
    final said = AppLocalizations.of(context);
    // One line of small chips, sideways for more: the list under it
    // starts where it would with none.
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Row(
        children: [
          Text(said.browseYourFandoms),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (index, fandom) in fandoms.indexed) ...[
                    if (index > 0) const SizedBox(width: 6),
                    ChipButton(
                      label: fandom,
                      // (Says to a screen reader what pressing it does.)
                      says: said.browseFandom(fandom),
                      onPressed: () => onChosen(fandom),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The searches the reader saved, to come back to: one pressed is what
/// Browse asks for, where it was asked; the one it shows is chosen. Beside
/// their title, saving the search Browse shows (narrowed by anything, and
/// not one of them), or forgetting it (one of them). With none saved, only
/// the button to save one; with nothing to save either, nothing.
class _Saved extends StatelessWidget {
  const new({required this.onUse});

  final ValueChanged<SavedSearch> onUse;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final discover = context.watch<Discover>();
    final saved = discover.saved;
    final now = discover.savedNow;
    final Widget? act = now != null
        ? TextButton.icon(
            icon: const Icon(Icons.bookmark_remove_outlined),
            label: Text(words.browseForgetSearch),
            onPressed: () => forgetSavedSearch(context, now),
          )
        : discover.query.narrowed
        ? TextButton.icon(
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text(words.browseSaveSearch),
            onPressed: () => showSaveSearchDialog(context),
          )
        : null;
    if (saved.isEmpty) {
      return act == null
          ? const SizedBox.shrink()
          : Align(alignment: AlignmentDirectional.centerStart, child: act);
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: words.browseSavedTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                ExcludeSemantics(
                  child: Text(
                    words.browseSavedTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                ?act,
              ],
            ),
            const SizedBox(height: 4),
            // One line, sideways for more: the list under it starts where
            // it would with a few.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (index, search) in saved.indexed) ...[
                    if (index > 0) const SizedBox(width: 6),
                    TabChip(
                      name: search.name,
                      chosen: identical(search, now),
                      onChosen: () {
                        if (!identical(search, now)) onUse(search);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where Browse searches: the reader's catalogue, and each fic site the
/// device can read. Remembered; one at least.
class _SearchIn extends StatelessWidget {
  const new();

  void _toggle(Discover discover, Set<String> ticked, String place) {
    if (ticked.length == 1 && ticked.contains(place)) return;
    unawaited(
      discover.searchOnly(
        ticked.contains(place)
            ? ({...ticked}..remove(place))
            : {...ticked, place},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final discover = context.watch<Discover>();
    final ticked = discover.searchIn;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: words.browseSearchIn,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(
                words.browseSearchIn,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            const SizedBox(height: 4),
            // Short names, one small chip each: five places fit a phone's
            // width without becoming a list of their own. (The full name
            // is what a screen reader says, and what a long press shows.)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final place in searchPlaces)
                  // (Filled when ticked, as every chosen chip is: see
                  // AppTheme.)
                  FilterChip(
                    label: Text(placeShortName(words, place)),
                    // (Its full name: what a screen reader adds, and what a
                    // long press shows.)
                    tooltip: placeName(words, place),
                    selected: ticked.contains(place),
                    // (Filled is ticked: a tick mark as well makes each chip
                    // wider, and the row two rows on a phone.)
                    showCheckmark: false,
                    // (The last place ticked stays ticked: somewhere is
                    // searched.)
                    onSelected: ticked.length == 1 && ticked.contains(place)
                        ? null
                        : (_) => _toggle(discover, ticked, place),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What a place Browse searches is called.
String placeName(AppLocalizations words, String place) =>
    place == 'server' ? words.placeServer : siteName(words, place);

/// What a place Browse searches is called on its chip: "AO3", "FFN"...
String placeShortName(AppLocalizations words, String place) => switch (place) {
  'server' => words.placeServer,
  'ffn' => words.siteShortFfn,
  _ => siteShortName(words, place),
};

/// How far each place searched has got, and what to do where one could
/// not be read.
class _Places extends StatelessWidget {
  const new(this.list);

  final FoundList list;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final discover = context.read<Discover>();
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: HoardColors.of(context).muted);
    Widget line(PlaceRun run) {
      final name = placeName(words, run.place);
      final retry = OutlinedButton(
        onPressed: run.loading
            ? null
            : () => unawaited(discover.retryPlace(run.place)),
        child: Text(words.placeRetry(name)),
      );
      final open = switch (run.address) {
        final address? => OutsideLink(
          address,
          builder: (context, open) => OutlinedButton(
            onPressed: open,
            child: Text(words.placeOpen(name)),
          ),
        ),
        null => null,
      };
      Widget trouble(String said, List<Widget> buttons) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Problem(said),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: buttons),
        ],
      );
      // (Not asked: it cannot list its fics in this order here.)
      if (run.why case final why?) {
        return Text(switch (why) {
          NotAsked.datesOnly => words.placeDatesOnly(name),
          NotAsked.fandomFirst => words.placeFandomFirst(name),
          NotAsked.noSuchFandom => words.placeNoSuchFandom(name),
          NotAsked.never => words.placeNever(name),
        }, style: muted);
      }
      if (run.failed case final failed?) {
        return trouble(words.placeFailed(name, failureText(words, failed)), [
          retry,
        ]);
      }
      if (run.tooOften) {
        return trouble(words.placeTooOften(name), [retry]);
      }
      if (run.noAnswer) {
        return trouble(words.placeNoAnswer(name), [retry, ?open]);
      }
      if (run.listedNothing) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(words.placeListedNothing(name), style: muted),
            if (open != null) ...[const SizedBox(height: 6), open],
          ],
        );
      }
      if (!run.answered) return Text(words.placeLooking(name), style: muted);
      return Text(
        run.done
            ? words.placeAll(name, run.held.length)
            : words.placeSoFar(name, run.held.length),
        style: muted,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final run in list.runs.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: line(run),
            ),
        ],
      ),
    );
  }
}

/// A heading within Discover, under the screen's own.
class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 8),
    child: ScreenHeading(
      3,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class _Foot extends StatelessWidget {
  const new(this.view);

  final DiscoverView view;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final discover = context.watch<Discover>();
    final list = discover.list(view);
    final failed = list.failed;
    if (list.runs.isNotEmpty) {
      // The sites with the catalogue: more when the reader asks for it.
      final said = !list.loaded
          ? words.discoverLooking
          : list.loading
          ? words.discoverLoadingMore
          : list.done && list.items.length > discover.pageSize
          ? words.discoverAll
          : null;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: list.showsMore
            ? Center(
                child: OutlinedButton(
                  onPressed: () => unawaited(discover.showMore()),
                  child: Text(words.browseShowMore),
                ),
              )
            : said == null
            ? const SizedBox(height: 1)
            // (Said as it changes: "Show more", pressed, becomes this.)
            : SaidAsItChanges(child: Quiet(said, center: true)),
      );
    }
    // Only what is near the screen is built: being built is being near.
    if (list.wantsMore) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(discover.more(view)),
      );
    }
    if (failed != null) {
      final why = failureText(words, failed);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Problem(
              list.loaded
                  ? words.discoverFailedMore(why)
                  : words.discoverFailed(why),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => discover.retry(view),
              child: Text(words.unreachableRetry),
            ),
          ],
        ),
      );
    }
    final text = !list.loaded
        ? words.discoverLooking
        : !list.done
        ? words.discoverLoadingMore
        : list.items.length > discover.pageSize
        ? words.discoverAll
        : null;
    return text == null
        ? const SizedBox(height: 1)
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SaidAsItChanges(child: Quiet(text, center: true)),
          );
  }
}
