import 'package:fic_hoard/application/offline/epub.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Saves [copy], a fic downloaded to the phone, as an EPUB file where the
/// reader chooses (to read in another app, or to put on an e-reader).
Future<void> exportCopy(BuildContext context, KeptCopy copy) async {
  final offline = context.read<OfflineDevice?>();
  final save = offline?.saveBytes;
  if (offline == null || save == null) return;
  final words = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final chapters = <Chapter>[];
  for (var here = 1; here <= copy.count; here++) {
    final chapter = await offline.readKept(copy, here);
    if (chapter == null) {
      say(messenger, words.exportBroken, bad: true);
      return;
    }
    chapters.add(chapter);
  }
  try {
    final saved = await save(
      name: epubName(copy),
      bytes: epubOf(copy, chapters, at: DateTime.now()),
      type: 'application/epub+zip',
    );
    if (saved) say(messenger, words.exportSaved);
  } on Object {
    say(messenger, words.exportNotSaved, bad: true);
  }
}
