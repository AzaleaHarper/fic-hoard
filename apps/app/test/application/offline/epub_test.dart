import 'dart:convert';
import 'dart:typed_data';

import 'package:fic_hoard/application/offline/epub.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

/// The files in a zip [bytes] holds, read the way any unzipper does: from
/// the list at its end.
Map<String, String> _unzip(List<int> bytes) {
  final data = ByteData.sublistView(Uint8List.fromList(bytes));
  final end = bytes.length - 22;
  expect(data.getUint32(end, Endian.little), 0x06054b50);
  final count = data.getUint16(end + 10, Endian.little);
  var at = data.getUint32(end + 16, Endian.little);
  final files = <String, String>{};
  for (var n = 0; n < count; n++) {
    expect(data.getUint32(at, Endian.little), 0x02014b50);
    final size = data.getUint32(at + 20, Endian.little);
    final nameLength = data.getUint16(at + 28, Endian.little);
    final local = data.getUint32(at + 42, Endian.little);
    final name = utf8.decode(bytes.sublist(at + 46, at + 46 + nameLength));
    final localName = data.getUint16(local + 26, Endian.little);
    final start = local + 30 + localName;
    files[name] = utf8.decode(bytes.sublist(start, start + size));
    at += 46 + nameLength;
  }
  return files;
}

void main() {
  final copy = KeptCopy(
    fic: const WorkId(site: 'ao3', siteWorkId: '4040'),
    title: 'The Long Way Round: <Part 1>',
    authors: const ['quillfeather', 'inkwell'],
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
  Chapter chapter(int here, List<Block> text, {String? title}) => Chapter(
    site: 'ao3',
    title: 'The Long Way Round',
    authors: const ['quillfeather'],
    here: here,
    parts: [ChapterPart(title: title, text: text)],
  );

  test('a downloaded fic is an EPUB: its type first and not compressed, '
      'a page for each chapter in order, its contents listed', () {
    final bytes = epubOf(copy, [
      chapter(1, const [
        Paragraph([Words('Rain & '), Words('more', How(italic: true))]),
        Rule(),
      ], title: 'Chapter 1: Arrival'),
      chapter(2, const [
        Items(
          [
            Item([
              Paragraph([Words('one')]),
            ]),
          ],
          numbered: true,
          from: 3,
        ),
      ]),
    ], at: DateTime.utc(2026, 12, 3));

    // What tells a reader it is an EPUB, where it looks for it.
    expect(utf8.decode(bytes.sublist(30, 38)), 'mimetype');
    expect(utf8.decode(bytes.sublist(38, 58)), 'application/epub+zip');

    final files = _unzip(bytes);
    expect(files.keys.first, 'mimetype');
    expect(files['META-INF/container.xml'], contains('OEBPS/content.opf'));
    final opf = files['OEBPS/content.opf']!;
    expect(opf, contains('<dc:title>The Long Way Round: &lt;Part 1&gt;'));
    expect(opf, contains('<dc:creator opf:role="aut">inkwell</dc:creator>'));
    expect(opf.indexOf('idref="c1"'), lessThan(opf.indexOf('idref="c2"')));
    final c1 = files['OEBPS/c1.xhtml']!;
    expect(c1, contains('<h2>Chapter 1: Arrival</h2>'));
    expect(c1, contains('<p>Rain &amp; <i>more</i></p>'));
    expect(c1, contains('<hr/>'));
    // A chapter with no title of its own is named by its number.
    expect(files['OEBPS/c2.xhtml'], contains('<h2>Chapter 2</h2>'));
    expect(files['OEBPS/c2.xhtml'], contains('<ol start="3">'));
    expect(files['OEBPS/toc.ncx'], contains('Chapter 1: Arrival'));
  });

  test('the book says what language its fic is written in, as its site '
      'named it when the fic was downloaded: an e-reader breaks lines, '
      'looks words up and reads out by it. A fic whose site said none, or '
      'named what is not known as a language, is a book in English as '
      'before', () {
    Map<String, String> book(Map<String, dynamic> meta) => _unzip(
      epubOf(
        KeptCopy(
          fic: copy.fic,
          title: 'Письма из ниоткуда',
          authors: copy.authors,
          chapters: [copy.chapters.first],
          keptAt: copy.keptAt,
          meta: meta,
        ),
        [
          chapter(1, const [
            Paragraph([Words('Шёл дождь.')]),
          ]),
        ],
        at: DateTime.utc(2026, 12, 3),
      ),
    );
    const plainPage = '<html xmlns="http://www.w3.org/1999/xhtml"><head>';

    final russian = book({'language': 'Русский'});
    expect(
      russian['OEBPS/content.opf'],
      contains('<dc:language>ru</dc:language>'),
    );
    for (final page in ['OEBPS/title.xhtml', 'OEBPS/c1.xhtml']) {
      expect(
        russian[page],
        contains(
          '<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="ru"><head>',
        ),
        reason: page,
      );
    }
    // (FanFiction.Net's name for it; and one written in two countries.)
    expect(
      book({'language': 'Russian'})['OEBPS/content.opf'],
      contains('<dc:language>ru</dc:language>'),
    );
    final brazilian = book({'language': 'Português brasileiro'});
    expect(
      brazilian['OEBPS/content.opf'],
      contains('<dc:language>pt-BR</dc:language>'),
    );
    expect(brazilian['OEBPS/c1.xhtml'], contains('xml:lang="pt-BR"'));

    for (final unsaid in [
      <String, dynamic>{},
      {'language': 'Scandinavian'},
      {'language': 7},
    ]) {
      final files = book(unsaid);
      expect(
        files['OEBPS/content.opf'],
        contains('<dc:language>en</dc:language>'),
        reason: '$unsaid',
      );
      for (final page in ['OEBPS/title.xhtml', 'OEBPS/c1.xhtml']) {
        expect(files[page], contains(plainPage), reason: '$unsaid, $page');
        expect(files[page], isNot(contains('xml:lang')), reason: page);
      }
    }
  });

  test('what a book file cannot hold at all is left out of it: the control '
      'characters a word processor leaves in pasted text, and half of a '
      'character; a whole character of two halves stays', () {
    const pasted =
        'page\u000Cbreak, line\u000Bbreak, a bell\u0007, '
        'tab\tkept, half \uD83D gone, other half \uDC09 gone, whole 🐉 kept';
    final odd = KeptCopy(
      fic: copy.fic,
      title: 'A\u000CTitle',
      authors: const ['quill\u0000feather'],
      chapters: [copy.chapters.first],
      keptAt: copy.keptAt,
    );

    final files = _unzip(
      epubOf(odd, [
        chapter(1, const [
          Paragraph([Words(pasted)]),
        ], title: 'One\u000B'),
      ], at: DateTime.utc(2026, 12, 3)),
    );

    final c1 = files['OEBPS/c1.xhtml']!;
    expect(
      c1,
      contains(
        '<p>pagebreak, linebreak, a bell, tab\tkept, half  gone, other half '
        ' gone, whole 🐉 kept</p>',
      ),
    );
    expect(c1, contains('<h2>One</h2>'));
    expect(files['OEBPS/content.opf'], contains('<dc:title>ATitle</dc:title>'));
    expect(files['OEBPS/content.opf'], contains('>quillfeather</dc:creator>'));
    // Nothing of the kind is left anywhere in the book.
    final forbidden = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]');
    for (final MapEntry(key: name, value: text) in files.entries) {
      expect(forbidden.hasMatch(text), isFalse, reason: name);
    }
  });

  test('its file name is the title, with nothing a name cannot hold', () {
    expect(epubName(copy), 'The Long Way Round Part 1.epub');
  });
}
