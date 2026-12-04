import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// What the reader did in fics downloaded to the phone while the server
/// could not be reached: the chapters they read, and where they stopped.
/// Kept on the phone, and told the server when it answers again (by
/// [send]), as if told at the time: the server keeps whichever is newer,
/// so nothing read elsewhere since is undone.
///
/// It also keeps what the hoard last said of each downloaded fic, so that
/// a fic read with no connection still knows its shelf and chapter.
class Outbox {
  new(this._store);

  final AppStore _store;

  /// In order: (fic, chapter, re-read).
  final _reached = <(WorkId, int, bool)>[];

  /// The newest place in each fic: (chapter, fraction, when).
  final _places = <WorkId, (int, double, DateTime)>{};

  /// What the hoard last said of each downloaded fic.
  final _known = <WorkId, Entry>{};

  var _loaded = false;

  /// True when there is something not yet told the server.
  bool get holding => _reached.isNotEmpty || _places.isNotEmpty;

  /// True when there is something not yet told the server, as kept on the
  /// phone (read from it first, if it has not been).
  Future<bool> untold() async {
    await _load();
    return holding;
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final kept = await _store.read(StoreKey.outbox);
    if (kept == null) return;
    try {
      final json = jsonDecode(kept) as Map<String, dynamic>;
      for (final each in json['reached'] as List? ?? const []) {
        final m = each as Map<String, dynamic>;
        _reached.add((
          _fic(m),
          m['chapter'] as int,
          m['reread'] as bool? ?? false,
        ));
      }
      for (final each in json['places'] as List? ?? const []) {
        final m = each as Map<String, dynamic>;
        _places[_fic(m)] = (
          m['chapter'] as int,
          (m['fraction'] as num).toDouble(),
          DateTime.parse(m['at'] as String),
        );
      }
      for (final each in json['known'] as List? ?? const []) {
        final entry = Entry.fromJson(each as Map<String, dynamic>);
        _known[entry.work.id] = entry;
      }
    } on Object {
      // (What cannot be read is as good as not kept.)
      _reached.clear();
      _places.clear();
      _known.clear();
    }
  }

  static WorkId _fic(Map<String, dynamic> m) =>
      WorkId(site: m['site'] as String, siteWorkId: m['id'] as String);

  /// Lets everything go, kept or not: the reader whose it was signed out
  /// (and what was kept for them on the phone went with them).
  /// Forgets everything held, here and as kept on the phone (where
  /// something may have been written since the sign-out began).
  Future<void> clear() {
    _loaded = true;
    _reached.clear();
    _places.clear();
    _known.clear();
    return _save();
  }

  Future<void> _save() => _store.write(
    StoreKey.outbox,
    _reached.isEmpty && _places.isEmpty && _known.isEmpty
        ? null
        : jsonEncode({
            'reached': [
              for (final (fic, chapter, reread) in _reached)
                {
                  'site': fic.site,
                  'id': fic.siteWorkId,
                  'chapter': chapter,
                  'reread': reread,
                },
            ],
            'places': [
              for (final MapEntry(key: fic, value: (chapter, fraction, at))
                  in _places.entries)
                {
                  'site': fic.site,
                  'id': fic.siteWorkId,
                  'chapter': chapter,
                  'fraction': fraction,
                  'at': at.toUtc().toIso8601String(),
                },
            ],
            'known': [for (final entry in _known.values) entry.toJson()],
          }),
  );

  /// Remembers what the hoard says now ([entries]) of the fics [kept] on
  /// the phone.
  Future<void> remember(Iterable<Entry> entries, bool Function(WorkId) kept) =>
      _change(() {
        for (final entry in entries) {
          if (kept(entry.work.id)) _known[entry.work.id] = entry;
        }
      });

  /// Forgets what was kept of [fic]: its download is gone.
  Future<void> forget(WorkId fic) => _change(() => _known.remove(fic));

  /// What the hoard last said of [fic], with what was read since put in.
  Future<Entry?> known(WorkId fic) async {
    await _load();
    return _known[fic];
  }

  /// The reader reached [chapter] of [fic], with no connection. What the
  /// hoard knows of it moves on with it.
  Future<Entry?> reached(WorkId fic, int chapter, {bool reread = false}) async {
    await _change(() {
      _reached.add((fic, chapter, reread));
      // A place in a chapter now read is no place.
      if (_places[fic] case (final placed, _, _)
          when placed <= chapter && !reread) {
        _places.remove(fic);
      }
      final entry = _known[fic];
      if (entry != null && (reread || chapter > entry.lastChapter)) {
        final posted = entry.work.chaptersPosted;
        _known[fic] = entry.copyWith(
          lastChapter: chapter,
          unreadChapters: posted == null
              ? 0
              : (posted - chapter).clamp(0, posted),
        );
      }
    });
    return _known[fic];
  }

  /// The reader stopped [fraction] of the way through [chapter] of [fic],
  /// at [at], with no connection.
  Future<void> stopped(WorkId fic, int chapter, double fraction, DateTime at) =>
      _change(() => _places[fic] = (chapter, fraction, at));

  Future<void> _change(void Function() change) async {
    await _load();
    change();
    await _save();
  }

  /// Tells [fics] (the server) all that is held, in the order it was
  /// done. What is told is let go; on the first failure the rest is kept
  /// for next time. True when nothing is left.
  Future<bool> send(HoardRepository fics) async {
    await _load();
    try {
      while (_reached.isNotEmpty) {
        final (fic, chapter, reread) = _reached.first;
        try {
          await fics.progress(fic, chapter: chapter, reread: reread);
        } on ApiError catch (refused) {
          // Refused for good (the fic is no longer hoarded, or the
          // chapter is past what is known): not told again. Not signed
          // in is not that: it waits for the sign-in.
          if (refused.signedOut) rethrow;
        }
        _reached.removeAt(0);
        await _save();
      }
      for (final fic in [..._places.keys]) {
        final (chapter, fraction, at) = _places[fic]!;
        try {
          await fics.keepPlace(
            fic,
            chapter: chapter,
            fraction: fraction,
            at: at,
          );
        } on ApiError catch (refused) {
          if (refused.signedOut) rethrow;
        }
        _places.remove(fic);
        await _save();
      }
      return true;
    } on ApiFailure {
      return false;
    }
  }
}
