import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

// What a fic's card is made of, wherever the fic is shown: in the hoard,
// as a suggestion, in the catalogue.

/// A fic's title: the heading of its card, and the way to its site.
class FicTitle extends StatelessWidget {
  const new({required this.title, required this.url, super.key});

  /// What to call the fic: its title, or its address while that is all
  /// that is known of it.
  final String title;

  /// Where it is opened.
  final String url;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return OutsideLink(
      Uri.parse(url),
      builder: (context, open) => Tooltip(
        message: words.cardOpenOnSite,
        child: Semantics(
          header: true,
          headingLevel: 3,
          link: true,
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
  }
}

/// "Complete · last chapter 6 May 2024" / "In progress · updated 3 days
/// ago (4 Mar 2026)". With [brief], without the date in brackets.
class StateLine extends StatelessWidget {
  const new({
    required this.complete,
    required this.updatedAt,
    this.brief = false,
    super.key,
  });

  final bool complete;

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
            words.stateInProgress,
            if (updated == null || days == null)
              words.stateUpdateUnknown
            else if (brief)
              words.stateUpdatedBrief(ago(words, days))
            else
              words.stateUpdated(ago(words, days), longDate(context, updated)),
            if (stale) words.stateAbandoned,
          ];
    final line = Text(
      parts.join(' · '),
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

/// A button that stays pressed: a choice that is on or off, and says which
/// to a screen reader.
class Pressed extends StatelessWidget {
  const new({
    required this.label,
    required this.on,
    required this.onPressed,
    super.key,
  });

  final String label;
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
            style: on ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
        ),
      ),
    );
  }
}

/// A few words in a pill. [loud] for news; quiet for a tag.
class Pill extends StatelessWidget {
  const new(this.text, {this.loud = false, super.key});

  final String text;
  final bool loud;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = HoardColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: loud ? scheme.primary : null,
        border: Border.all(color: loud ? scheme.primary : colors.line),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: loud ? FontWeight.w600 : FontWeight.w400,
            color: loud ? scheme.onPrimary : colors.muted,
          ),
        ),
      ),
    );
  }
}
