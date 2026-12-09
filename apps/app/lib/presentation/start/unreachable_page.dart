import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The server did not answer: said so, with a way forward. This is not
/// "signed out", and not the moment to ask for a password.
class UnreachablePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final session = context.watch<Session>();
    final server = '${session.api?.server ?? ''}';
    final why = session.unreachableWhy;
    return FrontPage(
      page: words.unreachablePage,
      children: [
        const SizedBox(height: 24),
        Semantics(
          liveRegion: true,
          child: Text(
            words.unreachableTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        // Nothing answered, or something did and it was not an answer to
        // use: said apart, with the server's own sentence when it had one.
        Text(switch (why) {
          ApiError() ||
          Unreachable(status: != null) => words.unreachableAnswered(server),
          _ => words.unreachableText(server),
        }),
        if (why is ApiError) ...[const SizedBox(height: 8), Quiet(why.message)],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: session.busy ? null : session.retry,
          child: Text(words.unreachableRetry),
        ),
        // Fics downloaded to the phone are read without it.
        const _Downloaded(),
        // A server that never answers again must not be a dead end: the
        // sign-in kept here can be put down without it.
        if (session.holdsSignIn)
          TextButton(
            onPressed: session.busy ? null : () => _signOutHere(context),
            child: Text(
              session.choosesServer
                  ? words.unreachableSignOutApp
                  : words.unreachableSignOutBrowser,
            ),
          ),
        if (session.choosesServer)
          TextButton(
            onPressed: session.busy ? null : session.forgetServer,
            child: Text(words.authOtherServer),
          ),
      ],
    );
  }
}

/// Signs out without the server: asked first when that loses something the
/// server does not have (fics downloaded, reading not yet told it), saying
/// what.
Future<void> _signOutHere(BuildContext context) async {
  final session = context.read<Session>();
  final words = AppLocalizations.of(context);
  final kept = context.read<OfflineDevice?>() == null
      ? 0
      : context.read<Downloads>().copies.length;
  final untold = await context.read<Outbox?>()?.untold() ?? false;
  if (!context.mounted) return;
  if (kept > 0 || untold) {
    final yes = await confirm(
      context,
      question: [
        words.unreachableSignOutAsk,
        if (kept > 0) words.unreachableSignOutDownloads(kept),
        if (untold) words.unreachableSignOutUntold,
      ].join(' '),
      yes: words.unreachableSignOutYes,
      loses: true,
    );
    if (!yes) return;
  }
  await session.signOutHere();
}

/// The fics downloaded to the phone, to read while the server does not
/// answer: each opens where the reader is in it, as far as the phone
/// knows. Nothing on a device that keeps none.
class _Downloaded extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    if (context.read<OfflineDevice?>() == null) return const SizedBox.shrink();
    final copies = [
      for (final copy in context.watch<Downloads>().copies)
        if (copy.count > 0) copy,
    ]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    if (copies.isEmpty) return const SizedBox.shrink();
    final words = AppLocalizations.of(context);
    final outbox = context.read<Outbox?>();
    Future<void> read(KeptCopy copy) async {
      final known = await outbox?.known(copy.fic);
      // The chapter after the last one read, or the first.
      final next = ((known?.lastChapter ?? 0) + 1).clamp(1, copy.count);
      if (!context.mounted) return;
      await context.push(
        readAddress(
          ficAddress(copy.fic).replace(fragment: 'chapter-$next'),
          copy: true,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            words.unreachableDownloaded,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Quiet(words.unreachableDownloadedHelp),
          const SizedBox(height: 8),
          for (final copy in copies)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: () => read(copy),
                child: Text(words.unreachableRead(copy.title)),
              ),
            ),
        ],
      ),
    );
  }
}
