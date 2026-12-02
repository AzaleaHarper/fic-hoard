import 'dart:convert';
import 'dart:math' as math;

import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/infrastructure/reader/css_colour_names.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

/// The most of a page's account of a chapter that is looked at, in
/// characters. The longest chapters there are come to a tenth of this.
const int _mostAnswer = 12 * 1024 * 1024;

/// How deep markup may nest before what is inside is taken as plain words.
const _deepest = 80;

/// The chapter in [answer], which is what the script put into a site's
/// page says is there, for the page at [address].
///
/// The page is not trusted: the script runs beside the site's own, which
/// can change what it says. So everything here is made again from nothing
/// into a [Chapter], which can only hold writing, and whatever does not
/// fit is left out: a link that is not `http` or `https`, a picture not
/// over `https`, a next chapter on another site or of another fic.
///
/// Null: there is no chapter in it.
Chapter? chapterFrom(String answer, {required Uri address}) {
  if (answer.isEmpty || answer.length > _mostAnswer) return null;
  if (!isStorySite(address)) return null;
  final Object? said;
  try {
    said = jsonDecode(answer);
  } on FormatException {
    return null;
  }
  if (said is! Map<String, dynamic>) return null;
  final site = siteOf(address);
  if (said['site'] != site) return null;
  final here = said['here'];
  if (here is! int || here < 1 || here > 100000) return null;
  final of = said['of'];
  final parts = <ChapterPart>[];
  if (said['parts'] case final List<dynamic> given) {
    for (final part in given.take(2000)) {
      if (part is! Map<String, dynamic>) continue;
      final text = blocksFrom(part['html'], base: address);
      if (text.isEmpty) continue;
      parts.add(
        ChapterPart(
          title: _line(part['title'], most: 300),
          before: _notes(part['before'], address),
          text: text,
          after: _notes(part['after'], address),
        ),
      );
    }
  }
  if (parts.isEmpty) return null;
  final fic = ficAt(address);
  Uri? beside(Object? given) {
    if (given is! String) return null;
    final to = Uri.tryParse(given);
    if (to == null || !isStorySite(to) || siteOf(to) != site) return null;
    if (fic != null && ficAt(to) != fic) return null;
    return to;
  }

  return Chapter(
    site: site,
    title: _line(said['title'], most: 500) ?? '',
    authors: [
      if (said['authors'] case final List<dynamic> authors)
        for (final author in authors.take(50)) ?_line(author, most: 100),
    ],
    here: here,
    of: of is int && of >= 1 && of <= 100000 ? of : null,
    parts: parts,
    previous: beside(said['prev']),
    next: beside(said['next']),
  );
}

List<Note> _notes(Object? given, Uri base) => [
  if (given case final List<dynamic> notes)
    for (final note in notes.take(20))
      if (note is Map<String, dynamic>)
        if (blocksFrom(note['html'], base: base) case final text
            when text.isNotEmpty)
          Note(
            note['label'] == 'Summary' ? NoteKind.summary : NoteKind.notes,
            text,
          ),
];

String? _line(Object? given, {required int most}) {
  if (given is! String) return null;
  final line = given.replaceAll(_spaces, ' ').trim();
  if (line.isEmpty) return null;
  return line.length > most ? line.substring(0, most) : line;
}

/// The writing in [markup], which is HTML. See [chapterFrom].
List<Block> blocksFrom(Object? markup, {required Uri base}) {
  if (markup is! String || markup.isEmpty || markup.length > _mostAnswer) {
    return const [];
  }
  final reader = _MarkupReader(base);
  final flow = _Flow(null, null);
  for (final node in html.parseFragment(markup).nodes) {
    reader.read(node, const How(), flow, 0);
  }
  flow.end();
  return flow.blocks;
}

/// The spaces HTML runs together. (A no-break space is not one of them: a
/// writer puts those where they want the room kept.)
final _spaces = RegExp(r'[ \t\n\r\f]+');

/// The blocks being made, and the line being gathered for the next one.
class _Flow {
  new(this.sits, this.rightToLeft);

  final blocks = <Block>[];
  final _line = <Inline>[];
  Sits? sits;
  bool? rightToLeft;

  bool get _atStart => switch (_line.lastOrNull) {
    null || LineEnd() => true,
    Words(:final text) => text.endsWith(' '),
    InlinePicture() => false,
  };

  void say(String given, How how) {
    var text = given.replaceAll(_spaces, ' ');
    if (_atStart) text = text.trimLeft();
    if (text.isEmpty) return;
    if (_line.lastOrNull case Words(text: final before, how: final same)
        when identical(same, how)) {
      _line
        ..removeLast()
        ..add(Words(before + text, how));
      return;
    }
    _line.add(Words(text, how));
  }

  void add(Inline piece) => _line.add(piece);

  /// Ends the line being gathered: what follows stands on its own.
  void end() {
    final line = _taken();
    if (line == null) return;
    blocks.add(switch (line) {
      [InlinePicture(:final address, :final says)] => Picture(
        address,
        says: says,
      ),
      _ => Paragraph(line, sits: sits, rightToLeft: rightToLeft),
    });
  }

  /// The line gathered, as headings and captions want it. Null: none.
  List<Inline>? _taken() {
    final line = List.of(_line);
    _line.clear();
    if (line.isEmpty) return null;
    if (line.every((piece) => piece is LineEnd)) {
      // Line ends and nothing else: an empty line a writer left on purpose.
      return const [Words(' ')];
    }
    if (line.last is LineEnd) line.removeLast();
    if (line.last case Words(:final text, :final how) when text.endsWith(' ')) {
      line.removeLast();
      final trimmed = text.trimRight();
      if (trimmed.isNotEmpty) line.add(Words(trimmed, how));
    }
    return line.isEmpty ? null : line;
  }
}

class _MarkupReader {
  new(this.base);

  final Uri base;

  /// Never part of what was written, whatever is inside.
  static const _never = {
    'script', 'style', 'iframe', 'frame', 'object', 'embed', 'form', //
    'input', 'button', 'select', 'option', 'textarea', 'noscript', 'svg',
    'math', 'source', 'track', 'link', 'meta', 'template', 'canvas', 'head',
    'title', 'base', 'video', 'audio', 'rp',
  };

  /// Stand on lines of their own, with whatever is inside them.
  static const _apart = {
    'p', 'div', 'li', 'dt', 'figure', 'figcaption', 'summary', 'caption', //
    'thead', 'tbody', 'tfoot', 'tr', 'td', 'th', 'center', 'section',
    'article', 'header', 'footer', 'aside', 'nav', 'main', 'address',
  };

  void read(dom.Node node, How inherited, _Flow flow, int depth) {
    if (node is dom.Text) {
      flow.say(node.text, inherited);
      return;
    }
    if (node is! dom.Element) return;
    final tag = node.localName ?? '';
    if (_never.contains(tag)) return;
    if (depth > _deepest) {
      flow.say(node.text, inherited);
      return;
    }
    final how = _how(node, tag, inherited);
    void inside() {
      for (final child in node.nodes) {
        read(child, how, flow, depth + 1);
      }
    }

    List<Block> within(dom.Element element) {
      final own = _Flow(
        _sits(element) ?? flow.sits,
        _direction(element) ?? flow.rightToLeft,
      );
      final inner = identical(element, node)
          ? how
          : _how(element, element.localName ?? '', how);
      for (final child in element.nodes) {
        read(child, inner, own, depth + 1);
      }
      own.end();
      return own.blocks;
    }

    switch (tag) {
      case 'br':
        flow.add(const LineEnd());
      case 'img':
        final address = _picture(node);
        final says = _line(node.attributes['alt'], most: 500) ?? '';
        if (address != null) {
          flow.add(InlinePicture(address, says: says));
        } else if (says.isNotEmpty) {
          flow.say(says, how);
        }
      case 'hr':
        flow
          ..end()
          ..blocks.add(const Rule());
      case 'q':
        flow.say('“', how);
        inside();
        flow.say('”', how);
      case 'rt':
        flow.say('(', how);
        inside();
        flow.say(')', how);
      case 'pre':
        flow.end();
        final text = node.text.replaceAll('\r\n', '\n');
        if (text.trim().isNotEmpty) {
          flow.blocks.add(Verbatim(text.replaceFirst(RegExp(r'\n+$'), '')));
        }
      case 'blockquote':
        flow.end();
        final text = within(node);
        if (text.isNotEmpty) flow.blocks.add(Quote(text));
      case 'dd':
        flow.end();
        final text = within(node);
        if (text.isNotEmpty) flow.blocks.add(Inset(text));
      case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
        flow.end();
        final level = math.max(3, int.parse(tag.substring(1)));
        for (final block in within(node)) {
          flow.blocks.add(switch (block) {
            Paragraph(:final text, :final sits) => Heading(
              level,
              text,
              sits: sits,
            ),
            _ => block,
          });
        }
      case 'ul' || 'ol':
        flow.end();
        final items = [
          for (final child in node.children.take(2000))
            if (within(child) case final item when item.isNotEmpty) item,
        ];
        if (items.isNotEmpty) {
          flow.blocks.add(
            Items(
              items,
              numbered: tag == 'ol',
              from: _whole(node.attributes['start'], 1, 100000) ?? 1,
            ),
          );
        }
      case 'table':
        flow.end();
        final grid = _grid(node, within);
        if (grid != null) flow.blocks.add(grid);
      case 'details':
        flow.end();
        final summary = node.children
            .where((child) => child.localName == 'summary')
            .firstOrNull;
        final says = <Inline>[
          if (summary != null)
            for (final block in within(summary))
              if (block is Paragraph) ...block.text,
        ];
        final own = _Flow(
          _sits(node) ?? flow.sits,
          _direction(node) ?? flow.rightToLeft,
        );
        for (final child in node.nodes) {
          if (child != summary) read(child, how, own, depth + 1);
        }
        own.end();
        if (own.blocks.isNotEmpty || says.isNotEmpty) {
          flow.blocks.add(Fold(says, own.blocks));
        }
      case 'p' when node.classes.contains('embed'):
        flow.end();
        final to = node.children
            .where((child) => child.localName == 'a')
            .map((link) => _link(link.attributes['href']))
            .nonNulls
            .firstOrNull;
        if (to != null) flow.blocks.add(Elsewhere(to));
      case _ when _apart.contains(tag):
        flow.end();
        final outer = (flow.sits, flow.rightToLeft);
        flow
          ..sits = _sits(node) ?? flow.sits
          ..rightToLeft = _direction(node) ?? flow.rightToLeft;
        inside();
        flow
          ..end()
          ..sits = outer.$1
          ..rightToLeft = outer.$2;
      default:
        inside();
    }
  }

  Grid? _grid(dom.Element table, List<Block> Function(dom.Element) within) {
    final rows = <List<GridCell>>[];
    var caption = const <Inline>[];
    void look(dom.Element at) {
      for (final child in at.children) {
        switch (child.localName) {
          case 'thead' || 'tbody' || 'tfoot':
            look(child);
          case 'caption' when caption.isEmpty:
            caption = [
              for (final block in within(child))
                if (block is Paragraph) ...block.text,
            ];
          case 'tr' when rows.length < 1000:
            final cells = [
              for (final cell in child.children.take(50))
                if (cell.localName == 'td' || cell.localName == 'th')
                  GridCell(
                    within(cell),
                    heading: cell.localName == 'th',
                    across: _whole(cell.attributes['colspan'], 1, 50) ?? 1,
                  ),
            ];
            if (cells.isNotEmpty) rows.add(cells);
        }
      }
    }

    look(table);
    if (rows.every((row) => row.every((cell) => cell.text.isEmpty))) {
      return null;
    }
    return Grid(rows, caption: caption);
  }

  How _how(dom.Element element, String tag, How inherited) {
    var how = switch (tag) {
      'em' || 'i' || 'cite' => inherited.but(italic: true),
      'strong' || 'b' || 'th' => inherited.but(bold: true),
      'u' || 'ins' => inherited.but(underlined: true),
      's' || 'del' || 'strike' => inherited.but(struck: true),
      'small' => inherited.but(size: _sized(inherited.size * 0.85)),
      'big' => inherited.but(size: _sized(inherited.size * 1.2)),
      'figcaption' => inherited.but(size: _sized(inherited.size * 0.9)),
      'rt' => inherited.but(size: _sized(inherited.size * 0.7)),
      'sup' => inherited.but(raised: true, lowered: false),
      'sub' => inherited.but(lowered: true, raised: false),
      'code' || 'tt' || 'kbd' => inherited.but(code: true),
      'mark' => inherited.but(marked: true),
      'a' => switch (_link(element.attributes['href'])) {
        final Uri to => inherited.but(link: to),
        null => inherited,
      },
      _ => inherited,
    };
    if (tag == 'span' || tag == 'abbr' || tag == 'acronym') {
      final means = _line(element.attributes['title'], most: 300);
      if (means != null) how = how.but(means: means);
    }
    final style = element.attributes['style'];
    if (style == null) return how;
    for (final declaration in style.split(';').take(40)) {
      final colon = declaration.indexOf(':');
      if (colon < 0) continue;
      final property = declaration.substring(0, colon).trim().toLowerCase();
      final value = declaration
          .substring(colon + 1)
          .replaceAll('!important', '')
          .trim()
          .toLowerCase();
      switch (property) {
        case 'color':
          how = how.but(colour: _colour(value));
        case 'background-color':
          how = how.but(behind: _colour(value));
        case 'font-size':
          final em = RegExp(r'^(\d{1,2}(?:\.\d{1,4})?)em$').firstMatch(value);
          if (em != null) {
            how = how.but(
              size: _sized(inherited.size * double.parse(em.group(1)!)),
            );
          }
        case 'font-weight':
          final bold = switch (value) {
            'bold' || 'bolder' || '600' || '700' || '800' || '900' => true,
            'normal' || '100' || '200' || '300' || '400' || '500' => false,
            _ => null,
          };
          if (bold != null) how = how.but(bold: bold);
        case 'font-style':
          if (value == 'italic' || value == 'oblique') {
            how = how.but(italic: true);
          } else if (value == 'normal') {
            how = how.but(italic: false);
          }
        case 'text-decoration' || 'text-decoration-line':
          final lines = value.split(_spaces);
          how = how.but(
            underlined: lines.contains('underline') ? true : null,
            struck: lines.contains('line-through') ? true : null,
            overlined: lines.contains('overline') ? true : null,
          );
        case 'font-variant':
          if (value == 'small-caps') how = how.but(smallCaps: true);
      }
    }
    return how;
  }

  static double _sized(double size) =>
      (size.clamp(0.6, 3.0) * 100).round() / 100;

  static Sits? _sits(dom.Element element) {
    if (element.localName == 'center') return Sits.centre;
    final classes = element.classes;
    if (classes.contains('ta-center')) return Sits.centre;
    if (classes.contains('ta-right')) return Sits.right;
    if (classes.contains('ta-justify')) return Sits.justified;
    return null;
  }

  static bool? _direction(dom.Element element) =>
      switch (element.attributes['dir']?.toLowerCase()) {
        'rtl' => true,
        'ltr' => false,
        _ => null,
      };

  static int? _whole(String? given, int least, int most) {
    if (given == null || !RegExp(r'^\d{1,6}$').hasMatch(given)) return null;
    final number = int.parse(given);
    return number < least || number > most ? null : number;
  }

  /// Where a link leads: on the web, or nowhere.
  Uri? _link(String? given) {
    final to = _address(given);
    return to != null && (to.isScheme('https') || to.isScheme('http'))
        ? to
        : null;
  }

  /// Where a picture is: over `https`, or it is not shown.
  Uri? _picture(dom.Element element) {
    final to = _address(element.attributes['src']);
    return to != null && to.isScheme('https') ? to : null;
  }

  Uri? _address(String? given) {
    if (given == null || given.length > 4000) return null;
    final written = given.trim();
    // Nowhere, or somewhere on the page it was on: not somewhere to go.
    if (written.isEmpty || written.startsWith('#')) return null;
    final Uri to;
    try {
      to = base.resolve(written);
    } on FormatException {
      return null;
    }
    return to.host.isEmpty ? null : to;
  }
}

final _hex = RegExp(r'^#([0-9a-f]{3}|[0-9a-f]{6})$');
final _rgb = RegExp(
  r'^rgb\(\s*([\d.]+)(%?)\s*[,\s]\s*([\d.]+)(%?)\s*[,\s]\s*([\d.]+)(%?)\s*\)$',
);
final _hsl = RegExp(
  r'^hsl\(\s*([\d.]+)(?:deg)?\s*[,\s]\s*([\d.]+)%\s*[,\s]\s*([\d.]+)%\s*\)$',
);

/// A colour as CSS writes it, as 0xRRGGBB. Null: not one, or one with
/// something to see through.
int? _colour(String value) {
  final hex = _hex.firstMatch(value)?.group(1);
  if (hex != null) {
    return int.parse(
      hex.length == 6 ? hex : hex.split('').map((digit) => digit * 2).join(),
      radix: 16,
    );
  }
  final rgb = _rgb.firstMatch(value);
  if (rgb != null) {
    int? part(int at) {
      final number = double.tryParse(rgb.group(at)!);
      if (number == null) return null;
      final of255 = rgb.group(at + 1) == '%' ? number * 2.55 : number;
      return of255.clamp(0, 255).round();
    }

    final (red, green, blue) = (part(1), part(3), part(5));
    if (red == null || green == null || blue == null) return null;
    return red << 16 | green << 8 | blue;
  }
  final hsl = _hsl.firstMatch(value);
  if (hsl != null) {
    final hue = double.tryParse(hsl.group(1)!);
    final saturation = double.tryParse(hsl.group(2)!);
    final lightness = double.tryParse(hsl.group(3)!);
    if (hue == null || saturation == null || lightness == null) return null;
    final s = saturation.clamp(0, 100) / 100;
    final l = lightness.clamp(0, 100) / 100;
    final a = s * math.min(l, 1 - l);
    int part(int n) {
      final k = (n + hue / 30) % 12;
      final shade = l - a * math.max(-1, math.min(k - 3, math.min(9 - k, 1)));
      return (shade * 255).round();
    }

    return part(0) << 16 | part(8) << 8 | part(4);
  }
  return cssColourNames[value];
}
