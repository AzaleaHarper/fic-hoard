import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/hoard/export_copy.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// A fic's copy on the phone, under Manage: whether it is downloaded (and
/// how far a download has got), and what can be done with the copy. On a
/// device that keeps no copies (a browser), nothing.
class DownloadPart extends StatelessWidget {
  const new(this.entry, {super.key});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final offline = context.read<OfflineDevice?>();
    if (offline == null) return const SizedBox.shrink();
    final downloads = context.watch<Downloads>();
    final outbox = context.read<Outbox?>();
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: HoardColors.of(context).muted,
    );
    final label = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final fic = entry.work.id;
    final copy = downloads.copyOf(fic);
    final run = downloads.running(fic);
    final waiting = downloads.waiting(fic);
    final trouble = downloads.trouble(fic);
    final posted = entry.work.chaptersPosted;
    final kept = copy?.count ?? 0;
    final checked = downloads.checked(fic);

    final said = switch ((run, waiting, trouble)) {
      ((:final got, :final of), _, _) => words.downloadRunning(
        got,
        of ?? posted ?? got,
      ),
      (_, true, _) =>
        downloads.leftAlone(fic)
            ? words.downloadLeftAlone
            : words.downloadWaiting,
      (_, _, final trouble?) => switch (trouble) {
        DownloadTrouble.siteAsks => words.downloadSiteAsks,
        DownloadTrouble.noAnswer => words.downloadNoAnswer,
        DownloadTrouble.notTheChapter => words.downloadNotTheChapter,
        DownloadTrouble.notKept => words.downloadNotKept,
      },
      _ when kept > 0 => words.downloadKept(
        kept,
        longDate(context, copy!.keptAt.toIso8601String()),
      ),
      _ => words.downloadNone,
    };
    final going = run != null || waiting;
    // A look for new chapters that found none changes nothing above: it is
    // said, or the button would seem to have done nothing.
    final nothingNew =
        !going && trouble == null && kept > 0 && checked?.added == 0
        ? words.downloadNothingNew(
            TimeOfDay.fromDateTime(checked!.at.toLocal()).format(context),
          )
        : null;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(words.downloadTitle, style: label),
          const SizedBox(height: 4),
          Text(said, style: trouble != null && !going ? null : muted),
          if (nothingNew != null)
            SaidAsItChanges(child: Text(nothingNew, style: muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (going)
                OutlinedButton(
                  onPressed: () => downloads.stop(fic),
                  child: Text(words.downloadStop),
                )
              else if (kept == 0)
                OutlinedButton(
                  onPressed: () => downloads.download(fic),
                  child: Text(
                    trouble == null ? words.downloadStart : words.downloadAgain,
                  ),
                )
              else ...[
                OutlinedButton(
                  onPressed: () => context.push(
                    readAddress(Uri.parse(entry.work.readUrl), copy: true),
                  ),
                  child: Text(words.downloadRead),
                ),
                OutlinedButton(
                  onPressed: () => downloads.download(fic),
                  child: Text(
                    posted != null && posted > kept
                        ? words.downloadNew(posted - kept)
                        : words.downloadUpdate,
                  ),
                ),
                if (offline.saveBytes != null)
                  OutlinedButton(
                    onPressed: () => unawaited(exportCopy(context, copy!)),
                    child: Text(words.downloadExport),
                  ),
                OutlinedButton(
                  onPressed: () async {
                    await downloads.forget(fic);
                    await outbox?.forget(fic);
                  },
                  child: Text(words.downloadRemove),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
