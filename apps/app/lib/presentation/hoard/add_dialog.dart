import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Asks for a fic's link and the shelf for it, and hoards it. Completes
/// when the dialog has gone.
Future<void> showAddDialog(BuildContext context) {
  // The dialog is drawn above the screens, outside what they are given:
  // it is handed what it needs.
  final hoard = context.read<Hoard>();
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  return showAsked<void>(
    context,
    name: AppLocalizations.of(context).hoardAFic,
    builder: (_) => _AddDialog(
      hoard: hoard,
      messenger: messenger,
      onImport: () => router.go(importPath),
    ),
  );
}

class _AddDialog extends StatefulWidget {
  const new({
    required this.hoard,
    required this.messenger,
    required this.onImport,
  });

  final Hoard hoard;
  final ScaffoldMessengerState messenger;

  /// Goes to where a whole list is brought in.
  final VoidCallback onImport;

  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> with CursorInBox {
  final _link = TextEditingController();
  Shelf _shelf = Shelf.toRead;
  String? _problem;
  bool _adding = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final words = AppLocalizations.of(context);
    if (_adding) return;
    if (_link.text.trim().isEmpty) {
      setState(() => _problem = words.addEmpty);
      return;
    }
    setState(() {
      _adding = true;
      _problem = null;
    });
    try {
      final added = await widget.hoard.add(_link.text, _shelf);
      if (added == null || !mounted) return;
      Navigator.of(context).pop();
      final shelf = shelfName(words, added.entry.status);
      say(
        widget.messenger,
        added.had ? words.addAlready(shelf) : words.addHoarded(shelf),
      );
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      setState(
        // The server's sentence for this one names a field of its API: the
        // reader is told what was wrong with what they typed instead.
        () => _problem = failure is ApiError && failure.code == 'invalid'
            ? words.addNotAFic(sitesSaid(words))
            : failureText(words, failure),
      );
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final problem = _problem;
    return AlertDialog(
      scrollable: true,
      title: Text(words.hoardAFic),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Plain text, not an address box: a share often pastes a title
            // with the link somewhere in it.
            TextField(
              autofillHints: notFilledIn,
              controller: _link,
              focusNode: box,
              autocorrect: false,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: words.addLink,
                hintText: words.addLinkHint,
                helperText: words.addLinkHelp(sitesSaid(words)),
                helperMaxLines: 3,
              ),
            ),
            const SizedBox(height: 12),
            Choice<Shelf>(
              label: words.addShelf,
              value: _shelf,
              options: [
                for (final shelf in shelvesInOrder.take(3))
                  (shelf, shelfName(words, shelf, long: true)),
              ],
              onChanged: (shelf) => setState(() => _shelf = shelf),
            ),
            if (problem != null) ...[
              const SizedBox(height: 12),
              Problem(problem),
            ],
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Quiet(words.addImportHint),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onImport();
                  },
                  child: Text(words.importAList),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(words.cancel),
        ),
        FilledButton(
          onPressed: _adding ? null : _submit,
          child: Text(words.addSubmit),
        ),
      ],
    );
  }
}
