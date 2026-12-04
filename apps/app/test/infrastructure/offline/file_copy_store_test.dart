@TestOn('vm')
library;

import 'dart:io';

import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/offline/file_copy_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory home;
  late FileCopyStore store;
  const fic = WorkId(site: 'ao3', siteWorkId: '4040');

  KeptCopy copy(int chapters) => KeptCopy(
    fic: fic,
    title: 'The Long Way Round',
    authors: const ['quillfeather'],
    chapters: [
      for (var n = 1; n <= chapters; n++)
        KeptChapter(
          here: n,
          address: Uri.parse(
            'https://archiveofourown.org/works/4040/chapters/$n',
          ),
          title: 'Chapter $n',
        ),
    ],
    keptAt: DateTime.utc(2026, 12, 3),
    meta: const {'title': 'The Long Way Round'},
    planned: 5,
  );

  setUp(() {
    home = Directory.systemTemp.createTempSync('kept');
    store = FileCopyStore(() async => home.path);
  });

  tearDown(() => home.deleteSync(recursive: true));

  test(
    'a copy and its chapters are kept, and read again as they were',
    () async {
      await store.keepChapter(fic, 1, '{"told":"one"}');
      await store.keepChapter(fic, 2, '{"told":"two"}');
      await store.keep(copy(2));

      final again = await FileCopyStore(() async => home.path).copies();
      expect(again, hasLength(1));
      expect(again.single.count, 2);
      expect(again.single.planned, 5);
      expect(again.single.chapter(2)!.title, 'Chapter 2');
      expect(await store.chapter(fic, 2), '{"told":"two"}');
      expect(await store.chapter(fic, 3), isNull);
      // Nothing half-written is left beside them.
      expect(
        home.listSync(recursive: true).where((f) => f.path.endsWith('.new')),
        isEmpty,
      );
    },
  );

  test('forgotten: every file of it goes', () async {
    await store.keepChapter(fic, 1, 'x');
    await store.keep(copy(1));
    await store.forget(fic);

    expect(await store.copies(), isEmpty);
    expect(await store.chapter(fic, 1), isNull);
  });

  test('a site or id that could name a folder elsewhere is refused', () async {
    for (final bad in const [
      WorkId(site: '..', siteWorkId: '1'),
      WorkId(site: 'ao3', siteWorkId: '../../x'),
      WorkId(site: 'ao3', siteWorkId: ''),
    ]) {
      await expectLater(store.keepChapter(bad, 1, 'x'), throwsArgumentError);
    }
    expect(home.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('a copy that cannot be read is left out, not a failure', () async {
    await store.keep(copy(1));
    File('${home.path}/kept/ao3/4040/copy.json').writeAsStringSync('{ not');
    expect(await store.copies(), isEmpty);
  });

  test('a copy whose file is of the wrong shape is left out, and the others '
      'are still read', () async {
    const other = WorkId(site: 'ffn', siteWorkId: '77');
    await store.keep(copy(1));
    await store.keep(
      KeptCopy(
        fic: other,
        title: 'Paper Boats',
        authors: const ['driftwood'],
        chapters: const [],
        keptAt: DateTime.utc(2026, 12, 3),
      ),
    );
    File('${home.path}/kept/ao3/4040/copy.json').writeAsStringSync('[1, 2]');

    final read = await store.copies();
    expect(read.map((c) => c.fic), [other]);
  });

  test('everything forgotten: every copy, and what was half kept (a folder '
      'with no copy.json, a file still beside its place)', () async {
    await store.keepChapter(fic, 1, '{"told":"one"}');
    await store.keep(copy(1));
    const half = WorkId(site: 'ffn', siteWorkId: '77');
    await store.keepChapter(half, 1, '{"told":"one"}');
    File('${home.path}/kept/ffn/77/2.json.new').writeAsStringSync('{');

    await store.forgetAll();

    expect(Directory('${home.path}/kept').existsSync(), isFalse);
    expect(await store.copies(), isEmpty);
  });
}
