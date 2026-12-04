import 'dart:convert';
import 'dart:io';

import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// Downloaded fics, kept as files in the app's own folder on the phone
/// (which nothing else on the phone can read): a folder for each fic,
/// with what is known of it (`copy.json`) and each chapter as its page
/// told it (`1.json`, `2.json`...).
class FileCopyStore implements CopyStore {
  /// Kept under the folder `home` gives (the app's own, asked for when
  /// first needed).
  new(this._home);

  final Future<String?> Function() _home;
  Directory? _root;

  Future<Directory> _kept() async {
    final known = _root;
    if (known != null) return known;
    final home = await _home();
    if (home == null) throw const FileSystemException('no folder to keep in');
    return _root = Directory('$home/kept');
  }

  /// [fic]'s folder. Throws for a site or id that could name a folder
  /// elsewhere: only letters and numbers make one.
  Future<Directory> _of(WorkId fic) async {
    final safe = RegExp(r'^[a-z0-9]{1,20}$');
    if (!safe.hasMatch(fic.site) || !safe.hasMatch(fic.siteWorkId)) {
      throw ArgumentError('not a fic this keeps: $fic');
    }
    return Directory('${(await _kept()).path}/${fic.site}/${fic.siteWorkId}');
  }

  @override
  Future<List<KeptCopy>> copies() async {
    final root = await _kept();
    if (!root.existsSync()) return const [];
    final found = <KeptCopy>[];
    for (final site in root.listSync().whereType<Directory>()) {
      for (final fic in site.listSync().whereType<Directory>()) {
        final file = File('${fic.path}/copy.json');
        if (!file.existsSync()) continue;
        try {
          final copy = KeptCopy.fromJson(jsonDecode(await file.readAsString()));
          if (copy != null) found.add(copy);
        } on Object {
          // (A copy that cannot be read is as good as not kept; the others
          // are still read.)
        }
      }
    }
    return found;
  }

  @override
  Future<void> keep(KeptCopy copy) async {
    final folder = await _of(copy.fic);
    await _write(File('${folder.path}/copy.json'), copy.toJson());
  }

  @override
  Future<void> keepChapter(WorkId fic, int here, String answer) async {
    if (here < 1) throw ArgumentError('no chapter $here');
    await _write(File('${(await _of(fic)).path}/$here.json'), answer);
  }

  @override
  Future<String?> chapter(WorkId fic, int here) async {
    if (here < 1) return null;
    final file = File('${(await _of(fic)).path}/$here.json');
    return file.existsSync() ? await file.readAsString() : null;
  }

  @override
  Future<void> forget(WorkId fic) async {
    final folder = await _of(fic);
    if (folder.existsSync()) await folder.delete(recursive: true);
  }

  @override
  Future<void> forgetAll() async {
    final root = await _kept();
    if (root.existsSync()) await root.delete(recursive: true);
  }

  /// Writes [what] (text as it is; anything else as JSON) whole or not at
  /// all: to a file beside it first, then put in its place.
  Future<void> _write(File file, Object what) async {
    await file.parent.create(recursive: true);
    final beside = File('${file.path}.new');
    await beside.writeAsString(
      what is String ? what : jsonEncode(what),
      flush: true,
    );
    await beside.rename(file.path);
  }
}
