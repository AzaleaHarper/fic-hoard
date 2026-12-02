import 'dart:async';

import 'package:fic_hoard/core/api/models.dart';
import 'package:fic_hoard/core/hoard.dart';
import 'package:fic_hoard/core/theme.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// One fic of the reader's hoard: what it is, where they are in it, the
/// one thing to do next, and (folded away) everything else.
class FicCard extends StatelessWidget {
  const new(this.entry, {super.key});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final hoard = context.read<Hoard>();
    final e = entry;
    final work = e.work;
    final known = work.known;
    final posted = work.chaptersPosted ?? 0;
    final stopped = _stopped(words, e);
    final position = known ? _position(context, e, stopped) : null;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: colors.muted);
    final over = e.status == Shelf.finished || e.status == Shelf.dropped;
    // How much of what is posted has been read, 0 to 1.
    final read = posted > 0
        ? (e.lastChapter / posted).clamp(0, 1).toDouble()
        : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        container: true,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (Hoard.hasNews(e)) _News(e),
                _Title(e),
                Text(
                  known ? _byline(words, work) : words.cardUnknown,
                  style: muted,
                ),
                if (known) _StateLine(work),
                if (position != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(position),
                  ),
                if (posted > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 2),
                    child: LinearProgressIndicator(
                      value: read,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      backgroundColor: colors.line,
                      semanticsLabel: words.cardProgress,
                      semanticsValue: '${(read * 100).round()}%',
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // What a reader does with a fic is read it: that is
                    // the one prominent thing to press.
                    FilledButton(
                      onPressed: () =>
                          context.read<OpenLink>()(Uri.parse(work.readUrl)),
                      child: Text(
                        over
                            ? words.cardOpen
                            : e.lastChapter == 0 && stopped == null
                            ? words.cardStart
                            : e.unreadChapters > 0
                            ? words.cardContinue(e.lastChapter + 1)
                            : words.cardOpen,
                      ),
                    ),
                    if (e.status != Shelf.dropped &&
                        (!known || e.unreadChapters > 0))
                      OutlinedButton(
                        onPressed: () => attempt(
                          context,
                          () => hoard.reach(e, e.lastChapter + 1),
                        ),
                        child: Text(words.cardMarkRead(e.lastChapter + 1)),
                      ),
                  ],
                ),
                // A fic that has been read (or given up on) is the moment
                // to say what to suggest next.
                if (known && over)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      container: true,
                      label: words.steerGroup,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final signal in [Steer.more, Steer.less])
                            _Pressed(
                              label: _steerName(words, signal),
                              on: e.signal == signal,
                              onPressed: () => _steer(
                                context,
                                e,
                                e.signal == signal ? null : signal,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                _Manage(e),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _byline(AppLocalizations words, Work work) => [
  if (work.authors.isEmpty) words.cardAnonymous else work.authors.join(', '),
  if (work.fandoms.isNotEmpty) work.fandoms.take(2).join(', '),
].join(' · ');

/// Where the reader stopped inside the chapter they are on, when a reader
/// app has said. Null when they stopped nowhere worth saying.
String? _stopped(AppLocalizations words, Entry e) {
  final place = e.place;
  if (place == null ||
      place.chapter != e.lastChapter + 1 ||
      place.fraction < 0.02 ||
      e.status == Shelf.finished ||
      e.status == Shelf.dropped) {
    return null;
  }
  final percent = (place.fraction * 100).round();
  return words.posStopped(percent < 1 ? 1 : percent, place.chapter);
}

/// One line on where the reader is in the fic and what is left of it.
String _position(BuildContext context, Entry e, String? stopped) {
  final words = AppLocalizations.of(context);
  final work = e.work;
  final posted = work.chaptersPosted ?? 0;
  final length = work.words;
  final finished = e.finishedAt;
  final unreadWords = e.unreadWords;
  return [
    ...switch (e.status) {
      Shelf.finished => [
        if (finished == null)
          words.posFinished
        else
          words.posFinishedOn(longDate(context, finished)),
        words.chapters(posted),
        if (length != null) words.wordCount(length),
        if (e.unreadChapters > 0) words.chaptersAddedSince(e.unreadChapters),
      ],
      Shelf.dropped => [
        words.posDropped(e.lastChapter, posted),
        if (length != null) words.wordCount(length),
      ],
      _ when e.lastChapter == 0 => [
        stopped ?? words.posNotStarted,
        if (work.complete)
          words.chapters(posted)
        else
          words.chaptersSoFar(posted),
        if (length != null) words.wordCount(length),
      ],
      _ when e.unreadChapters == 0 => [
        words.posCaughtUp,
        words.posChapterOfLower(e.lastChapter, posted),
        if (length != null) words.wordCount(length),
      ],
      _ => [
        words.posChapterOf(e.lastChapter, posted),
        ?stopped,
        if (unreadWords == null || unreadWords == 0)
          words.chaptersToRead(e.unreadChapters)
        else
          words.chaptersToReadWords(e.unreadChapters, unreadWords),
      ],
    },
  ].join(' · ');
}

String _steerName(AppLocalizations words, Steer? signal) => switch (signal) {
  null => words.steerUsual,
  Steer.more => words.steerMore,
  Steer.less => words.steerLess,
  Steer.exclude => words.steerExclude,
};

Future<void> _steer(BuildContext context, Entry e, Steer? signal) {
  final words = AppLocalizations.of(context);
  return attempt(
    context,
    () => context.read<Hoard>().steer(e, signal),
    done: switch (signal) {
      null => words.steerNotedUsual,
      Steer.more => words.steerNotedMore,
      Steer.less => words.steerNotedLess,
      Steer.exclude => words.steerNotedExclude,
    },
  );
}

/// What is new about a fic, and the way to stop being told.
class _News extends StatelessWidget {
  const new(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final e = entry;
    final newWords = e.newWords;
    return Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (e.newChapters > 0)
          _Badge(
            [
              words.cardNewChapters(e.newChapters),
              if (newWords != null && newWords > 0) words.wordCount(newWords),
            ].join(' · '),
            loud: true,
          ),
        if (e.newlyComplete) _Badge(words.cardNowComplete, loud: true),
        Tooltip(
          message: words.cardMarkSeenHint,
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.muted),
            onPressed: () =>
                attempt(context, () => context.read<Hoard>().markSeen(e)),
            child: Text(
              words.cardMarkSeen,
              style: const TextStyle(decoration: TextDecoration.underline),
            ),
          ),
        ),
      ],
    );
  }
}

/// A few words in a pill. [loud] for news; quiet for a tag.
class _Badge extends StatelessWidget {
  const new(this.text, {this.loud = false});

  final String text;
  final bool loud;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = HoardColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: loud ? scheme.primary : null,
        border: Border.all(color: loud ? scheme.primary : colors.line),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: loud ? FontWeight.w600 : FontWeight.w400,
            color: loud ? scheme.onPrimary : colors.muted,
          ),
        ),
      ),
    );
  }
}

/// The fic's name, which opens it on its site.
class _Title extends StatelessWidget {
  const new(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final work = entry.work;
    return Tooltip(
      message: words.cardOpenOnSite,
      child: Semantics(
        header: true,
        link: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => context.read<OpenLink>()(Uri.parse(work.url)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: 1,
              child: Text(
                work.known && work.title.isNotEmpty ? work.title : work.url,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Complete · last chapter 6 May 2024" / "In progress · updated 3 days
/// ago (4 Mar 2026)".
class _StateLine extends StatelessWidget {
  const new(this.work);

  final Work work;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final updated = work.updatedAt;
    final days = daysSince(updated, context.read<Hoard>().now);
    // An unfinished fic with no update for over a year is flagged, not
    // hidden.
    final stale = !work.complete && (days ?? 0) > 365;
    final parts = work.complete
        ? [
            words.stateComplete,
            if (updated != null)
              words.stateLastChapter(longDate(context, updated)),
          ]
        : [
            words.stateInProgress,
            if (updated == null || days == null)
              words.stateUpdateUnknown
            else
              words.stateUpdated(ago(words, days), longDate(context, updated)),
            if (stale) words.stateAbandoned,
          ];
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        parts.join(' · '),
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: work.complete
              ? theme.colorScheme.primary
              : stale
              ? theme.colorScheme.error
              : colors.warn,
        ),
      ),
    );
  }
}

/// A button that stays pressed: a choice that is on is marked, not
/// shouted. The solid green is for the one thing to do next.
class _Pressed extends StatelessWidget {
  const new({required this.label, required this.on, required this.onPressed});

  final String label;
  final bool on;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return MergeSemantics(
      child: Semantics(
        toggled: on,
        child: OutlinedButton.icon(
          style: on
              ? OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(color: accent, width: 2),
                )
              : null,
          onPressed: onPressed,
          icon: on ? const Icon(Icons.check, size: 18) : null,
          label: Text(
            label,
            style: on ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
        ),
      ),
    );
  }
}

/// Everything else about a fic, folded away under the one thing to do next.
class _Manage extends StatelessWidget {
  const new(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final hoard = context.read<Hoard>();
    final folds = context.read<Folds>();
    final e = entry;
    final work = e.work;
    final known = work.known;
    final posted = work.chaptersPosted ?? 0;
    final summary = work.summary;
    final tags = [...work.relationships, ...work.tags];
    final label = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final muted = theme.textTheme.bodyMedium?.copyWith(color: colors.muted);

    Future<void> moveTo(Shelf shelf) async {
      // Finished says "I have read all of it", and counts every chapter as
      // read: with chapters still unread that is asked first.
      if (shelf == Shelf.finished && e.unreadChapters > 0) {
        final sure = await confirm(
          context,
          question: words.confirmFinish(posted),
          yes: words.confirmFinishYes,
        );
        if (!sure || !context.mounted) return;
      }
      await attempt(
        context,
        () => hoard.move(e, shelf),
        done: words.movedTo(shelfName(words, shelf)),
      );
    }

    return ExpansionTile(
      key: ValueKey('manage ${e.key}'),
      initiallyExpanded: folds.isOpen(e.key),
      onExpansionChanged: (open) => folds.set(e.key, open),
      title: Text(words.manage, style: muted),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 4),
      shape: const Border(),
      collapsedShape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      expandedAlignment: Alignment.topLeft,
      children: [
        Choice<Shelf>(
          label: words.manageShelf,
          value: e.status,
          options: [
            for (final shelf in shelvesInOrder)
              (shelf, shelfName(words, shelf, long: true)),
          ],
          onChanged: (shelf) {
            if (shelf != e.status) unawaited(moveTo(shelf));
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(words.manageChapter, style: label),
            OutlinedButton(
              onPressed: e.lastChapter <= 0
                  ? null
                  : () => attempt(
                      context,
                      () => hoard.reach(e, e.lastChapter - 1, reread: true),
                    ),
              child: Text('− 1', semanticsLabel: words.chapterBack),
            ),
            Text(
              posted > 0
                  ? words.chapterReached(e.lastChapter, posted)
                  : number(context, e.lastChapter),
            ),
            OutlinedButton(
              onPressed: () =>
                  attempt(context, () => hoard.reach(e, e.lastChapter + 1)),
              child: Text('+ 1', semanticsLabel: words.chapterForward),
            ),
            if (e.unreadChapters > 1)
              OutlinedButton(
                onPressed: () async {
                  final sure = await confirm(
                    context,
                    question: words.confirmAllRead(posted),
                    yes: words.markAllRead,
                  );
                  if (!sure || !context.mounted) return;
                  await attempt(context, () => hoard.reach(e, posted));
                },
                child: Text(words.markAllRead),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(words.manageRating, style: label),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var stars = 1; stars <= 5; stars++)
                  IconButton(
                    tooltip: words.stars(stars),
                    isSelected: (e.rating ?? 0) >= stars,
                    icon: Icon(Icons.star_border, color: colors.muted),
                    selectedIcon: Icon(Icons.star, color: colors.warn),
                    // Pressing the rating it has takes the rating away.
                    onPressed: () => attempt(
                      context,
                      () => hoard.rate(e, e.rating == stars ? null : stars),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Note(e, key: ValueKey('note ${e.key}')),
        if (known) ...[
          const SizedBox(height: 12),
          Choice<Steer?>(
            label: words.manageSuggestions,
            value: e.signal,
            options: [
              for (final signal in [null, ...Steer.values])
                (signal, _steerName(words, signal)),
            ],
            onChanged: (signal) {
              if (signal != e.signal) unawaited(_steer(context, e, signal));
            },
          ),
          if (e.signal == Steer.more || e.signal == Steer.less) ...[
            const SizedBox(height: 8),
            Text(
              words.aspectsLegend(_steerName(words, e.signal)),
              style: label,
            ),
            for (final (aspect, name) in [
              ('pairing', words.aspectPairing),
              ('tropes', words.aspectTropes),
              ('fandom', words.aspectFandom),
              ('author', words.aspectAuthor),
              ('length', words.aspectLength),
            ])
              CheckboxListTile(
                value: e.aspects.contains(aspect),
                title: Text(name),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (on) => attempt(
                  context,
                  () => hoard.steerBy(e, [
                    for (final held in e.aspects)
                      if (held != aspect) held,
                    if (on ?? false) aspect,
                  ]),
                ),
              ),
          ],
          if (summary != null) ...[const SizedBox(height: 12), Text(summary)],
          if (work.authors.length > 2 || work.fandoms.length > 2) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (work.authors.length > 2)
                  words.factBy(work.authors.join(', ')),
                if (work.fandoms.length > 2)
                  words.factFandoms(work.fandoms.join(' · ')),
              ].join(' '),
              style: muted,
            ),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Semantics(
              container: true,
              label: words.tagsLabel,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final tag in tags.take(30)) _Badge(tag),
                  if (tags.length > 30)
                    Text(words.tagsMore(tags.length - 30), style: muted),
                ],
              ),
            ),
          ],
        ],
        const SizedBox(height: 14),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
            side: BorderSide(color: theme.colorScheme.error),
          ),
          onPressed: () async {
            final sure = await confirm(
              context,
              question: words.confirmUnhoard,
              yes: words.unhoard,
            );
            if (!sure || !context.mounted) return;
            await attempt(
              context,
              () => hoard.unhoard(e),
              done: words.unhoarded,
            );
          },
          child: Text(words.unhoard),
        ),
      ],
    );
  }
}

/// The reader's own note on a fic.
class _Note extends StatefulWidget {
  const new(this.entry, {super.key});

  final Entry entry;

  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  late final _text = TextEditingController(text: widget.entry.note ?? '');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _text,
          minLines: 2,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: words.manageNote,
            hintText: words.noteHint,
            helperText: words.notePrivate,
            helperMaxLines: 2,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 8),
        // As wide as its words: stretched, it reads as another box.
        OutlinedButton(
          onPressed: () async {
            final note = _text.text.trim();
            await attempt(
              context,
              () => context.read<Hoard>().annotate(
                widget.entry,
                note.isEmpty ? null : note,
              ),
              done: words.noteSaved,
            );
          },
          child: Text(words.noteSave),
        ),
      ],
    );
  }
}
