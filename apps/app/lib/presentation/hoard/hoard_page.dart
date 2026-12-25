import 'dart:async';
import 'dart:math' as math;

import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_view.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/hoard/add_dialog.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/fold.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:fic_hoard/presentation/shared/tab_chip.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The whole hoard: by shelf, searched, filtered and in the order asked for.
class HoardPage extends StatefulWidget {
  const new({super.key});

  @override
  State<HoardPage> createState() => _HoardPageState();
}

class _HoardPageState extends State<HoardPage> {
  late final Hoard _hoard = context.read<Hoard>();
  late final _search = TextEditingController(text: _hoard.query);

  @override
  void initState() {
    super.initState();
    _hoard.addListener(_follow);
  }

  @override
  void dispose() {
    _hoard
      ..removeListener(_follow)
      ..partWayDown = false;
    _search.dispose();
    super.dispose();
  }

  // The list has scrolled, or grown or shrunk: the hoard is told whether
  // its reader is part-way down it. (The list itself, not a box in it.)
  bool _scrolled(Notification told) {
    final list = switch (told) {
      ScrollUpdateNotification(depth: 0, :final metrics) => metrics,
      ScrollMetricsNotification(depth: 0, :final metrics) => metrics,
      _ => null,
    };
    if (list != null && list.axis == Axis.vertical) {
      _hoard.partWayDown = list.pixels > 0;
    }
    return false;
  }

  // The search can be set from elsewhere (Discover's "see them in your
  // hoard"): the box says what is being searched for.
  void _follow() {
    if (_search.text != _hoard.query) _search.text = _hoard.query;
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final hoard = context.watch<Hoard>();
    final folds = context.read<Folds>();
    if (hoard.entries == null) return const HoardNotReady();

    final view = hoard.view;
    final shown = hoard.shown;
    final fandoms = hoard.fandoms;
    final sites = hoard.sites;
    final narrowed = view.filtersOn > 0 || hoard.query.trim().isNotEmpty;
    final shelf = view.shelf;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: colors.muted);
    final arrived = hoard.arrived;

    return NotificationListener<Notification>(
      onNotification: _scrolled,
      child: PlaceBody(
        cards: true,
        // Fics that came into the hoard somewhere else while its reader was
        // part-way down this list: it has not moved, and they are shown
        // when asked for.
        pinned: arrived == 0
            ? null
            : _Arrived(
                arrived,
                height: math.max(
                  48,
                  MediaQuery.textScalerOf(context).scale(20) + 20,
                ),
              ),
        children: [
          ScreenHeading(
            2,
            child: Text(words.hoardTitle, style: theme.textTheme.headlineSmall),
          ),
          const SizedBox(height: 10),
          Semantics(
            container: true,
            label: words.hoardShelves,
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final each in <Shelf?>[null, ...shelvesInOrder])
                  TabChip(
                    name: each == null
                        ? words.shelfAll
                        : shelfName(words, each),
                    count: hoard.count(each),
                    chosen: each == shelf,
                    onChosen: () => hoard.show(view.onShelf(each)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            autofillHints: notFilledIn,
            controller: _search,
            onChanged: hoard.search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: words.hoardSearch,
              hintText: words.hoardSearchHint,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          Fold(
            open: folds.isOpen('hoard filters'),
            onChanged: (open) => folds.set('hoard filters', open),
            title: Text(words.hoardFilter(view.filtersOn), style: muted),
            children: [
              Choice<Completion>(
                label: words.filterCompletion,
                value: view.completion,
                options: [
                  (Completion.any, words.completionAny),
                  (Completion.complete, words.completionComplete),
                  (Completion.inProgress, words.completionWip),
                ],
                onChanged: (to) => hoard.show(view.withCompletion(to)),
              ),
              if (fandoms.length > 1) ...[
                const SizedBox(height: 8),
                Choice<String?>(
                  label: words.filterFandom,
                  value: view.fandom,
                  options: [
                    (null, words.fandomAll),
                    for (final fandom in fandoms) (fandom, fandom),
                  ],
                  onChanged: (to) => hoard.show(view.inFandom(to)),
                ),
              ],
              if (sites.length > 1) ...[
                const SizedBox(height: 8),
                Choice<String?>(
                  label: words.filterSite,
                  value: view.site,
                  options: [
                    (null, words.siteAll),
                    for (final site in sites) (site, siteName(words, site)),
                  ],
                  onChanged: (to) => hoard.show(view.onSite(to)),
                ),
              ],
              const SizedBox(height: 8),
              Choice<HoardOrder>(
                label: words.filterSort,
                value: view.order,
                options: [
                  (HoardOrder.recentlyRead, words.sortRecent),
                  (HoardOrder.newestUpdate, words.sortNewest),
                  (HoardOrder.oldestUpdate, words.sortOldest),
                  (HoardOrder.mostUnread, words.sortUnread),
                  (HoardOrder.shortest, words.sortShortest),
                  (HoardOrder.longest, words.sortLongest),
                  (HoardOrder.title, words.sortTitle),
                ],
                onChanged: (to) => hoard.show(view.inOrder(to)),
              ),
            ],
          ),
          if (narrowed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  SaidAsItChanges(
                    child: Text(
                      words.hoardShowing(shown.length, hoard.count(shelf)),
                      style: muted,
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      _search.clear();
                      hoard.search('');
                      unawaited(hoard.show(view.unfiltered));
                    },
                    child: Text(words.hoardClear),
                  ),
                ],
              ),
            ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Text(
                    narrowed
                        ? words.hoardNoMatch
                        : shelf == null
                        ? words.hoardEmpty
                        : words.hoardShelfEmpty(shelfName(words, shelf)),
                    textAlign: TextAlign.center,
                  ),
                  if (!narrowed) ...[
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => showAddDialog(context),
                      child: Text(words.hoardAFic),
                    ),
                  ],
                ],
              ),
            )
          else
            for (final e in shown)
              PlaceCard(
                key: ValueKey('fic ${e.key}'),
                child: FicCard(
                  e,
                  // Under "All" each says its shelf.
                  showShelf: shelf == null,
                  key: ValueKey('fic ${e.key}'),
                ),
              ),
        ],
      ),
    );
  }
}

/// The line over the hoard's list that says fics have arrived (hoarded
/// on another device, say) which the list does not show yet, and shows
/// them when asked: the list goes to its top, where they are.
class _Arrived extends StatelessWidget implements PreferredSizeWidget {
  const new(this.count, {required this.height});

  final int count;
  final double height;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: HoardColors.of(context).edge)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: SaidAsItChanges(
              child: Text(
                words.hoardArrived(count),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              context.read<Hoard>().catchUp();
              PlaceBody.toTop(context);
            },
            child: Text(
              words.hoardArrivedShow,
              semanticsLabel: words.hoardArrivedShowSaid(count),
            ),
          ),
        ],
      ),
    );
  }
}
