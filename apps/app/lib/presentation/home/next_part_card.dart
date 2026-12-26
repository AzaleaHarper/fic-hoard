import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/next_part.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/series.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/fic_parts.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/in_its_language.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/site_look.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The part of a series that comes after one just finished: the fic itself
/// where it is known, with the way to read it or to hoard it, and the way
/// to the series' page where it is not.
class NextPartCard extends StatelessWidget {
  const new(this.next, {super.key});

  final NextPart next;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Quiet(words.homeSeriesAfter(next.after.work.title)),
        ),
        if (next.hoarded case final entry?)
          FicCard(entry)
        else if (next.found case final found?)
          _Framed(child: _Found(found))
        else
          _Framed(child: _NotSeen(next)),
      ],
    );
  }
}

/// A card as the hoard's are: to a screen reader a group, and each thing on
/// it a thing of its own.
class _Framed extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      child: Card(
        // (That group is the one above, not another inside it.)
        semanticContainer: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: child,
        ),
      ),
    ),
  );
}

/// The next part as the catalogue has it: what it is, and the way to hoard
/// it.
class _Found extends StatelessWidget {
  const new(this.work);

  final Found work;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final details = work.details;
    final summary = details.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SiteHead(
          work: work.listed,
          compact: true,
          title: FicTitle(
            title: work.title,
            url: work.url,
            language: details.language,
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StateLine(
              complete: work.complete,
              updatedAt: work.updatedAt,
              brief: true,
            ),
            if (details.series.firstOrNull case final part?)
              SeriesLink(part, brief: true),
          ],
        ),
        Text(statsLine(words, work.listed)),
        if (summary != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: InItsLanguage(
              language: details.language,
              words: summary,
              child: Text(
                summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: () => attempt(
            context,
            () => context.read<Hoard>().hoardNext(work),
            done: words.addHoarded(shelfName(words, Shelf.toRead)),
          ),
          icon: const Icon(Icons.add),
          label: Text(
            words.foundHoardIt,
            semanticsLabel: words.foundHoardItFor(work.title),
          ),
        ),
      ],
    );
  }
}

/// A next part nobody on this server has seen: which it would be, and the
/// way to the page that has it if there is one.
class _NotSeen extends StatelessWidget {
  const new(this.next);

  final NextPart next;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final name = next.part.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          words.seriesPart(next.position, name),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(words.homeSeriesLook),
        const SizedBox(height: 8),
        OutsideLink(
          seriesAddress(next.part.id),
          builder: (context, open) => FilledButton(
            onPressed: open,
            child: Text(
              words.homeSeriesOpen,
              semanticsLabel: words.actionFor(words.homeSeriesOpen, name),
            ),
          ),
        ),
      ],
    );
  }
}
