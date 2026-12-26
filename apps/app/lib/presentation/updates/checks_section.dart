import 'dart:async';

import 'package:fic_hoard/application/updates/update_checks.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/domain/updates/check_record.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Where the reader has the phone check their fics for new chapters: the
/// choice, and what came of the last check.
class ChecksSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final checks = context.watch<UpdateChecks>();
    final last = checks.last;
    return Section(
      title: words.checksTitle,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(words.checksOn),
          subtitle: Text(words.checksOnHelp),
          value: checks.on,
          onChanged: (on) => unawaited(checks.choose(on: on)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(words.checksMobile),
          subtitle: Text(words.checksMobileHelp),
          value: checks.overMobile,
          onChanged: checks.on
              ? (on) => unawaited(checks.chooseMobile(on: on))
              : null,
        ),
        if (checks.on) ...[
          const SizedBox(height: 8),
          SaidAsItChanges(
            child: Quiet(
              last == null ? words.checksNone : _came(context, words, last),
            ),
          ),
          if (last?.oldWebView case (:final package, :final version))
            // Named as the phone's store names it, as the reader does.
            Quiet(
              WebViewPart(package: package, version: version).isChrome
                  ? words.checksOldChrome(version, WebViewPart.oldest)
                  : words.checksOldWebView(version, WebViewPart.oldest),
            )
          else if (last != null && last.unread > 0)
            Quiet(words.checksUnread(last.unread)),
          if (!checks.mayNotify)
            Notice(
              children: [
                Text(words.checksMuted),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => unawaited(checks.openNotifySettings()),
                  child: Text(words.checksMutedOpen),
                ),
              ],
            ),
          for (final MapEntry(key: site, value: asks)
              in (last?.asks ?? const {}).entries)
            Notice(
              children: [
                Text(words.checksAsks(siteName(words, site), asks.fics)),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () =>
                      unawaited(context.read<OpenLink>()(Uri.parse(asks.url))),
                  child: Text(words.checksAsksOpen(siteName(words, site))),
                ),
              ],
            ),
        ],
      ],
    );
  }

  /// What came of the last check, in a sentence. That nothing had to be read
  /// is said only where no fic is left unread for another reason, which
  /// stands below it.
  static String _came(
    BuildContext context,
    AppLocalizations words,
    CheckRecord last,
  ) {
    final date = longDate(context, last.at.toIso8601String());
    final time = TimeOfDay.fromDateTime(last.at.toLocal()).format(context);
    return last.nothingDue && last.unread == 0 && last.asks.isEmpty
        ? words.checksLastNothingDue(date, time, last.news)
        : words.checksLast(date, time, last.read, last.news);
  }
}
