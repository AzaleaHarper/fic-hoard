import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/clear_of_notice.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Opens an address outside the app: a fic on its site.
typedef OpenLink = Future<void> Function(Uri address);

/// The moment it is. The app asks this, never the clock itself, so a test
/// can say what day it is.
typedef Now = DateTime Function();

/// Why something did not work, in words for the reader: the server's own
/// sentence when it gave one.
String failureText(AppLocalizations words, ApiFailure failure) =>
    switch (failure) {
      // The app is already on its way to the sign-in screen.
      ApiError(signedOut: true) => words.signedOutElsewhere,
      ApiError(:final message) => message,
      // Something in front of the server refused the request itself (too
      // big, not allowed): the server is well, and trying again will not
      // help.
      Unreachable(:final status?) when status < 500 => words.problemRequest(
        status,
      ),
      Unreachable(status: != null) => words.problemServer,
      Unreachable() => words.problemUnreachable,
    };

/// A short confirmation that goes away by itself. It is outside the screens:
/// showing one never redraws what the reader is looking at or typing into.
///
/// [bad] is something that went wrong: it looks it (dark red, where a
/// confirmation is the app's own purple), and stays longer. With [hide]
/// (the words for "Hide this message") it stays until the reader hides
/// it: for what they could not have been watching for.
void say(
  ScaffoldMessengerState messenger,
  String text, {
  bool bad = false,
  String? hide,
}) {
  const light = Color(0xFFFFFFFF);
  // Something that went wrong stays until it is put away: it is not gone
  // before someone slow to read it, or looking elsewhere, has read it.
  final put =
      hide ?? (bad ? AppLocalizations.of(messenger.context).hideMessage : null);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: NoticeSays(
          child: Text(text, style: const TextStyle(color: light)),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: bad
            ? const Color(0xFF7A1A14)
            : const Color(0xFF2A1F45),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          side: BorderSide(
            color: bad ? const Color(0xFFFFB4AB) : const Color(0x33FFFFFF),
          ),
        ),
        duration: Duration(seconds: bad ? 7 : 4),
        action: put == null
            ? null
            : SnackBarAction(
                label: put,
                textColor: light,
                onPressed: messenger.hideCurrentSnackBar,
              ),
      ),
    );
}

/// Does [action]. If the server refuses, says why and leaves everything
/// else as it was; if it worked and there is something to say, says [done].
/// Completes when the action has, and what it changed has been taken in.
Future<void> attempt(
  BuildContext context,
  Future<bool> Function() action, {
  String? done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final words = AppLocalizations.of(context);
  try {
    final did = await action();
    if (did && done != null) say(messenger, done);
  } on ApiFailure catch (failure) {
    // Signed out: the way in, where the reader now is, says so itself.
    if (failure is ApiError && failure.signedOut) return;
    say(messenger, words.didNotWork(failureText(words, failure)), bad: true);
  }
}

/// Shows a dialog that asks the reader something. Only its own buttons
/// close it (and Esc, and a phone's Back): a press that lands beside it
/// does not lose what was typed into it.
///
/// [name] is what the dialog is called where a screen reader is told that
/// it is a dialog, which is in a browser: its title, or what it asks. (The
/// framework says there that it is a dialog and gives that no name: the
/// name it has for one, "Alert", it puts on something inside. A question
/// opened with the keyboard on a dialog that was called nothing.)
Future<T?> showAsked<T>(
  BuildContext context, {
  required String name,
  required WidgetBuilder builder,
}) => showDialog<T>(
  context: context,
  barrierDismissible: false,
  builder: (context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.of(context).maybePop(),
    },
    // (Somewhere inside it for the keyboard to be, from the start.)
    child: Focus(
      autofocus: true,
      skipTraversal: true,
      child: kIsWeb
          ? Semantics(namesRoute: true, label: name, child: builder(context))
          : builder(context),
    ),
  ),
);

/// For a question the reader answers by typing ("Hoard a fic", "Delete my
/// account"): the cursor is in its [box] when the question opens, and on a
/// phone the keyboard comes up with it. ([showAsked] gives the keyboard a
/// place on the question itself; the box asks first.)
///
/// Not for a box that opens with something already in it: there the next
/// thing to do is the question's button, and the keyboard stays down.
mixin CursorInBox<T extends StatefulWidget> on State<T> {
  /// The box's own `focusNode`.
  final box = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) box.requestFocus();
    });
  }

  @override
  void dispose() {
    box.dispose();
    super.dispose();
  }
}

/// Asks before something that cannot be taken back, or that does more than
/// its button says. True when the reader went on. Where going on [loses]
/// something (a fic from the hoard, an account, what is on the phone),
/// its button is red, as the one that led here is: not the green of going
/// on.
Future<bool> confirm(
  BuildContext context, {
  required String question,
  required String yes,
  bool loses = false,
}) async {
  final words = AppLocalizations.of(context);
  final answer = await showAsked<bool>(
    context,
    name: question,
    builder: (context) => AlertDialog(
      content: Text(question),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(words.cancel),
        ),
        FilledButton(
          style: loses
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return answer ?? false;
}
