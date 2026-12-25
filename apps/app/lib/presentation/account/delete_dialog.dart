import 'package:fic_hoard/application/account/my_account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Asks for the password before deleting the account: in a box a password
/// manager can fill, and that hides what is typed.
Future<void> showDeleteDialog(BuildContext context) {
  final mine = context.read<MyAccount>();
  final messenger = ScaffoldMessenger.of(context);
  return showAsked<void>(
    context,
    name: AppLocalizations.of(context).deleteAsk,
    builder: (_) => _DeleteDialog(mine: mine, messenger: messenger),
  );
}

class _DeleteDialog extends StatefulWidget {
  const new({required this.mine, required this.messenger});

  final MyAccount mine;
  final ScaffoldMessengerState messenger;

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> with CursorInBox {
  final _password = TextEditingController();
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final words = AppLocalizations.of(context);
    if (_password.text.isEmpty) {
      setState(() => _problem = words.deletePasswordEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await widget.mine.delete(_password.text);
      // The account has gone and the app is back at signing in: this
      // dialog went with the screen it was over.
      say(widget.messenger, words.deleted);
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = failureText(words, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final problem = _problem;
    return AlertDialog(
      title: Text(words.deleteAsk),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(words.deleteAskHelp),
          const SizedBox(height: 16),
          // A form of one box, for whatever fills in forms (the phone's
          // password manager, a browser): done with when the question is
          // put away, and nothing of it to be kept. (Left open, what a
          // browser makes of it stays in the page.)
          AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: TextField(
              controller: _password,
              focusNode: box,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _delete(),
              decoration: InputDecoration(labelText: words.deletePassword),
            ),
          ),
          if (problem != null) ...[
            const SizedBox(height: 12),
            Problem(problem),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(words.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: _busy ? null : _delete,
          child: Text(words.deleteMine),
        ),
      ],
    );
  }
}
