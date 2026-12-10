// (An EPUB's pages are written in pieces put side by side: XML, where no
// space belongs between them.)
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:convert';
import 'dart:typed_data';

import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/work/language.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// A downloaded fic as an EPUB file (EPUB 2, with its table of contents
/// as e-readers such as a Kobo read it): a page for the title, and one for
/// each chapter, written from the chapters as the app draws them. Pictures
/// are their descriptions: the file asks for nothing from anywhere.
///
/// It says what language the fic is written in, where its site said (an
/// e-reader breaks lines, looks words up and reads out by it); a book has
/// to say one, and says English where none is known.
List<int> epubOf(
  KeptCopy copy,
  List<Chapter> chapters, {
  required DateTime at,
}) {
  final id = 'fichoard-${copy.fic.site}-${copy.fic.siteWorkId}';
  final title = copy.title.isEmpty ? id : copy.title;
  final authors = copy.authors.join(', ');
  final language = languageTag(Details(copy.meta).language);
  final pages = <(String, String, String)>[]; // file, title, body
  for (final (index, chapter) in chapters.indexed) {
    final named = chapter.parts.isEmpty ? null : chapter.parts.first.title;
    final heading = named == null || named.trim().isEmpty
        ? 'Chapter ${chapter.here}'
        : named.trim();
    final body = StringBuffer()..write('<h2>${_esc(heading)}</h2>\n');
    for (final part in chapter.parts) {
      for (final note in part.before) {
        body.write('<div class="note">${_blocks(note.text)}</div>\n');
      }
      body.write(_blocks(part.text));
      for (final note in part.after) {
        body.write('<div class="note">${_blocks(note.text)}</div>\n');
      }
    }
    pages.add(('c${index + 1}.xhtml', heading, body.toString()));
  }

  String page(String heading, String body) =>
      '<?xml version="1.0" encoding="utf-8"?>\n'
      '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.1//EN" '
      '"http://www.w3.org/TR/xhtml11/DTD/xhtml11.dtd">\n'
      '<html xmlns="http://www.w3.org/1999/xhtml"'
      '${language == null ? '' : ' xml:lang="$language"'}><head>'
      '<title>${_esc(heading)}</title>'
      '<link rel="stylesheet" type="text/css" href="style.css"/>'
      '</head><body>\n$body</body></html>\n';

  final titlePage = page(
    title,
    '<h1>${_esc(title)}</h1>\n'
    '${authors.isEmpty ? '' : '<p class="by">by ${_esc(authors)}</p>\n'}',
  );
  final opf = StringBuffer()
    ..write('<?xml version="1.0" encoding="utf-8"?>\n')
    ..write(
      '<package xmlns="http://www.idpf.org/2007/opf" version="2.0" '
      'unique-identifier="id">\n',
    )
    ..write(
      '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/" '
      'xmlns:opf="http://www.idpf.org/2007/opf">\n',
    )
    ..write('<dc:identifier id="id">${_esc(id)}</dc:identifier>\n')
    ..write('<dc:title>${_esc(title)}</dc:title>\n');
  for (final author in copy.authors) {
    opf.write('<dc:creator opf:role="aut">${_esc(author)}</dc:creator>\n');
  }
  opf
    ..write('<dc:language>${language ?? 'en'}</dc:language>\n')
    ..write(
      '<dc:date>${at.toUtc().toIso8601String().substring(0, 10)}</dc:date>\n',
    )
    ..write('</metadata>\n<manifest>\n')
    ..write(
      '<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>\n',
    )
    ..write('<item id="css" href="style.css" media-type="text/css"/>\n')
    ..write(
      '<item id="title" href="title.xhtml" '
      'media-type="application/xhtml+xml"/>\n',
    );
  for (final (index, _) in pages.indexed) {
    opf.write(
      '<item id="c${index + 1}" href="c${index + 1}.xhtml" '
      'media-type="application/xhtml+xml"/>\n',
    );
  }
  opf.write('</manifest>\n<spine toc="ncx">\n<itemref idref="title"/>\n');
  for (final (index, _) in pages.indexed) {
    opf.write('<itemref idref="c${index + 1}"/>\n');
  }
  opf.write('</spine>\n</package>\n');

  final ncx = StringBuffer()
    ..write('<?xml version="1.0" encoding="utf-8"?>\n')
    ..write(
      '<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">\n',
    )
    ..write('<head><meta name="dtb:uid" content="${_esc(id)}"/></head>\n')
    ..write('<docTitle><text>${_esc(title)}</text></docTitle>\n<navMap>\n');
  for (final (index, (file, heading, _)) in pages.indexed) {
    ncx.write(
      '<navPoint id="n${index + 1}" playOrder="${index + 1}">'
      '<navLabel><text>${_esc(heading)}</text></navLabel>'
      '<content src="$file"/></navPoint>\n',
    );
  }
  ncx.write('</navMap>\n</ncx>\n');

  return _zip([
    // (First, and not compressed: how a reader knows the file is an EPUB.)
    ('mimetype', 'application/epub+zip'),
    (
      'META-INF/container.xml',
      '<?xml version="1.0"?>\n'
          '<container version="1.0" '
          'xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
          '<rootfiles><rootfile full-path="OEBPS/content.opf" '
          'media-type="application/oebps-package+xml"/></rootfiles>'
          '</container>\n',
    ),
    ('OEBPS/content.opf', opf.toString()),
    ('OEBPS/toc.ncx', ncx.toString()),
    ('OEBPS/style.css', _style),
    ('OEBPS/title.xhtml', titlePage),
    for (final (file, heading, body) in pages)
      ('OEBPS/$file', page(heading, body)),
  ]);
}

/// A name for the file: the fic's title, with nothing a file name cannot
/// hold.
String epubName(KeptCopy copy) {
  final plain = copy.title
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final name = plain.isEmpty ? 'fic ${copy.fic.siteWorkId}' : plain;
  return '${name.length > 100 ? name.substring(0, 100).trim() : name}.epub';
}

const _style = '''
body { margin: 0 3%; }
h1, h2 { text-align: center; }
p { margin: 0 0 0.8em 0; }
p.loose { margin: 0; }
p.by { text-align: center; font-style: italic; }
hr { margin: 1.5em 20%; }
.note { margin: 1em 0; padding: 0.5em; border-left: 2px solid #999; }
.centre { text-align: center; }
.right { text-align: right; }
.justified { text-align: justify; }
blockquote { margin: 1em 5%; }
pre { white-space: pre-wrap; }
table { border-collapse: collapse; }
td, th { border: 1px solid #999; padding: 0.2em 0.4em; }
''';

/// What an XML file has no way to hold, however it is written: the
/// control characters but tab and the ends of lines (a form feed or a
/// vertical tab comes with text pasted out of a word processor), and half
/// of a character that takes two. A reader's device refuses a whole
/// chapter with one of them in it.
final _notXml = RegExp(
  r'[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]'
  r'|[\uD800-\uDBFF](?![\uDC00-\uDFFF])'
  r'|(?<![\uD800-\uDBFF])[\uDC00-\uDFFF]',
);

/// [text] as it stands in an XML file.
String _esc(String text) => text
    .replaceAll(_notXml, '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _sits(Sits? sits) => switch (sits) {
  null => '',
  Sits.centre => ' class="centre"',
  Sits.right => ' class="right"',
  Sits.justified => ' class="justified"',
};

String _blocks(List<Block> blocks) {
  final out = StringBuffer();
  for (final block in blocks) {
    out.write(switch (block) {
      Paragraph(:final text, :final sits, :final loose) =>
        '<p${loose && sits == null ? ' class="loose"' : _sits(sits)}>'
            '${_inlines(text)}</p>\n',
      Heading(:final level, :final text, :final sits) =>
        '<h${level.clamp(3, 6)}${_sits(sits)}>${_inlines(text)}'
            '</h${level.clamp(3, 6)}>\n',
      Quote(:final text) => '<blockquote>\n${_blocks(text)}</blockquote>\n',
      Rule() => '<hr/>\n',
      Items() => _list(block),
      Inset(:final text) => '<blockquote>\n${_blocks(text)}</blockquote>\n',
      Verbatim(:final text) => '<pre>${_inlines(text)}</pre>\n',
      Picture(:final says) =>
        says.trim().isEmpty
            ? ''
            : '<p class="centre">[${_esc(says.trim())}]</p>\n',
      Group(:final text) => '<div>\n${_blocks(text)}</div>\n',
      Elsewhere(:final address) =>
        '<p class="centre">${_esc('$address')}</p>\n',
      Grid() => _grid(block),
      // (A book has no folding: what was folded is there, under its line.)
      Fold(:final says, :final text) =>
        '<p><b>${_inlines(says)}</b></p>\n${_blocks(text)}',
    });
  }
  return out.toString();
}

String _list(Items list) {
  final tag = list.numbered ? 'ol' : 'ul';
  final from = list.numbered && list.from != 1 ? ' start="${list.from}"' : '';
  final out = StringBuffer('<$tag$from>\n');
  for (final item in list.items) {
    final unmarked = item.marked ? '' : ' style="list-style:none"';
    out.write('<li$unmarked>${_blocks(item.text)}</li>\n');
  }
  return (out..write('</$tag>\n')).toString();
}

String _grid(Grid grid) {
  final out = StringBuffer('<table>\n');
  if (grid.caption.isNotEmpty) {
    out.write('<caption>${_inlines(grid.caption)}</caption>\n');
  }
  for (final row in grid.rows) {
    out.write('<tr>');
    for (final cell in row) {
      final tag = cell.heading ? 'th' : 'td';
      final across = cell.across > 1 ? ' colspan="${cell.across}"' : '';
      final down = cell.down > 1 ? ' rowspan="${cell.down}"' : '';
      out.write('<$tag$across$down>${_blocks(cell.text)}</$tag>');
    }
    out.write('</tr>\n');
  }
  return (out..write('</table>\n')).toString();
}

String _inlines(List<Inline> inlines) {
  final out = StringBuffer();
  for (final inline in inlines) {
    switch (inline) {
      case Words(:final text, :final how):
        var said = _esc(text);
        if (how.code) said = '<code>$said</code>';
        if (how.italic) said = '<i>$said</i>';
        if (how.weightIn(400) >= 600) said = '<b>$said</b>';
        if (how.underlined) said = '<u>$said</u>';
        if (how.struck) said = '<s>$said</s>';
        if (how.raised) said = '<sup>$said</sup>';
        if (how.lowered) said = '<sub>$said</sub>';
        if (how.smallCaps) {
          said = '<span style="font-variant:small-caps">$said</span>';
        }
        out.write(said);
      case LineEnd():
        out.write('<br/>');
      case InlinePicture(:final says):
        if (says.trim().isNotEmpty) out.write('[${_esc(says.trim())}]');
      case Glossed(:final text, :final above):
        out.write('${_inlines(text)} (${_inlines(above)})');
    }
  }
  return out.toString();
}

/// A zip file of [files] (name, text), each kept as it is: the layout an
/// EPUB needs, with nothing to compress it.
List<int> _zip(List<(String, String)> files) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  for (final (name, text) in files) {
    final data = utf8.encode(text);
    final path = utf8.encode(name);
    final crc = _crc32(data);
    final at = out.length;
    out
      ..add(
        _le([
          (0x04034b50, 4),
          (20, 2),
          (0x0800, 2),
          (0, 2),
          (0, 2),
          (0x21, 2),
          (crc, 4),
          (data.length, 4),
          (data.length, 4),
          (path.length, 2),
          (0, 2),
        ]),
      )
      ..add(path)
      ..add(data);
    central
      ..add(
        _le([
          (0x02014b50, 4),
          (20, 2),
          (20, 2),
          (0x0800, 2),
          (0, 2),
          (0, 2),
          (0x21, 2),
          (crc, 4),
          (data.length, 4),
          (data.length, 4),
          (path.length, 2),
          (0, 2),
          (0, 2),
          (0, 2),
          (0, 2),
          (0, 4),
          (at, 4),
        ]),
      )
      ..add(path);
  }
  final start = out.length;
  final size = central.length;
  out
    ..add(central.takeBytes())
    ..add(
      _le([
        (0x06054b50, 4),
        (0, 2),
        (0, 2),
        (files.length, 2),
        (files.length, 2),
        (size, 4),
        (start, 4),
        (0, 2),
      ]),
    );
  return out.takeBytes();
}

/// Numbers, each in so many bytes, least significant first.
List<int> _le(List<(int, int)> numbers) => [
  for (final (value, bytes) in numbers)
    for (var i = 0; i < bytes; i++) (value >> (8 * i)) & 0xff,
];

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> data) {
  var crc = 0xffffffff;
  for (final byte in data) {
    crc = _crcTable[(crc ^ byte) & 0xff] ^ (crc >> 8);
  }
  return crc ^ 0xffffffff;
}
