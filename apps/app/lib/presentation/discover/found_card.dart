import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/fic_parts.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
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
    final details = work.details;
    final shelf = work.shelf;
    final why = _why(words, item.reasons);
    final posted = work.chaptersPosted ?? 0;
    final length = work.words;

    // Sites allow any number of fandoms, pairings and tags, some of them
    // very long: a card shows enough to recognise the fic by, and says how
    // many more there are.
    final authors = details.authors;
    final fandoms = details.fandoms;
    final about = [
      if (authors.isEmpty) words.cardAnonymous else _some(words, authors, 2),
      if (fandoms.isNotEmpty) _some(words, fandoms, 1),
      if (work.site == 'ao3')
        words.siteShortAo3
      else
        siteName(words, work.site),
      if (work.complete)
        words.chapters(posted)
      else
        words.chaptersSoFar(posted),
      if (length != null) words.wordCount(length),
    ];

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
                // The whole width, so that the way to hoard it is at the
                // far edge when it fits beside the title, and under the
                // title when it does not.
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FicTitle(title: work.title, url: work.url),
                      if (shelf != null)
                        Pill(words.foundHoarded(shelfName(words, shelf)))
                      else
                        FilledButton.icon(
                          onPressed: () => attempt(context, () async {
                            final entry = await discover.hoard(view, item);
                            if (entry == null || !context.mounted) return false;
                            say(
                              ScaffoldMessenger.of(context),
                              words.addHoarded(shelfName(words, entry.status)),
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
                    ],
                  ),
                ),
                Text(about.join(' · '), style: muted),
                StateLine(
                  complete: work.complete,
                  updatedAt: work.updatedAt,
                  brief: true,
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
                // Steering is for suggestions: a search is not one.
                if (view == DiscoverView.forYou)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Semantics(
                      container: true,
                      label: words.steerGroup,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (signal, name, noted) in [
                            (Steer.more, words.steerMore, words.steerNotedMore),
                            (Steer.less, words.steerLess, words.steerNotedLess),
                          ])
                            Pressed(
                              label: name,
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
                            child: Text(words.foundNotInterested),
                          ),
                        ],
                      ),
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

/// The first [most] of [names], and how many more there are.
String _some(AppLocalizations words, List<String> names, int most) =>
    names.length <= most
    ? names.join(', ')
    : '${names.take(most).join(', ')} ${words.foundMore(names.length - most)}';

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
    final posted = work.chaptersPosted ?? 0;
    final planned = work.chaptersPlanned;
    final published = details.publishedAt;
    final updated = work.updatedAt;
    final rating = details.rating;
    final language = details.language;

    // A few tags above the fold: the fic is recognised by them before
    // anything is opened.
    final all = [...details.relationships, ...details.tags];
    final shown = <String>[];
    for (final tag in [
      ...details.relationships.take(2),
      ...details.tags.take(4),
    ]) {
      if (shown.isNotEmpty && shown.join(' · ').length + tag.length > 80) break;
      shown.add(tag);
    }
    final more = all.length - shown.length;

    Widget? fact(String label, List<String> values) => values.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: values.join(' · ')),
                ],
              ),
            ),
          );

    final fold = ExpansionTile(
      key: ValueKey(_fold),
      initiallyExpanded: _open,
      onExpansionChanged: (open) {
        _folds.set(_fold, open);
        setState(() => _open = open);
      },
      title: Text(
        _open
            ? words.foundHideDetails
            : more > 0
            ? words.foundDetailsMore(more)
            : words.foundShowDetails,
        style: muted,
      ),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      shape: const Border(),
      collapsedShape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      expandedAlignment: Alignment.topLeft,
      children: [
        if (summary != null) Text(summary),
        ?fact(
          details.fandoms.length > 1
              ? words.factFandomsLabel
              : words.factFandom,
          details.fandoms,
        ),
        ?fact(
          details.relationships.length > 1
              ? words.factPairings
              : words.factPairing,
          details.relationships,
        ),
        ?fact(
          details.authors.length > 1 ? words.factAuthors : words.factAuthor,
          details.authors,
        ),
        ?fact(words.factCharacters, details.characters),
        ?fact(words.tagsLabel, details.tags),
        ?fact(words.factRating, [?rating]),
        ?fact(words.factWarnings, details.warnings),
        ?fact(words.factLanguage, [?language]),
        ?fact(words.factChapters, [
          if (planned != null)
            words.chaptersOf(posted, planned)
          else
            words.chaptersNotAnnounced(posted),
        ]),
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
            child: Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        if (shown.isNotEmpty && !_open)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(shown.join(' · '), style: muted),
          ),
        fold,
      ],
    );
  }
}
