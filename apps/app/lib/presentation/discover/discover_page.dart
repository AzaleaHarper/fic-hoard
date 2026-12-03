import 'dart:async';

import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/discover/found_card.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/tab_chip.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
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
  }

  // The tags kept arrive after the screen is drawn, and change when they
  // are saved: the box follows, unless the reader has typed in it since.
  void _follow() {
    // The shelves changed while the reader is looking at this list (a fic
    // hoarded by its link): it is fetched again now, there being no next
    // visit to wait for.
    final list = _discover.list(widget.view);
    if (list.stale && !list.loading) _visited();
    final kept = _discover.exclusions.join(', ');
    if (kept == _neverFor) return;
    if (_never.text == _neverFor) _never.text = kept;
    _neverFor = kept;
  }

  void _ask(BrowseQuery query) {
    _pause?.cancel();
    unawaited(_discover.ask(query));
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
    final narrowed =
        query.q.isNotEmpty || query.fandom != null || query.complete;

    final String empty;
    if (view == DiscoverView.forYou) {
      empty = (hoard.entries?.isEmpty ?? true)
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
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              headingLevel: 2,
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
                        onChosen: () => context.go(other.path),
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
          // (What is in the box as it is typed, not what was last asked:
          // the sites can be asked at once.)
          // (Not while the sites' own lists are the list: what each found
          // is in it, and a site that found nothing offers its own page.)
          if (list.runs.isEmpty || !discover.mixed)
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _search,
              builder: (context, typed, _) => _OnTheSites(
                words: typed.text,
                // To start from: once something is typed, what matches it
                // is what the reader is looking for, and it is not pushed
                // down.
                fandoms: typed.text.trim().isEmpty
                    ? hoard.fandomsOn('ao3')
                    : const [],
              ),
            ),
          if (list.runs.isNotEmpty && discover.mixed)
            const SizedBox(height: 12),
          _Heading(
            list.runs.isEmpty ? words.browseSeenTitle : words.browseFoundTitle,
          ),
          if (list.runs.isNotEmpty) _Places(list),
        ],
        if (list.loaded)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    view == DiscoverView.forYou
                        ? words.discoverSuggestions(list.total)
                        : list.runs.isNotEmpty
                        ? words.browseFoundCount(list.items.length)
                        : words.discoverUnhoarded(list.total),
                    style: muted,
                  ),
                ),
                if (view == DiscoverView.forYou && list.steered)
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
            child: Text(empty, textAlign: TextAlign.center),
          )
        else
          for (final item in list.items)
            // Paler while another search or order is on its way: what
            // is shown is still the answer to the last one.
            Opacity(
              key: ValueKey('${view.name} ${item.work.key}'),
              opacity: list.again ? 0.5 : 1,
              child: FoundCard(item, view: view),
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
    return ExpansionTile(
      initiallyExpanded: folds.isOpen('steering'),
      onExpansionChanged: (open) => folds.set('steering', open),
      title: Text(
        words.steeringTitle(signals.length + discover.exclusions.length),
        style: muted,
      ),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      shape: const Border(),
      collapsedShape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      expandedAlignment: Alignment.topLeft,
      children: [
        Quiet(words.steeringHelp),
        const SizedBox(height: 12),
        TextField(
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
                  Column(
                    key: const Key('said'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(said.title.isEmpty ? said.url : said.title),
                      Text(_said(words, said), style: muted),
                    ],
                  ),
                  OutlinedButton(
                    onPressed: () => attempt(context, () async {
                      await discover.clear(said);
                      return true;
                    }, done: words.steeringCleared),
                    child: Text(words.steeringClear),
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
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: HoardColors.of(context).muted,
    );
    final query = discover.query;
    // A fandom chosen before the list of fandoms arrived (or one the
    // catalogue no longer has) is still what is asked for: it is offered.
    final fandom = query.fandom;
    final known = discover.fandoms.any((each) => each.key == fandom);
    return [
      TextField(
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
      if (discover.searchesSites) const _SearchIn(),
      ExpansionTile(
        initiallyExpanded: folds.isOpen('tips'),
        // (Drawn again: what it is called says which way it goes.)
        onExpansionChanged: (open) => setState(() => folds.set('tips', open)),
        title: Text(
          folds.isOpen('tips') ? words.browseTipsHide : words.browseTips,
          style: muted,
        ),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        shape: const Border(),
        collapsedShape: const Border(),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        expandedAlignment: Alignment.topLeft,
        children: [
          Quiet(words.browseTipsIntro),
          for (final (example, means) in [
            ('pairing:hermione/draco', words.tipPairing),
            ('character:"luz noceda"', words.tipCharacter),
            ('fandom:"owl house"', words.tipFandom),
            ('tag:"slow burn" -tag:angst', words.tipTag),
            ('author:someone', words.tipAuthor),
            ('words>50k  words<5000', words.tipWords),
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
      // Always there, under what is searched for: which fandom, what
      // order, and whether only what is finished. Side by side where
      // there is room, so that the list under them starts high on the
      // screen; one under another where there is not. Room is what it
      // takes to show the order whole whichever is chosen (an order's
      // name is never cut short), and "any fandom" beside it: measured in
      // the print in use, so large print gets it too.
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, box) {
          final inFandom = Choice<String?>(
            label: words.filterFandom,
            value: fandom,
            options: [
              (null, words.browseAnyFandom),
              if (fandom != null && !known) (fandom, fandom),
              for (final each in discover.fandoms)
                (each.key, words.browseFandomCount(each.fandom, each.works)),
            ],
            onChanged: (to) => _ask(query.copyWith(fandom: to)),
          );
          final inOrder = Choice<BrowseOrder>(
            label: words.filterSort,
            value: query.sort,
            options: [
              (BrowseOrder.updated, words.sortNewest),
              (BrowseOrder.longest, words.browseLongest),
              (BrowseOrder.shortest, words.browseShortest),
              (BrowseOrder.title, words.browseTitle),
            ],
            onChanged: (to) => _ask(query.copyWith(sort: to)),
          );
          final complete = CheckboxListTile(
            value: query.complete,
            title: Text(words.completionComplete),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (on) => _ask(query.copyWith(complete: on ?? false)),
          );
          final orderWidth = Choice.widthFor(context, [
            words.sortNewest,
            words.browseLongest,
            words.browseShortest,
            words.browseTitle,
          ]);
          final fandomWidth = Choice.widthFor(context, [words.browseAnyFandom]);
          // (A box to tick, a gap, and its words.)
          final completeWidth =
              widthOfWords(context, [words.completionComplete]) + 64;
          if (discover.mixed) {
            // The sites with the catalogue: newest update first, the one
            // order every place can be asked for.
            return box.maxWidth < fandomWidth + 12 + completeWidth
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [inFandom, complete],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: inFandom),
                      const SizedBox(width: 12),
                      IntrinsicWidth(child: complete),
                    ],
                  );
          }
          if (box.maxWidth < fandomWidth + 12 + orderWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                inFandom,
                const SizedBox(height: 8),
                inOrder,
                complete,
              ],
            );
          }
          final both = [
            Expanded(child: inFandom),
            const SizedBox(width: 12),
            SizedBox(width: orderWidth, child: inOrder),
          ];
          if (box.maxWidth <
              fandomWidth + 12 + orderWidth + 12 + completeWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: both),
                complete,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ...both,
              const SizedBox(width: 12),
              IntrinsicWidth(child: complete),
            ],
          );
        },
      ),
    ];
  }
}

/// The end of a list: where it says it is looking, that there is no more,
/// or why it could not go on. Coming near it is what fetches the next
/// page.
/// The fic sites themselves, from Browse: the same words searched there,
/// and the reader's own fandoms, newest first. A fic site's page opens in
/// the reader where the device has one (what is hoarded is marked, and
/// the rest is a press away); elsewhere, in a browser of its own.
class _OnTheSites extends StatelessWidget {
  const new({required this.words, required this.fandoms});

  /// What is typed in the search box.
  final String words;

  /// The reader's fandoms on Archive of Our Own, most kept first.
  final List<String> fandoms;

  @override
  Widget build(BuildContext context) {
    final said = AppLocalizations.of(context);
    Widget link(Uri address, String name) => OutsideLink(
      address,
      builder: (context, open) =>
          OutlinedButton(onPressed: open, child: Text(name)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Heading(said.browseOnSitesTitle),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (site, name) in [
                ('ao3', said.siteAo3),
                ('ffn', said.siteFfn),
              ])
                link(siteSearch(site, words), said.browseSearchOn(name)),
            ],
          ),
          if (fandoms.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(said.browseYourFandoms(said.siteAo3)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final fandom in fandoms)
                  link(ao3Fandom(fandom), said.browseFandom(fandom)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Where Browse searches: the reader's catalogue, and each fic site the
/// device can read. Remembered; one at least.
class _SearchIn extends StatelessWidget {
  const new();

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
            Wrap(
              spacing: 4,
              children: [
                for (final place in searchPlaces)
                  _Tick(
                    name: placeName(words, place),
                    on: ticked.contains(place),
                    // (The last place ticked stays ticked: somewhere is
                    // searched.)
                    onChanged: ticked.length == 1 && ticked.contains(place)
                        ? null
                        : (on) => unawaited(
                            discover.searchOnly(
                              on
                                  ? {...ticked, place}
                                  : ({...ticked}..remove(place)),
                            ),
                          ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A box to tick and its words, the whole of it pressable, as small as
/// a finger allows.
class _Tick extends StatelessWidget {
  const new({required this.name, required this.on, required this.onChanged});

  final String name;
  final bool on;

  /// Null: it cannot be changed.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final changed = onChanged;
    return MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: changed == null ? null : () => changed(!on),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: on,
                  onChanged: changed == null
                      ? null
                      : (value) => changed(value ?? false),
                ),
                Flexible(child: Text(name)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What a place Browse searches is called.
String placeName(AppLocalizations words, String place) => switch (place) {
  'server' => words.placeServer,
  'ao3' => words.siteAo3,
  _ => words.siteFfn,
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
      if (run.failed case final failed?) {
        return trouble(words.placeFailed(name, failureText(words, failed)), [
          retry,
        ]);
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
    child: Semantics(
      header: true,
      headingLevel: 3,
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
            : Quiet(said, center: true),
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
            child: Quiet(text, center: true),
          );
  }
}
