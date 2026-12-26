import 'dart:async';

import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/work/series.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/hoard/download_part.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/fic_parts.dart';
import 'package:fic_hoard/presentation/shared/in_its_language.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/site_look.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/told_in_turn.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// One fic of the reader's hoard, compact, for finding it among the rest:
/// what it is called and who wrote it, where they are in it, the one thing
/// to do next, and one "More" row with everything else folded under it
/// (what it is about and its tags first).
class FicCard extends StatefulWidget {
  const new(
    this.entry, {
    this.showShelf = false,
    this.asksSteer = false,
    super.key,
  });

  final Entry entry;

  /// Whether "More like this" and "Less like this" are on the card itself,
  /// not under More, with "Don't ask about this one" beside them: where the
  /// screen asks about the fics just finished.
  final bool asksSteer;

  /// Whether the card says which shelf the fic is on: where fics from every
  /// shelf are listed together.
  final bool showShelf;

  @override
  State<FicCard> createState() => _FicCardState();
}

class _FicCardState extends State<FicCard> {
  late final Folds _folds = context.read<Folds>();
  late bool _open = _folds.isOpen(widget.entry.key);

  void _toggle() {
    setState(() => _open = !_open);
    _folds.set(widget.entry.key, _open);
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final e = widget.entry;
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
    final shown = _open ? words.cardLess : words.cardMore;
    final manage = context.read<OfflineDevice?>() == null
        ? words.manage
        : words.manageOnPhone;
    // To a pointer resting on it, whose fic is in sight.
    final described = words.cardMoreSaid(shown, manage);
    // What is pressed on a card is named for its fic to a screen reader:
    // down a list every card has the same, and someone going from button
    // to button is told which fic each is of by its name alone.
    final title = _called(work);
    // (What the way to read it says.)
    final opens = over
        ? words.cardOpen
        : e.lastChapter == 0 && stopped == null
        ? words.cardStart
        : e.unreadChapters > 0
        ? words.cardContinue(e.lastChapter + 1)
        : words.cardOpen;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      // To a screen reader the card is a group, and each thing on it a
      // thing of its own (its title, each line, its bar, each thing to
      // press). Left to be folded together, the card took the title's
      // press and the bar's kind for its own, with the rest inside it.
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Card(
          // (That group is the one above, not another inside it.)
          semanticContainer: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // What is new is drawn over the fic's name, and told to
                // a screen reader after its head: someone going from
                // title to title would hear it, and "Mark as seen", with
                // the fic before.
                if (Hoard.hasNews(e)) ToldInTurn(1, child: _News(e)),
                // As its site lists it: the squares, the title, who wrote
                // it and its fandoms.
                SiteHead(
                  work: work.listed,
                  compact: true,
                  title: FicTitle(
                    title: title,
                    url: work.url,
                    language: work.details.language,
                  ),
                ),
                if (!known) Text(words.cardUnknown, style: muted),
                if (known || widget.showShelf)
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (widget.showShelf)
                        Semantics(
                          label: words.cardOnShelf(shelfName(words, e.status)),
                          excludeSemantics: true,
                          child: Pill(shelfName(words, e.status)),
                        ),
                      if (known)
                        // (How long ago, which fits beside the shelf:
                        // the day itself is under More.)
                        StateLine(
                          complete: work.complete,
                          updatedAt: work.updatedAt,
                          brief: true,
                          saysUnfinished: !isStoryForum(work.site),
                        ),
                      // (Of a fic in several series the first, as its site
                      // lists them: they are all under More, in full.)
                      if (work.details.series.firstOrNull case final part?
                          when known)
                        SeriesLink(part, brief: true),
                    ],
                  ),
                if (position != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(position),
                  ),
                if (posted > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 2),
                    child: LinearProgressIndicator(
                      value: read,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      backgroundColor: colors.line,
                      semanticsLabel: words.cardProgress,
                      semanticsValue: '${(read * 100).round()}%',
                    ),
                  ),
                // (What it is about, and its tags, are under More.)
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // What a reader does with a fic is read it: that is
                    // the one prominent thing to press.
                    Flexible(
                      child: OutsideLink(
                        Uri.parse(work.readUrl),
                        builder: (context, open) => FilledButton(
                          onPressed: open,
                          child: Text(
                            opens,
                            semanticsLabel: words.actionFor(opens, title),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Everything else, on one row: said in full to a
                    // screen reader and to a pointer resting on it.
                    Tooltip(
                      message: described,
                      excludeFromSemantics: true,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: colors.muted,
                        ),
                        onPressed: _toggle,
                        iconAlignment: IconAlignment.end,
                        icon: Icon(
                          _open ? Icons.expand_less : Icons.expand_more,
                        ),
                        // (Said as the button's own words, with whether it
                        // is open. Said around the button, in place of all
                        // the button says, it took the button's press from
                        // a screen reader, and its place for the keyboard.)
                        label: Semantics(
                          expanded: _open,
                          child: Text(
                            shown,
                            semanticsLabel: words.cardMoreSaidFor(
                              shown,
                              title,
                              manage,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.asksSteer && over)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _SteerChoice(e, asked: true),
                  ),
                if (widget.asksSteer && known) _LeaveKudos(e),
                if (_open) _More(e, steers: !widget.asksSteer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What a fic is called on its card: its title, or its link while that
/// is all that is known of it.
String _called(Work work) =>
    work.known && work.title.isNotEmpty ? work.title : work.url;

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

/// "More like this" and "Less like this" for a fic read (or given up on):
/// the moment to say what to suggest next. Each stays pressed.
class _SteerChoice extends StatelessWidget {
  const new(this.entry, {this.asked = false});

  final Entry entry;

  /// Whether the screen asks this about the fic: then not to be asked is an
  /// answer too, and the only one about a fic nothing is known of yet.
  final bool asked;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final e = entry;
    return Semantics(
      container: true,
      label: words.steerGroup,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (e.work.known)
            for (final signal in [Steer.more, Steer.less])
              Pressed(
                label: _steerName(words, signal),
                name: words.actionFor(_steerName(words, signal), e.work.title),
                on: e.signal == signal,
                onPressed: () =>
                    _steer(context, e, e.signal == signal ? null : signal),
              ),
          if (asked)
            OutlinedButton(
              onPressed: () => context.read<Hoard>().stopAsking([e]),
              child: Text(
                words.homeStopAsking(1),
                semanticsLabel: words.actionFor(
                  words.homeStopAsking(1),
                  _called(e.work),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The way to the kudos button of a fic that has been finished, wherever
/// it was read: its site's own page opens there, and the reader presses it
/// (or does not) themselves. Nothing for a fic not finished, or on a site
/// with no kudos.
class _LeaveKudos extends StatelessWidget {
  const new(this.entry);

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final button = kudosAddress(entry.work.id);
    if (entry.status != Shelf.finished || button == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: OutsideLink(
        button,
        builder: (context, open) => OutlinedButton.icon(
          onPressed: open,
          icon: const Icon(Icons.favorite_border, size: 20),
          label: Text(
            words.leaveKudos,
            semanticsLabel: words.actionFor(
              words.leaveKudos,
              _called(entry.work),
            ),
          ),
        ),
      ),
    );
  }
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
          Pill(
            [
              words.cardNewChapters(e.newChapters),
              if (newWords != null && newWords > 0) words.wordCount(newWords),
            ].join(' · '),
            loud: true,
          ),
        if (e.newlyComplete) Pill(words.cardNowComplete, loud: true),
        Tooltip(
          message: words.cardMarkSeenHint,
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.muted),
            onPressed: () =>
                attempt(context, () => context.read<Hoard>().markSeen(e)),
            child: Text(
              words.cardMarkSeen,
              // (Of which fic: see the card's other things to press.)
              semanticsLabel: words.actionFor(
                words.cardMarkSeen,
                _called(e.work),
              ),
              style: const TextStyle(decoration: TextDecoration.underline),
            ),
          ),
        ),
      ],
    );
  }
}

/// Everything else about a fic, folded under the card's "More" row.
class _More extends StatelessWidget {
  const new(this.entry, {required this.steers});

  final Entry entry;

  /// Whether "More like this" and "Less like this" are here (not already
  /// on the card).
  final bool steers;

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
    final summary = work.summary;
    final tags = [...work.relationships, ...work.tags];
    final details = work.details;
    final rating = details.rating;
    final updated = work.updatedAt;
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

    return Column(
      key: ValueKey('more ${e.key}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (e.status != Shelf.dropped && (!known || e.unreadChapters > 0))
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: OutlinedButton(
              onPressed: () =>
                  attempt(context, () => hoard.reach(e, e.lastChapter + 1)),
              child: Text(words.cardMarkRead(e.lastChapter + 1)),
            ),
          ),
        // A fic that has been read (or given up on) is the moment to say
        // what to suggest next.
        if (steers &&
            known &&
            (e.status == Shelf.finished || e.status == Shelf.dropped))
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: _SteerChoice(e),
          ),
        if (steers && known) _LeaveKudos(e),
        // What the fic is about, whole: the card itself says only what
        // it is called, and this is where a reader looks to remember it.
        if (known && summary != null)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: InItsLanguage(
              language: work.details.language,
              words: summary,
              child: Text(summary),
            ),
          ),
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
        DownloadPart(e),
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
          // The day it was last updated: the card says how long ago.
          if (!work.complete && updated != null) ...[
            const SizedBox(height: 6),
            Fact(words.factLastUpdated, [longDate(context, updated)]),
          ],
          // What the squares at the card's head show, in words and by
          // its site's names for them: a square is a letter and a colour,
          // and what it stands for otherwise comes up only over a pointer
          // resting on it.
          if (rating != null ||
              details.warnings.isNotEmpty ||
              details.categories.isNotEmpty) ...[
            const SizedBox(height: 6),
            if (rating != null)
              Fact(work.site == 'ao3' ? words.factRating : words.factRated, [
                rating,
              ]),
            if (details.warnings.isNotEmpty)
              Fact(words.factArchiveWarnings, details.warnings),
            if (details.categories.isNotEmpty)
              Fact(
                details.categories.length > 1
                    ? words.factCategories
                    : words.factCategory,
                details.categories,
              ),
          ],
          if (details.series.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('${words.factSeries}:', style: label),
            for (final part in details.series) SeriesLink(part),
          ],
          // Everyone who wrote it and every fandom of it: the card's
          // own line of them is cut where the line ends.
          if (work.authors.isNotEmpty || work.fandoms.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (work.authors.isNotEmpty)
                  words.factBy(work.authors.join(', ')),
                if (work.fandoms.isNotEmpty)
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
                  ExcludeSemantics(child: Text(words.tagsShown, style: label)),
                  for (final tag in tags.take(30)) Pill(tag),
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
              loses: true,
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
  // What was typed and not saved comes back when the card does (it is
  // drawn again after scrolling far from it).
  late final Drafts _drafts = context.read<Drafts>();
  late final String _about = 'note ${widget.entry.key}';
  late final _text = TextEditingController(
    text: _drafts.of(_about) ?? widget.entry.note ?? '',
  );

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
          autofillHints: notFilledIn,
          controller: _text,
          onChanged: (typed) => _drafts.keep(
            _about,
            typed == (widget.entry.note ?? '') ? null : typed,
          ),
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
            final hoard = context.read<Hoard>();
            var saved = false;
            await attempt(
              context,
              () async => saved = await hoard.annotate(
                widget.entry,
                note.isEmpty ? null : note,
              ),
              done: words.noteSaved,
            );
            if (saved) _drafts.keep(_about, null);
          },
          child: Text(words.noteSave),
        ),
      ],
    );
  }
}
