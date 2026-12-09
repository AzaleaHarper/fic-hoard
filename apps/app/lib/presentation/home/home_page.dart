import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/hoard/add_dialog.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:fic_hoard/presentation/shared/about_app.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Home: what is new, what to carry on with, and what was just finished.
class HomePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final hoard = context.watch<Hoard>();
    final entries = hoard.entries;
    if (entries == null) return const HoardNotReady();
    if (entries.isEmpty) return const _Empty();

    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: HoardColors.of(context).muted);
    final news = hoard.news;
    final next = hoard.toContinue;
    final done = hoard.justFinished;
    return PlaceBody(
      cards: true,
      children: [
        SectionHeading(
          words.homeNewTitle,
          action: news.length > 1
              ? OutlinedButton(
                  onPressed: () =>
                      attempt(context, hoard.markSeen, done: words.homeAllSeen),
                  child: Text(words.homeMarkAllSeen),
                )
              : null,
        ),
        if (news.isEmpty)
          Text(words.homeNothingNew, style: muted)
        else
          for (final e in news)
            PlaceCard(
              key: ValueKey('news ${e.key}'),
              child: FicCard(e, key: ValueKey('news ${e.key}')),
            ),
        const SizedBox(height: 12),
        SectionHeading(words.homeContinueTitle),
        if (next.isEmpty) ...[
          // Fics with news are in the first section, not here as well: but
          // they are still being read, and that is said.
          Text(
            hoard.readingHasNews ? words.homeNothingElse : words.homeCaughtUp,
            style: muted,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PlaceLink(
              '/hoard',
              child: TextButton(
                onPressed: () async {
                  await hoard.show(hoard.view.onShelf(Shelf.toRead));
                  if (context.mounted) context.go('/hoard');
                },
                child: Text(words.homePickToRead),
              ),
            ),
          ),
        ] else
          for (final e in next)
            PlaceCard(
              key: ValueKey('next ${e.key}'),
              child: FicCard(e, key: ValueKey('next ${e.key}')),
            ),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionHeading(words.homeFinishedTitle),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(words.homeFinishedText, style: muted),
          ),
          for (final e in done)
            PlaceCard(
              key: ValueKey('done ${e.key}'),
              child: FicCard(
                e,
                // The question above is answered on each card, not under
                // its More.
                asksSteer: true,
                key: ValueKey('done ${e.key}'),
              ),
            ),
          // After the cards it is about, and saying what it does.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              onPressed: hoard.stopAsking,
              child: Text(words.homeStopAsking(done.length)),
            ),
          ),
        ],
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PlaceBody(
      children: [
        const SizedBox(height: 24),
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/icon.png',
              width: 96,
              height: 96,
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(height: 14),
        ScreenHeading(
          2,
          child: Text(
            words.homeEmptyTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(words.homeEmptyText, textAlign: TextAlign.center),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: FilledButton(
            onPressed: () => showAddDialog(context),
            child: Text(words.homeEmptyButton),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: PlaceLink(
            importPath,
            child: TextButton(
              onPressed: () => context.go(importPath),
              child: Text(words.importAList),
            ),
          ),
        ),
        // The quickest way to hoard: sharing a fic's page to the app. On
        // a phone that has it in its Share list, how; in a browser, that
        // it works once the app is installed.
        if (context.read<AboutApp>().takesShares ||
            !context.read<Session>().choosesServer) ...[
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Quiet(
                context.read<AboutApp>().takesShares
                    ? words.homeEmptyShare
                    : words.homeEmptyInstall,
                center: true,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
