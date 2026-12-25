import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Asks what to call the search Browse shows now, and saves it under that,
/// to come back to. Completes when the dialog has gone.
Future<void> showSaveSearchDialog(BuildContext context) {
  // The dialog is drawn above the screens, outside what they are given:
  // it is handed what it needs.
  final discover = context.read<Discover>();
  final messenger = ScaffoldMessenger.of(context);
  return showAsked<void>(
    context,
    name: AppLocalizations.of(context).browseSaveTitle,
    builder: (_) => _SaveDialog(discover: discover, messenger: messenger),
  );
}

class _SaveDialog extends StatefulWidget {
  const new({required this.discover, required this.messenger});

  final Discover discover;
  final ScaffoldMessengerState messenger;

  @override
  State<_SaveDialog> createState() => _SaveDialogState();
}

class _SaveDialogState extends State<_SaveDialog> {
  // Named by what it asks for until the reader names it: all of it chosen,
  // so that what is typed takes its place. (Open with its box filled in,
  // the question leaves the keyboard down: its button is the next thing.)
  late final _name = TextEditingController(
    text: SavedSearch.nameFor(widget.discover.query),
  )..selection = TextSelection(baseOffset: 0, extentOffset: _nameFor.length);
  late final String _nameFor = SavedSearch.nameFor(widget.discover.query);
  bool _saving = false;
  // Why the last press of Save did not save: said in the dialog, which
  // stays open with what was typed in it.
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _problem = null;
    });
    final words = AppLocalizations.of(context);
    try {
      final saved = await widget.discover.save(_name.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      say(widget.messenger, words.browseSavedAs(saved.name));
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _problem = failureText(words, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(words.browseSaveTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _name,
          builder: (context, typed, _) {
            final named = typed.text.trim().isEmpty ? _nameFor : typed.text;
            // (Said under the box: that saving takes the place of one kept
            // under the name typed, before it is too late to type another.)
            final replaces = widget.discover.savedNamed(named) != null;
            final field = TextField(
              autofillHints: notFilledIn,
              controller: _name,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: words.browseSaveName,
                helperText: replaces
                    ? words.browseSaveReplaces
                    : words.browseSaveKept,
                helperMaxLines: 3,
              ),
            );
            final problem = _problem;
            if (problem == null) return field;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [field, const SizedBox(height: 12), Problem(problem)],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(words.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(words.browseSave),
        ),
      ],
    );
  }
}

/// Asks before forgetting [search], and forgets it. Completes when it is
/// forgotten, or the reader chose not to.
Future<void> forgetSavedSearch(BuildContext context, SavedSearch search) async {
  final discover = context.read<Discover>();
  final messenger = ScaffoldMessenger.of(context);
  final words = AppLocalizations.of(context);
  final sure = await confirm(
    context,
    question: words.browseForgetAsk(search.name),
    yes: words.browseForget,
    loses: true,
  );
  if (!sure) return;
  try {
    await discover.forget(search);
  } on ApiFailure catch (failure) {
    // Signed out: the way in, where the reader now is, says so itself.
    if (failure is ApiError && failure.signedOut) return;
    say(messenger, words.didNotWork(failureText(words, failure)), bad: true);
    return;
  }
  say(messenger, words.browseForgotten(search.name));
}
