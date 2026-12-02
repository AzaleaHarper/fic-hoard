import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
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
    return FrontPage(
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
        Text(words.unreachableText('${session.api?.server ?? ''}')),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: session.busy ? null : session.retry,
          child: Text(words.unreachableRetry),
        ),
        // A server that never answers again must not be a dead end: the
        // sign-in kept here can be put down without it.
        if (session.holdsSignIn)
          TextButton(
            onPressed: session.busy ? null : session.signOutHere,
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
