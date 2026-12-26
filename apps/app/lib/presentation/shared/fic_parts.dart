import 'package:fic_hoard/domain/work/series.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/in_its_language.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

// What a fic's card is made of, wherever the fic is shown: in the hoard,
// as a suggestion, in the catalogue.

/// A fic's title: the heading of its card, and the way to its site.
class FicTitle extends StatelessWidget {
  const new({required this.title, required this.url, this.language, super.key});

  /// What to call the fic: its title, or its address while that is all
  /// that is known of it.
  final String title;

  /// Where it is opened.
  final String url;

  /// The language the fic is written in, as its site names it ("Русский",
  /// "Russian"): what a screen reader is told the title is in. Null: its
  /// site does not say.
  final String? language;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    // A browser tells a thing as a heading or as a link, and of one told
    // as both it makes a heading that leads nowhere: there the heading is
    // a thing of its own around the link. Anywhere else it is one thing,
    // as a phone's screen reader tells it: "heading, link".
    final apart = context.read<RealLink?>() != null;
    // The title is told in the fic's language from outside all of it (in a
    // browser a link is one thing, and what is in it can say no language
    // of its own). What pressing it does is then said to be in the app's:
    // a phone's screen reader takes that; a browser has one language for
    // all that is said of one thing.
    final theirs = languageToTell(context, language, of: title) != null;
    final link = OutsideLink(
      Uri.parse(url),
      builder: (context, open) => Semantics(
        container: apart,
        header: apart ? null : true,
        headingLevel: apart ? null : 3,
        link: true,
        // What comes up over it is what pressing it does: told after its
        // name, and not as the first words of the name.
        hint: theirs ? null : words.cardOpenOnSite,
        attributedHint: theirs
            ? saidByTheApp(context, words.cardOpenOnSite)
            : null,
        child: Tooltip(
          message: words.cardOpenOnSite,
          excludeFromSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: open,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 1,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return InItsLanguage(
      language: language,
      words: title,
      child: apart
          ? Semantics(
              container: true,
              explicitChildNodes: true,
              headingLevel: 3,
              child: link,
            )
          : link,
    );
  }
}

/// "Complete · last chapter 6 May 2024" / "In progress · updated 3 days
/// ago (4 Mar 2026)". With [brief], without the date in brackets.
class StateLine extends StatelessWidget {
  const new({
    required this.complete,
    required this.updatedAt,
    this.brief = false,
    this.saysUnfinished = true,
    super.key,
  });

  final bool complete;

  /// False where the site says only of some fics that they are finished
  /// (the story forums): a fic not said to be is not thereby "In progress".
  final bool saysUnfinished;

  /// The day of its last update, as its site gives it. Null: not known.
  final String? updatedAt;
  final bool brief;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final updated = updatedAt;
    final days = daysSince(updated, context.read<Now>()());
    // An unfinished fic with no update for over a year is flagged, not
    // hidden.
    final stale = !complete && (days ?? 0) > 365;
    final parts = complete
        ? [
            words.stateComplete,
            if (updated != null)
              words.stateLastChapter(longDate(context, updated)),
          ]
        : [
            if (saysUnfinished) words.stateInProgress,
            if (updated == null || days == null)
              words.stateUpdateUnknown
            else if (brief)
              words.stateUpdatedBrief(ago(words, days))
            else
              words.stateUpdated(ago(words, days), longDate(context, updated)),
            if (stale) words.stateAbandoned,
          ];
    final said = parts.join(' · ');
    final line = Text(
      // (A line that starts with what is otherwise its second part starts
      // with a capital all the same.)
      said.isEmpty ? said : said[0].toUpperCase() + said.substring(1),
      style: theme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: complete
            ? theme.colorScheme.primary
            : stale
            ? theme.colorScheme.error
            : colors.warn,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      // The day itself, for a pointer resting on the line (or a long
      // press): the short line only says how long ago. A screen reader is
      // read the line, not this as well.
      child: updated == null
          ? line
          : Tooltip(
              message: words.stateLastUpdated(longDate(context, updated)),
              excludeFromSemantics: true,
              child: line,
            ),
    );
  }
}

/// A fic's place in a series, in words: "Part 2 of Lanterns".
String seriesSaid(AppLocalizations words, SeriesPart part) =>
    switch (part.position) {
      final at? => words.seriesPart(at, part.name),
      null => words.seriesIn(part.name),
    };

/// A fic's place in a series, which opens the series' page on its site: the
/// list of all its parts.
class SeriesLink extends StatelessWidget {
  const new(this.part, {this.brief = false, super.key});

  final SeriesPart part;

  /// Whether a long name is cut where the line ends: on a card, which has
  /// the whole of it under its More.
  final bool brief;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: HoardColors.of(context).muted);
    final said = seriesSaid(words, part);
    return OutsideLink(
      seriesAddress(part.id),
      builder: (context, open) => Semantics(
        container: true,
        link: true,
        hint: words.seriesOpenOnSite,
        child: Tooltip(
          message: words.seriesOpenOnSite,
          excludeFromSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: open,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 1,
                heightFactor: 1,
                // (As the line of its state, which it stands beside where
                // there is room.)
                child: Padding(
                  padding: EdgeInsets.only(top: brief ? 4 : 0),
                  child: Text(
                    said,
                    maxLines: brief ? 1 : null,
                    overflow: brief ? TextOverflow.ellipsis : null,
                    style: muted?.copyWith(
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Rating: Teen And Up Audiences": something a fic's site says of it, by
/// the site's own name for it.
class Fact extends StatelessWidget {
  const new(this.label, this.values, {super.key});

  final String label;

  /// What it says, in the site's order. (Never empty: a site that says
  /// nothing has no line.)
  final List<String> values;

  @override
  Widget build(BuildContext context) => Padding(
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
}

/// A button that stays pressed: a choice that is on or off, and says which
/// to a screen reader.
class Pressed extends StatelessWidget {
  const new({
    required this.label,
    required this.on,
    required this.onPressed,
    this.name,
    super.key,
  });

  final String label;

  /// What a screen reader is told in place of [label]: on a card among
  /// many, which fic the button is for. It starts with [label].
  final String? name;
  final bool on;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return MergeSemantics(
      child: Semantics(
        toggled: on,
        child: OutlinedButton.icon(
          style: on
              ? OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(color: accent, width: 2),
                )
              : null,
          onPressed: onPressed,
          icon: on ? const Icon(Icons.check, size: 18) : null,
          label: Text(
            label,
            semanticsLabel: name,
            style: on ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
        ),
      ),
    );
  }
}

/// A few words in a pill. [loud] for news; [warns] for something wrong
/// with what it is on; quiet for a tag.
class Pill extends StatelessWidget {
  const new(this.text, {this.loud = false, this.warns = false, super.key});

  final String text;
  final bool loud;

  /// In the colour a problem is written in, and not filled: news is
  /// green, and this is not news.
  final bool warns;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = HoardColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: loud ? scheme.primary : null,
        border: Border.all(
          color: loud
              ? scheme.primary
              : warns
              ? scheme.error
              : colors.line,
        ),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: loud || warns ? FontWeight.w600 : FontWeight.w400,
            color: loud
                ? scheme.onPrimary
                : warns
                ? scheme.error
                : colors.muted,
          ),
        ),
      ),
    );
  }
}
