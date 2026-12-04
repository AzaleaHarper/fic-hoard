// Checked by a real unzipper, which only a computer has: not in a browser.
@TestOn('vm')
library;

import 'dart:io';

import 'package:fic_hoard/application/offline/epub.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

final bool _hasUnzip = (() {
  try {
    return Process.runSync('unzip', ['-v']).exitCode == 0;
  } on ProcessException {
    return false;
  }
})();

void main() {
  final copy = KeptCopy(
    fic: const WorkId(site: 'ao3', siteWorkId: '4040'),
    title: 'Rain',
    authors: const ['quillfeather'],
    chapters: [
      KeptChapter(
        here: 1,
        address: Uri.parse('https://archiveofourown.org/works/4040'),
      ),
      KeptChapter(
        here: 2,
        address: Uri.parse('https://archiveofourown.org/works/4040/chapters/2'),
      ),
    ],
    keptAt: DateTime.utc(2026, 12, 3),
  );
  Chapter chapter(int here, List<Block> text) => Chapter(
    site: 'ao3',
    title: 'Rain',
    authors: const ['quillfeather'],
    here: here,
    parts: [ChapterPart(text: text)],
  );

  test(
    'every file in it is what its check number says',
    () {
      final bytes = epubOf(copy, [
        chapter(1, const [
          Paragraph([Words('ü')]),
        ]),
        chapter(2, const []),
      ], at: DateTime.utc(2026, 12, 3));
      final dir = Directory.systemTemp.createTempSync('epub');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/x.epub')..writeAsBytesSync(bytes);
      final checked = Process.runSync('unzip', ['-tq', file.path]);
      expect(checked.exitCode, 0, reason: '${checked.stdout}${checked.stderr}');
    },
    skip: _hasUnzip ? null : 'needs unzip, to check the EPUB as a reader would',
  );
}
