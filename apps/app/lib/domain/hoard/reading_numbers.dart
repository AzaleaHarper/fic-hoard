import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/reading_log.dart';
import 'package:fic_hoard/domain/work/names.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// A step back this soon after a step forward takes it back (a chapter
/// marked read by mistake, "Undo"); a later one is the reader going back to
/// read again.
const takenBackWithin = Duration(hours: 1);

/// Fics finished and chapters read: in all, in a month, or of one fandom.
class Count {
  /// Fics finished.
  int finished = 0;

  /// The words of those of them whose length is known.
  int words = 0;

  /// Chapters read. One read again is counted again.
  int chapters = 0;

  bool get isEmpty => finished == 0 && chapters == 0;
}

/// A month (or, with nothing in it, a run of them), as the reader's own
/// clock has it.
class ReadingMonth {
  new(this.first, this.last, this.count);

  /// The first day of the month, or of the first of a run of empty ones.
  final DateTime first;

  /// The first day of the last month of the run: [first] for one month.
  final DateTime last;

  final Count count;
}

/// What there is of one fandom, pairing or tag.
class ReadingOf {
  new(this.name);

  /// As the reader's fic writes it: the one most recently hoarded.
  final String name;
  final count = Count();
}

/// The reader's reading in numbers, out of what was written down and
/// nothing else: nothing here is worked out from an average or guessed.
///
/// What was not written down is told apart, so that a screen can say so:
/// a fic that was already finished when it came into the hoard has no month
/// ([undated]), a chapter that came with an import is not counted
/// ([importedChapters]), and a fic nobody knows the length of has no words
/// ([unmeasured]).
class ReadingNumbers {
  /// [local] is a moment as the reader's own clock has it.
  factory(
    List<Entry> hoard,
    ReadingLog log, {
    required DateTime now,
    DateTime Function(DateTime)? local,
  }) {
    final here = local ?? (at) => at.toLocal();
    DateTime? month(String? at) {
      final when = at == null ? null : DateTime.tryParse(at);
      if (when == null) return null;
      final day = here(when);
      return DateTime(day.year, day.month);
    }

    final all = Count();
    final byMonth = <DateTime, Count>{};
    final byFic = <String, Count>{};
    final undated = Count();
    var unmeasured = 0;
    var importedChapters = 0;
    Entry? longest;

    for (final step in _steps(log.moves)) {
      if (step.imported) {
        importedChapters += step.chapters;
        continue;
      }
      final counts = [
        all,
        byFic[step.key] ??= Count(),
        if (month(step.at) case final its?) byMonth[its] ??= Count(),
      ];
      for (final count in counts) {
        count.chapters += step.chapters;
      }
    }

    // The fics that something read here, not brought in, reached the end of
    // the moment they were hoarded.
    final readOnArrival = {
      for (final move in log.moves)
        if (!move.imported) '${move.key} ${move.at}',
    };
    for (final e in hoard) {
      if (e.status != Shelf.finished) continue;
      final words = e.work.words;
      if (words == null) unmeasured++;
      if (words != null && words > (longest?.work.words ?? 0)) longest = e;
      final its = month(e.finishedAt);
      final arrivedSo =
          e.finishedAt == e.addedAt &&
          !readOnArrival.contains('${e.key} ${e.finishedAt}');
      final dated = its != null && !arrivedSo;
      final counts = [
        all,
        byFic[e.key] ??= Count(),
        if (dated) byMonth[its] ??= Count() else undated,
      ];
      for (final count in counts) {
        count
          ..finished += 1
          ..words += words ?? 0;
      }
    }

    List<ReadingOf> by(
      List<String> Function(Work) names,
      String Function(String) key,
    ) => _by(hoard, byFic, names, key);

    return ReadingNumbers._(
      since: log.since,
      all: all,
      months: _inOrder(byMonth, month(log.since), here(now)),
      fandoms: by((work) => work.fandoms, fandomKey),
      pairings: by((work) => work.relationships, _pairing),
      tags: by((work) => work.tags, fold),
      longest: longest,
      undated: undated,
      unmeasured: unmeasured,
      importedChapters: importedChapters,
    );
  }

  new _({
    required this.since,
    required this.all,
    required this.months,
    required this.fandoms,
    required this.pairings,
    required this.tags,
    required this.longest,
    required this.undated,
    required this.unmeasured,
    required this.importedChapters,
  });

  /// When the record begins.
  final String since;
  final Count all;

  /// The newest first, from this month back to the one the record begins
  /// in: months with nothing in them are there too, as one.
  final List<ReadingMonth> months;

  /// The most finished first, then the most chapters read.
  final List<ReadingOf> fandoms;
  final List<ReadingOf> pairings;
  final List<ReadingOf> tags;

  /// The longest fic finished.
  final Entry? longest;

  /// The fics that were finished already when they were hoarded: in
  /// [all], and in none of the [months].
  final Count undated;

  /// Finished fics whose length is not known.
  final int unmeasured;

  /// Chapters that came with an import, and are not counted.
  final int importedChapters;

  bool get isEmpty => all.isEmpty;
}

/// Chapters read in one go.
class _Step {
  new(this.move) : to = move.toChapter;

  final Move move;
  int to;

  String get key => move.key;
  String get at => move.at;
  bool get imported => move.imported;
  int get chapters => to - move.fromChapter;
}

// Every step forward, less what was taken back soon after.
List<_Step> _steps(List<Move> moves) {
  final byFic = <String, List<_Step>>{};
  for (final move in moves) {
    final steps = byFic[move.key] ??= [];
    if (move.toChapter > move.fromChapter) {
      steps.add(_Step(move));
      continue;
    }
    final back = DateTime.tryParse(move.at);
    while (steps.isNotEmpty && steps.last.to > move.toChapter) {
      final last = steps.last;
      final read = DateTime.tryParse(last.at);
      if (back == null ||
          read == null ||
          back.difference(read).abs() > takenBackWithin) {
        break;
      }
      if (last.move.fromChapter < move.toChapter) {
        last.to = move.toChapter;
      } else {
        steps.removeLast();
      }
    }
  }
  return [for (final steps in byFic.values) ...steps];
}

// (Someone whose clock is behind the server's can have read "before" the
// record began: the earliest of the two is where it starts.)
List<ReadingMonth> _inOrder(
  Map<DateTime, Count> read,
  DateTime? since,
  DateTime now,
) {
  final from = [?since, ...read.keys, DateTime(now.year, now.month)]..sort();
  final months = <ReadingMonth>[];
  var month = from.last;
  while (!month.isBefore(from.first)) {
    final count = read[month] ?? Count();
    if (count.isEmpty && months.isNotEmpty && months.last.count.isEmpty) {
      months.last = ReadingMonth(month, months.last.last, count);
    } else {
      months.add(ReadingMonth(month, month, count));
    }
    month = DateTime(month.year, month.month - 1);
  }
  return months;
}

List<ReadingOf> _by(
  List<Entry> hoard,
  Map<String, Count> byFic,
  List<String> Function(Work) names,
  String Function(String) key,
) {
  final found = <String, ReadingOf>{};
  final newest = [...hoard]..sort((a, b) => b.addedAt.compareTo(a.addedAt));
  for (final e in newest) {
    final its = byFic[e.key];
    if (its == null) continue;
    // (A fic that has one thing under two names has it once.)
    for (final MapEntry(key: _, value: name) in {
      for (final name in names(e.work).reversed) key(name): name,
    }.entries) {
      (found[key(name)] ??= ReadingOf(name)).count
        ..finished += its.finished
        ..words += its.words
        ..chapters += its.chapters;
    }
  }
  return found.values.toList()..sort((a, b) {
    final finished = b.count.finished.compareTo(a.count.finished);
    if (finished != 0) return finished;
    final chapters = b.count.chapters.compareTo(a.count.chapters);
    return chapters != 0
        ? chapters
        : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
}

// One pairing in any order, by whole names: the key the catalogue searches
// by ("john w/mary w") would count John Watson's with John Winchester's.
String _pairing(String name) =>
    (name.split('/').map(fold).toList()..sort()).join('/');
