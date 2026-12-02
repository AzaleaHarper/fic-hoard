import 'dart:async';

import 'package:fic_hoard/core/api/models.dart';
import 'package:fic_hoard/core/hoard.dart';
import 'package:fic_hoard/core/hoard_view.dart';
import 'package:fic_hoard/core/theme.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/hoard/add_dialog.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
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
  late final _search = TextEditingController(text: context.read<Hoard>().query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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

    return PlaceBody(
      children: [
        Semantics(
          header: true,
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
                _ShelfChip(
                  name: each == null ? words.shelfAll : shelfName(words, each),
                  count: hoard.count(each),
                  chosen: each == shelf,
                  onChosen: () => hoard.show(view.onShelf(each)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _search,
          onChanged: hoard.search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: words.hoardSearch,
            hintText: words.hoardSearchHint,
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        ExpansionTile(
          initiallyExpanded: folds.isOpen('hoard filters'),
          onExpansionChanged: (open) => folds.set('hoard filters', open),
          title: Text(words.hoardFilter(view.filtersOn), style: muted),
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          shape: const Border(),
          collapsedShape: const Border(),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          expandedAlignment: Alignment.topLeft,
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
                Semantics(
                  liveRegion: true,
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
          for (final e in shown) FicCard(e, key: ValueKey('fic ${e.key}')),
      ],
    );
  }
}

/// A shelf to show, with how many fics are on it.
class _ShelfChip extends StatelessWidget {
  const new({
    required this.name,
    required this.count,
    required this.chosen,
    required this.onChosen,
  });

  final String name;
  final int count;
  final bool chosen;
  final VoidCallback onChosen;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final ink = chosen ? colors.onChosen : theme.colorScheme.onSurface;
    return ChoiceChip(
      selected: chosen,
      onSelected: (_) => onChosen(),
      showCheckmark: false,
      backgroundColor: theme.colorScheme.surfaceContainer,
      selectedColor: colors.chosen,
      side: BorderSide(color: chosen ? colors.chosen : colors.edge),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      label: Text.rich(
        TextSpan(
          text: name,
          children: [
            TextSpan(
              text: '  ${number(context, count)}',
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        semanticsLabel: words.shelfCount(count, name),
        style: TextStyle(
          color: ink,
          fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}
