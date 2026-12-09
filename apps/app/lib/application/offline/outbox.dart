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
///
/// What is held is one reader's: the one signed in on the phone when it
/// was read. Signed out by themselves, they take it with them (it is
/// asked first). Signed out by the server (somewhere else, or because the
/// sign-in was old), they lose none of it: it stays on the phone
/// ([untoldOf]) until they sign in again, and is told then. Someone else
/// who signs in first is not told it, and it is let go ([remember]).
class Outbox {
  new(this._store);

  final AppStore _store;

  /// Whose what is held is. Null: nothing was ever held for anyone, or an
  /// app before this one kept it and did not say.
  String? _reader;

  /// In order: (fic, chapter, re-read, when). When is null only for what
  /// an older app kept.
  final _reached = <(WorkId, int, bool, DateTime?)>[];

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
      _reader = json['reader'] as String?;
      for (final each in json['reached'] as List? ?? const []) {
        final m = each as Map<String, dynamic>;
        final at = m['at'] as String?;
        _reached.add((
          _fic(m),
          m['chapter'] as int,
          m['reread'] as bool? ?? false,
          at == null ? null : DateTime.parse(at),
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
      _letGo();
    }
  }

  void _letGo() {
    _reader = null;
    _reached.clear();
    _places.clear();
    _known.clear();
  }

  /// What stays on the phone of what was [kept] there when the server ends
  /// the reader's sign-in: what they read and have not told it, with whose
  /// it is. Not what the hoard said of the fics downloaded: the downloads
  /// go with the sign-in. Null when nothing is untold, or when it is not
  /// known whose it is (nobody could be told it).
  static String? untoldOf(String? kept) {
    if (kept == null) return null;
    try {
      final json = jsonDecode(kept) as Map<String, dynamic>;
      final reader = json['reader'];
      final reached = json['reached'] as List? ?? const [];
      final places = json['places'] as List? ?? const [];
      if (reader is! String || (reached.isEmpty && places.isEmpty)) {
        return null;
      }
      return jsonEncode({
        'reader': reader,
        'reached': reached,
        'places': places,
      });
    } on Object {
      return null;
    }
  }

  static WorkId _fic(Map<String, dynamic> m) =>
      WorkId(site: m['site'] as String, siteWorkId: m['id'] as String);

  /// Lets everything go, here and as kept on the phone (where something
  /// may have been written since the sign-out began): the reader whose it
  /// was is signed out, or the device is disconnected from their server.
  Future<void> clear() {
    _loaded = true;
    _letGo();
    return _save();
  }

  /// Reads what the phone keeps again when next needed: it is not what
  /// was read from it before (connecting back to a server put its
  /// reader's back; the server ended the reader's sign-in, and only what
  /// they had not told it was left).
  void reread() {
    _letGo();
    _loaded = false;
  }

  Future<void> _save() => _store.write(
    StoreKey.outbox,
    _reached.isEmpty && _places.isEmpty && _known.isEmpty
        ? null
        : jsonEncode({
            'reader': ?_reader,
            'reached': [
              for (final (fic, chapter, reread, at) in _reached)
                {
                  'site': fic.site,
                  'id': fic.siteWorkId,
                  'chapter': chapter,
                  'reread': reread,
                  'at': ?at?.toUtc().toIso8601String(),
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
  /// the phone, for [reader], who is signed in: what is held from here on
  /// is theirs. What was held for someone else is let go first, untold:
  /// the server signed them out before it could be told, and it is not
  /// this reader's to tell.
  Future<void> remember(
    String reader,
    Iterable<Entry> entries,
    bool Function(WorkId) kept,
  ) => _change(() {
    if (_reader != null && _reader != reader) _letGo();
    _reader = reader;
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

  /// The reader reached [chapter] of [fic], with no connection, at [at].
  /// What the hoard knows of it moves on with it.
  Future<Entry?> reached(
    WorkId fic,
    int chapter, {
    required DateTime at,
    bool reread = false,
  }) async {
    await _change(() {
      _reached.add((fic, chapter, reread, at));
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
        final (fic, chapter, reread, at) = _reached.first;
        try {
          // As of when it was read; and only for a fic still hoarded: one
          // unhoarded since stays unhoarded.
          await fics.progress(
            fic,
            chapter: chapter,
            reread: reread,
            at: at,
            onlyIfHoarded: true,
          );
        } on ApiError catch (refused) {
          // Not signed in waits for the sign-in. Refused for good (the fic
          // is no longer hoarded, or the report cannot be taken): let go.
          // Anything else (the server busy or in trouble) is tried again
          // next time, with the rest.
          if (refused.signedOut) rethrow;
          if (!_forGood(refused)) return false;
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
          if (!_forGood(refused)) return false;
        }
        _places.remove(fic);
        await _save();
      }
      return true;
    } on ApiFailure {
      return false;
    }
  }

  /// A refusal that asking again will not change: the report itself
  /// (400), a fic no longer hoarded (404), or one that cannot be taken as
  /// it is (409).
  static bool _forGood(ApiError refused) =>
      const {400, 404, 409}.contains(refused.status);
}
