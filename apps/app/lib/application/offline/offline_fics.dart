import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// The hoard, as the reader sees it reading a fic downloaded to the
/// phone: the server's while it answers. Where it cannot be reached, the
/// fic's shelf and chapter are what the phone last heard, and what is
/// read is kept in [Outbox] to tell it later.
class OfflineFics implements HoardRepository {
  new(this._server, this._outbox, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final HoardRepository _server;
  final Outbox _outbox;
  final DateTime Function() _now;

  @override
  Future<List<Entry>> lookup(List<WorkId> works) async {
    try {
      return await _server.lookup(works);
    } on Unreachable {
      return [for (final work in works) ?await _outbox.known(work)];
    }
  }

  @override
  Future<Entry> progress(
    WorkId work, {
    required int chapter,
    bool reread = false,
    Map<String, dynamic>? meta,
    DateTime? at,
    bool onlyIfHoarded = false,
  }) async {
    try {
      return await _server.progress(
        work,
        chapter: chapter,
        reread: reread,
        meta: meta,
        at: at,
        onlyIfHoarded: onlyIfHoarded,
      );
    } on Unreachable {
      final entry = await _outbox.reached(
        work,
        chapter,
        reread: reread,
        at: at ?? _now(),
      );
      if (entry == null) rethrow;
      return entry;
    }
  }

  @override
  Future<Entry> keepPlace(
    WorkId work, {
    required int chapter,
    required double fraction,
    DateTime? at,
  }) async {
    final when = at ?? _now();
    try {
      return await _server.keepPlace(
        work,
        chapter: chapter,
        fraction: fraction,
        at: at,
      );
    } on Unreachable {
      await _outbox.stopped(work, chapter, fraction, when);
      final entry = await _outbox.known(work);
      if (entry == null) rethrow;
      return entry;
    }
  }

  // (The rest needs the server: with no connection, it says so.)
  @override
  Future<List<Entry>> library({Shelf? shelf}) => _server.library(shelf: shelf);

  @override
  Future<Entry> hoard(
    WorkRef work, {
    Shelf? shelf,
    Map<String, dynamic>? meta,
  }) => _server.hoard(work, shelf: shelf, meta: meta);

  @override
  Future<Entry> entry(WorkId work) => _server.entry(work);

  @override
  Future<void> unhoard(WorkId work) => _server.unhoard(work);

  @override
  Future<Entry> move(WorkId work, Shelf shelf) => _server.move(work, shelf);

  @override
  Future<Entry> rate(WorkId work, int? rating) => _server.rate(work, rating);

  @override
  Future<Entry> annotate(WorkId work, String? note) =>
      _server.annotate(work, note);

  @override
  Future<void> markSeen({List<WorkId>? works}) =>
      _server.markSeen(works: works);

  @override
  Future<ImportPreview> previewImport(List<ImportWork> works) =>
      _server.previewImport(works);

  @override
  Future<ImportDone> importWorks(List<ImportWork> works, {Shelf? shelf}) =>
      _server.importWorks(works, shelf: shelf);
}
