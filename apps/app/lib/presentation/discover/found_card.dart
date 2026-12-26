import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/work/series.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/fic_parts.dart';
import 'package:fic_hoard/presentation/shared/fold.dart';
import 'package:fic_hoard/presentation/shared/in_its_language.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/site_look.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// A fic of the catalogue the reader does not have (or did not, when the
/// list was fetched): what it is, why it is suggested when it is, and the
/// way to hoard it. What the reader does to it is shown on the card; the
/// list is not fetched again under their finger.
class FoundCard extends StatelessWidget {
  const new(this.item, {required this.view, super.key});

  final Suggestion item;

  /// The list it is in.
  final DiscoverView view;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: HoardColors.of(context).muted,
    );
    final discover = context.read<Discover>();
    final work = item.work;
    final shelf = work.shelf;
    final why = _why(words, item.reasons);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      // To a screen reader the card is a group, and each thing on it a
      // thing of its own (its title, each line, its bar, each thing to
      // press). Left to be folded together, the card took the title's
      // press and the bar's kind for its own, with the rest inside it.
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Card(
          // (That group is the one above, not another inside it.)
          semanticContainer: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // As its site lists it; that it is hoarded already, at the
                // far edge of its title.
                SiteHead(
                  work: work.listed,
                  title: FicTitle(
                    title: work.title,
                    url: work.url,
                    language: work.details.language,
                  ),
                  beside: shelf == null
                      ? null
                      : Pill(words.foundHoarded(shelfName(words, shelf))),
                ),
                const SizedBox(height: 4),
                Text(statsLine(words, work.listed), style: muted),
                StateLine(
                  complete: work.complete,
                  updatedAt: work.updatedAt,
                  brief: true,
                  saysUnfinished: !isStoryForum(work.site),
                ),
                // The strongest reason only: the card says why in a line
                // or two; the rest is under the details.
                if (why.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      why.first,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                _Details(item, view: view, why: why),
                // The way to hoard it: under what the card says of the
                // fic, first of its buttons, where the hoard's card has
                // the way to read on. (At the far edge of the title it
                // went under a title too long to stand beside, between
                // the title and who wrote it: on one card here, on the
                // next there.) Then the buttons that steer, on its line
                // where there is room for them (a wide window), and
                // under it where there is not. Steering is for
                // suggestions: a search is not one.
                if (shelf == null || view == DiscoverView.forYou)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (shelf == null)
                          FilledButton.icon(
                            onPressed: () => attempt(context, () async {
                              final entry = await discover.hoard(view, item);
                              if (entry == null || !context.mounted) {
                                return false;
                              }
                              say(
                                ScaffoldMessenger.of(context),
                                words.addHoarded(
                                  shelfName(words, entry.status),
                                ),
                              );
                              return true;
                            }),
                            icon: const Icon(Icons.add),
                            // A screen reader going from button to button is
                            // told which fic each one hoards.
                            label: Text(
                              words.foundHoardIt,
                              semanticsLabel: words.foundHoardItFor(work.title),
                            ),
                          ),
                        if (view == DiscoverView.forYou)
                          Semantics(
                            container: true,
                            label: words.steerGroup,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final (signal, name, noted) in [
                                  (
                                    Steer.more,
                                    words.steerMore,
                                    words.steerNotedMore,
                                  ),
                                  (
                                    Steer.less,
                                    words.steerLess,
                                    words.steerNotedLess,
                                  ),
                                ])
                                  Pressed(
                                    label: name,
                                    // (As "Hoard it" before it: which fic it is
                                    // for.)
                                    name: words.actionFor(name, work.title),
                                    on: work.signal == signal,
                                    onPressed: () => attempt(context, () async {
                                      final said = await discover.steer(
                                        view,
                                        item,
                                        signal,
                                      );
                                      if (said == null || !context.mounted) {
                                        return false;
                                      }
                                      say(
                                        ScaffoldMessenger.of(context),
                                        said.signal == null
                                            ? words.steerNotedUsual
                                            : noted,
                                      );
                                      return true;
                                    }),
                                  ),
                                OutlinedButton(
                                  onPressed: () => attempt(
                                    context,
                                    () => discover.hide(view, item),
                                    done: words.foundHidden,
                                  ),
                                  child: Text(
                                    words.foundNotInterested,
                                    semanticsLabel: words.actionFor(
                                      words.foundNotInterested,
                                      work.title,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Why a fic is suggested: one sentence per fic on the reader's side.
/// "Shares the pairing X and the tag Y with Z."
List<String> _why(AppLocalizations words, List<Reason> reasons) {
  final groups = <String, ({bool explicit, List<String> parts})>{};
  for (final reason in reasons) {
    final group = groups.putIfAbsent(
      reason.because,
      () => (explicit: reason.explicit, parts: []),
    );
    group.parts.add(switch (reason.kind) {
      'relationship' => words.whyPairing(reason.tag),
      'fandom' => words.whyFandom(reason.tag),
      'author' => words.whyAuthor(reason.tag),
      'character' => words.whyCharacter(reason.tag),
      _ => words.whyTag(reason.tag),
    });
  }
  return [
    for (final MapEntry(key: because, value: group) in groups.entries)
      if (group.explicit)
        words.foundWhyExplicit(because, _listed(words, group.parts))
      else
        words.foundWhy(_listed(words, group.parts), because),
  ];
}

/// "a", "a and b", "a, b and c".
String _listed(AppLocalizations words, List<String> parts) => parts.length < 2
    ? parts.join()
    : words.listAnd(parts.take(parts.length - 1).join(', '), parts.last);

/// Everything known about the fic, folded away: a card is short until
/// asked. Folded, it shows the start of the author's summary; open, the
/// whole of it.
class _Details extends StatefulWidget {
  const new(this.item, {required this.view, required this.why});

  final Suggestion item;
  final DiscoverView view;
  final List<String> why;

  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  late final Folds _folds = context.read<Folds>();
  late bool _open = _folds.isOpen(_fold);

  // Each list folds its own cards: a fic opened among the suggestions is
  // not found open in the catalogue.
  String get _fold => 'found ${widget.view.name} ${widget.item.work.key}';

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: colors.muted);
    final work = widget.item.work;
    final details = work.details;
    final summary = details.summary;
    final published = details.publishedAt;
    final updated = work.updatedAt;
    final rating = details.rating;
    final language = details.language;

    // Its tags above the fold, in its site's order, as many as fit in a
    // line or two: the fic is recognised by them before anything is
    // opened.
    final (:spans, left: more) = tagLine(details);

    Widget? fact(String label, List<String> values) =>
        values.isEmpty ? null : Fact(label, values);

    final shown = _open
        ? words.foundHideDetails
        : more > 0
        ? words.foundDetailsMore(more)
        : words.foundShowDetails;
    final fold = Fold(
      key: ValueKey(_fold),
      open: _open,
      onChanged: (open) {
        _folds.set(_fold, open);
        setState(() => _open = open);
      },
      title: shown,
      // (Of which fic: down the list every card has this line.)
      said: words.actionFor(shown, work.title),
      children: [
        if (summary != null)
          InItsLanguage(
            language: language,
            words: summary,
            child: Text(summary),
          ),
        // In the order, and by the names, its site gives them.
        ?fact(work.site == 'ao3' ? words.factRating : words.factRated, [
          ?rating,
        ]),
        ?fact(words.factArchiveWarnings, details.warnings),
        ?fact(
          details.categories.length > 1
              ? words.factCategories
              : words.factCategory,
          details.categories,
        ),
        ?fact(
          details.fandoms.length > 1
              ? words.factFandomsLabel
              : words.factFandom,
          details.fandoms,
        ),
        ?fact(
          details.relationships.length > 1
              ? words.factRelationships
              : words.factRelationship,
          details.relationships,
        ),
        ?fact(words.factCharacters, details.characters),
        ?fact(tagsName(words, work.site), details.tags),
        ?fact(
          details.authors.length > 1 ? words.factAuthors : words.factAuthor,
          details.authors,
        ),
        ?fact(words.factSeries, [
          for (final part in details.series) seriesSaid(words, part),
        ]),
        ?fact(words.factLanguage, [?language]),
        if (work.words != null)
          ?fact(words.factWords, [words.wordsNumber(work.words!)]),
        ?fact(words.factChapters, [chaptersMark(work.listed)]),
        for (final (name, count) in readerCounts(words, work.site, details))
          ?fact(name, [words.wordsNumber(count)]),
        ?fact(words.factFirstPosted, [
          if (published != null) longDate(context, published),
        ]),
        ?fact(words.factLastUpdated, [
          if (updated != null) longDate(context, updated),
        ]),
        if (widget.why.length > 1)
          ?fact(words.foundAlsoBecause, [widget.why.skip(1).join(' ')]),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            summary != null ? words.foundSummaryOwn : words.foundNoSummary,
            style: muted,
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutsideLink(
            Uri.parse(work.url),
            builder: (context, open) => TextButton.icon(
              onPressed: open,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(words.foundOpenOn(siteName(words, work.site))),
            ),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary != null && !_open)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: InItsLanguage(
              language: language,
              words: summary,
              child: Text(
                summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        if (spans.isNotEmpty && !_open)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text.rich(TextSpan(children: spans), style: muted),
          ),
        fold,
      ],
    );
  }
}
