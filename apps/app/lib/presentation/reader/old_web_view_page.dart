import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:material_ui/material_ui.dart';

/// In place of the reader, on a phone whose own means of showing a web
/// page is too old to read a fic site's page with: what it is, which
/// version the phone has and which is needed, and the way to update it.
/// (Left to itself, the fic's page would load and nothing would ever come
/// of it.)
class OldWebViewPage extends StatelessWidget {
  const new({
    required this.part,
    required this.onUpdate,
    required this.onTryAgain,
    required this.onClose,
    super.key,
  });

  final WebViewPart part;

  /// Goes to where the phone updates it.
  final VoidCallback onUpdate;

  /// Asks the phone again. Null while it is being asked.
  final VoidCallback? onTryAgain;

  /// Leaves the reader.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SaidAsItChanges(
                    child: Text(
                      // Named as the phone's store names it: that is
                      // where the reader goes to update it.
                      part.isChrome
                          ? words.readerOldChrome(
                              part.version,
                              WebViewPart.oldest,
                            )
                          : words.readerOldWebView(
                              part.version,
                              WebViewPart.oldest,
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onUpdate,
                    child: Text(
                      part.isChrome
                          ? words.readerOldChromeUpdate
                          : words.readerOldWebViewUpdate,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: onTryAgain,
                    child: Text(words.readerTryAgain),
                  ),
                  TextButton(
                    onPressed: onClose,
                    child: Text(words.readerClose),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
