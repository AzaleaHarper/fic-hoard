import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/core/session.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The reader's own account.
class AccountPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final session = context.watch<Session>();
    return ComingPage(
      title: words.tabAccount,
      children: [
        const SizedBox(height: 16),
        Text(words.accountSignedInAs(session.account?.username ?? '')),
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            onPressed: () => context.go(importPath),
            child: Text(words.accountImport),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            onPressed: session.busy ? null : session.signOut,
            child: Text(words.accountSignOut),
          ),
        ),
      ],
    );
  }
}
