import 'dart:async';

import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The fic link in what a share sheet sent: the address itself, or the
/// first one in the words that came with it (a share often sends a title
/// with the link somewhere in it).
String? sharedLink(Map<String, String> shared) {
  final direct = shared['url']?.trim() ?? '';
  if (direct.isNotEmpty) return direct;
  return RegExp(r'https?://\S+')
      .firstMatch('${shared['text'] ?? ''} ${shared['title'] ?? ''}')
      ?.group(0);
}

/// Where a link shared to the app arrives. It is hoarded, and the reader
/// is shown their hoard and told what happened: this screen is only on
/// the way there.
class SharePage extends StatefulWidget {
  const new({required this.shared, super.key});

  /// What was shared, as the address carried it: `url`, `text`, `title`.
  final Map<String, String> shared;

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
  @override
  void initState() {
    super.initState();
    // Once this screen has been drawn: going elsewhere redraws.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_take()));
  }

  Future<void> _take() async {
    if (!mounted) return;
    final words = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final hoard = context.read<Hoard>();
    final link = sharedLink(widget.shared);
    // To the hoard first, in place of this address: going back, or loading
    // the page again, does not share the link a second time.
    context.go('/hoard');
    // What goes wrong here stays until it is hidden: the reader was in
    // another app when it happened.
    if (link == null) {
      say(messenger, words.shareNothing, bad: true, hide: words.hideMessage);
      return;
    }
    // Whether the fic is new to the hoard is only known once the hoard is.
    await _loaded(hoard);
    try {
      final added = await hoard.add(link, Shelf.toRead);
      if (added == null) return;
      // Shown where it now is: a hoard left on another shelf would not
      // show the fic that was just shared.
      if (hoard.view.shelf != null && hoard.view.shelf != added.entry.status) {
        await hoard.show(hoard.view.onShelf(added.entry.status));
      }
      final shelf = shelfName(words, added.entry.status);
      say(
        messenger,
        added.had ? words.addAlready(shelf) : words.addHoarded(shelf),
      );
    } on ApiFailure catch (failure) {
      // Signed out: the way in, where the reader now is, says so itself.
      if (failure is ApiError && failure.signedOut) return;
      say(
        messenger,
        failure is ApiError && failure.code == 'invalid'
            ? words.addNotAFic(sitesSaid(words))
            : words.didNotWork(failureText(words, failure)),
        bad: true,
        hide: words.hideMessage,
      );
    }
  }

  static Future<void> _loaded(Hoard hoard) async {
    if (!hoard.loading) return;
    final done = Completer<void>();
    void look() {
      if (!hoard.loading && !done.isCompleted) done.complete();
    }

    hoard.addListener(look);
    await done.future;
    hoard.removeListener(look);
  }

  @override
  Widget build(BuildContext context) =>
      PlaceBody(children: [Quiet(AppLocalizations.of(context).looking)]);
}
