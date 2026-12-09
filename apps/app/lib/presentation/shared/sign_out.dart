import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Signs the reader out of this device: asked first when that loses
/// something the server does not have (fics downloaded to the phone,
/// reading it has not been told of), saying what. With nothing to lose it
/// is one press, as it was.
///
/// [withoutServer]: the server does not answer, and the sign-in is put
/// down here without it.
Future<void> signOutAsked(
  BuildContext context, {
  required bool withoutServer,
}) async {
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
        if (withoutServer)
          words.unreachableSignOutAsk
        else
          words.accountSignOutAsk,
        if (kept > 0) words.unreachableSignOutDownloads(kept),
        if (untold) words.unreachableSignOutUntold,
      ].join(' '),
      yes: withoutServer ? words.unreachableSignOutYes : words.accountSignOut,
      loses: true,
    );
    if (!yes) return;
  }
  await (withoutServer ? session.signOutHere() : session.signOut());
}
