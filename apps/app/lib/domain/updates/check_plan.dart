import 'dart:convert';
import 'dart:math' as math;

import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/updates/fic_news.dart';

/// Which fics the phone checks by itself: what the reader is reading or
/// means to, and more may come of.
bool isWatched(Entry e) =>
    (e.status == Shelf.reading || e.status == Shelf.toRead) && !e.work.complete;

/// About a day: a little less, so that a check a little earlier than
/// yesterday's does not leave a fic for tomorrow.
const _daily = Duration(hours: 20);

/// About a week, for a fic with nothing new for [_quiet].
const _weekly = Duration(days: 6, hours: 12);
const _quiet = Duration(days: 183);

/// The fics of [entries] whose page is to be read now, the one heard of
/// longest ago first (never: before any other).
///
/// A fic is heard of when its server was last told of it, by whoever that
/// was, and when this phone last [asked] for its page, whatever came of
/// that. A time that is still to come (a clock was set back) says nothing.
List<Entry> dueNow(
  Iterable<Entry> entries, {
  required DateTime? Function(String key) asked,
  required DateTime now,
}) {
  DateTime? past(DateTime? at) => at == null || at.isAfter(now) ? null : at;
  final due = <(Entry, DateTime?)>[];
  for (final e in entries.where(isWatched)) {
    final server = past(DateTime.tryParse(e.work.observedAt ?? ''));
    final here = past(asked(e.key));
    final heard = server == null || here != null && here.isAfter(server)
        ? here
        : server;
    final updated = DateTime.tryParse(e.work.updatedAt ?? '');
    final every = updated != null && now.difference(updated) > _quiet
        ? _weekly
        : _daily;
    if (heard == null || now.difference(heard) >= every) due.add((e, heard));
  }
  final never = DateTime.fromMillisecondsSinceEpoch(0);
  // (In the order they came where nothing tells them apart.)
  final order = {for (final (at, (e, _)) in due.indexed) e.key: at};
  due.sort((a, b) {
    final byTime = (a.$2 ?? never).compareTo(b.$2 ?? never);
    return byTime != 0 ? byTime : order[a.$1.key]!.compareTo(order[b.$1.key]!);
  });
  return [for (final (e, _) in due) e];
}

/// What the reader has been told of the news in their hoard, by this
/// phone: for each fic with news, how far. What is not in it is still to
/// be told, whoever found it and whenever.
class Told {
  const new(this._fics);

  /// All the news there is in [entries], as told.
  factory of(Iterable<Entry> entries) => Told({
    for (final e in entries)
      if (e.newChapters > 0 || e.newlyComplete)
        e.key: (
          chapters: e.work.chaptersPosted ?? 0,
          complete: e.newlyComplete,
        ),
  });

  /// What was told here and in [other].
  Told and(Told other) => Told({
    ..._fics,
    for (final MapEntry(:key, :value) in other._fics.entries)
      key: switch (_fics[key]) {
        null => value,
        final here => (
          chapters: math.max(here.chapters, value.chapters),
          complete: here.complete || value.complete,
        ),
      },
  });

  /// Reads what [toJson] wrote. Null: nothing was, or nothing readable.
  static Told? fromJson(String? kept) {
    if (kept == null) return null;
    try {
      return Told({
        for (final MapEntry(:key, :value)
            in (jsonDecode(kept) as Map<String, dynamic>).entries)
          key: (
            chapters: (value as List<dynamic>)[0] as int,
            complete: value[1] as bool,
          ),
      });
    } on Object {
      return null;
    }
  }

  final Map<String, ({int chapters, bool complete})> _fics;

  String toJson() => jsonEncode({
    for (final MapEntry(:key, :value) in _fics.entries)
      key: [value.chapters, value.complete],
  });

  /// The news in [entries] that has not been told, of the shelves that are
  /// checked.
  List<FicNews> untold(Iterable<Entry> entries) => [
    for (final e in entries)
      if (e.status == Shelf.reading || e.status == Shelf.toRead) ?_untold(e),
  ];

  FicNews? _untold(Entry e) {
    final told = _fics[e.key];
    final since = (e.work.chaptersPosted ?? 0) - (told?.chapters ?? 0);
    final chapters = told != null && since < e.newChapters
        ? (since < 0 ? 0 : since)
        : e.newChapters;
    final complete = e.newlyComplete && !(told?.complete ?? false);
    if (chapters <= 0 && !complete) return null;
    return (
      key: e.key,
      title: e.work.title.isEmpty ? e.work.url : e.work.title,
      chapters: chapters,
      complete: complete,
    );
  }
}
