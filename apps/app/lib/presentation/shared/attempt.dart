import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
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
void say(ScaffoldMessengerState messenger, String text, {bool bad = false}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: bad ? 7 : 4),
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

/// Asks before something that cannot be taken back, or that does more than
/// its button says. True when the reader went on.
Future<bool> confirm(
  BuildContext context, {
  required String question,
  required String yes,
}) async {
  final words = AppLocalizations.of(context);
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(question),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(words.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return answer ?? false;
}
