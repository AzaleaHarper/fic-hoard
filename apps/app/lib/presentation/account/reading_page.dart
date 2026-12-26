import 'dart:async';

import 'package:fic_hoard/application/hoard/my_reading.dart';
import 'package:fic_hoard/domain/hoard/reading_numbers.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:fic_hoard/presentation/shared/visits.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The reader's own reading in numbers: what was finished and read, by
/// month, fandom, pairing and tag, and what the numbers leave out.
class ReadingPage extends StatefulWidget {
  const new({super.key});

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> with Visits {
  late final MyReading _reading = context.read<MyReading>();

  @override
  String get path => '/account/reading';

  @override
  void visited() => unawaited(_reading.load());

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _reading,
    builder: (context, _) {
      final words = AppLocalizations.of(context);
      final numbers = _reading.numbers;
      final problem = _reading.problem;
      return PlaceBody(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => context.go('/account'),
              icon: const Icon(Icons.arrow_back),
              label: Text(words.importBack),
            ),
          ),
          ScreenHeading(
            2,
            child: Text(
              words.readingTitle,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 8),
          if (numbers != null)
            ..._counted(context, numbers)
          else if (_reading.serverTooOld)
            Problem(words.readingServerTooOld)
          else if (problem != null) ...[
            Problem(words.readingNotLoaded(failureText(words, problem))),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: _reading.loading ? null : _reading.load,
                child: Text(words.unreachableRetry),
              ),
            ),
          ] else
            Quiet(words.looking),
        ],
      );
    },
  );

  List<Widget> _counted(BuildContext context, ReadingNumbers numbers) {
    final words = AppLocalizations.of(context);
    final all = numbers.all;
    final longest = numbers.longest;
    return [
      Quiet(words.readingSince(longDate(context, numbers.since))),
      const SizedBox(height: 12),
      if (numbers.isEmpty)
        Section(
          title: words.readingNothingTitle,
          children: [
            Quiet(words.readingNothing),
            const SizedBox(height: 10),
            PlaceLink(
              '/hoard',
              child: OutlinedButton(
                onPressed: () => context.go('/hoard'),
                child: Text(words.readingGoToHoard),
              ),
            ),
          ],
        )
      else ...[
        Section(
          title: words.readingInAll,
          children: [
            Text(words.readingFinished(all.finished)),
            const SizedBox(height: 4),
            Text(words.readingChapters(all.chapters)),
            if (all.words > 0) ...[
              const SizedBox(height: 4),
              Text(words.readingWords(all.words)),
            ],
            if (longest != null) ...[
              const SizedBox(height: 4),
              Text(
                words.readingLongest(longest.work.title, longest.work.words!),
              ),
            ],
          ],
        ),
        _Rows(
          kind: 'month',
          title: words.readingByMonth,
          most: 12,
          rows: [
            for (final month in numbers.months)
              (_monthSaid(context, month), _said(words, month.count)),
            // (So that the months add up to what is said in all.)
            if (!numbers.undated.isEmpty)
              (words.readingNoMonth, _said(words, numbers.undated)),
          ],
        ),
        for (final (kind, title, help, found) in [
          (
            'fandom',
            words.readingByFandom,
            words.readingByFandomHelp,
            numbers.fandoms,
          ),
          ('pairing', words.readingByPairing, null, numbers.pairings),
          ('tag', words.readingByTag, null, numbers.tags),
        ])
          if (found.isNotEmpty)
            _Rows(
              kind: kind,
              title: title,
              help: help,
              most: 5,
              rows: [
                for (final each in found) (each.name, _said(words, each.count)),
              ],
            ),
      ],
      Section(
        title: words.readingLeftOut,
        children: [
          for (final line in [
            words.readingWhen,
            words.readingWordsHow,
            words.readingByHand,
            words.readingUnhoarded,
            if (numbers.undated.finished > 0)
              words.readingUndated(numbers.undated.finished),
            if (numbers.importedChapters > 0)
              words.readingImported(numbers.importedChapters),
            if (numbers.unmeasured > 0)
              words.readingUnmeasured(numbers.unmeasured),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Quiet(line),
            ),
        ],
      ),
    ];
  }

  String _monthSaid(BuildContext context, ReadingMonth month) =>
      month.first == month.last
      ? monthOf(context, month.first)
      : AppLocalizations.of(context).readingMonths(
          monthOf(context, month.first),
          monthOf(context, month.last),
        );
}

/// "2 fics finished (24,000 words) · 14 chapters read".
String _said(AppLocalizations words, Count count) => count.isEmpty
    ? words.readingNone
    : [
        if (count.words > 0)
          words.readingFinishedWords(count.finished, count.words)
        else if (count.finished > 0)
          words.readingFinished(count.finished),
        if (count.chapters > 0) words.readingChapters(count.chapters),
      ].join(' · ');

/// A list of names with what was read of each: the first [most] of them,
/// and the rest when asked for.
class _Rows extends StatefulWidget {
  const new({
    required this.kind,
    required this.title,
    required this.most,
    required this.rows,
    this.help,
  });

  final String kind;
  final String title;
  final String? help;
  final int most;
  final List<(String, String)> rows;

  @override
  State<_Rows> createState() => _RowsState();
}

class _RowsState extends State<_Rows> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final rows = widget.rows;
    return Section(
      title: widget.title,
      children: [
        if (widget.help case final help?) Quiet(help),
        for (final (name, said) in _all ? rows : rows.take(widget.most))
          MergeSemantics(
            child: Listed(title: name, about: said),
          ),
        if (rows.length > widget.most) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => setState(() => _all = !_all),
            child: Text(
              _all
                  ? words.readingShowFewer(widget.kind)
                  : words.readingShowAll(widget.kind, rows.length),
            ),
          ),
        ],
      ],
    );
  }
}
