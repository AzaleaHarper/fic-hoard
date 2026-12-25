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

/// The most pieces of markup (words between two marks, and the marks)
/// that are made into something for the app to draw. A fic of a million
/// words has a fifth of this. Past it, nothing is left out without a word
/// said: there is no chapter here, and the reader has the site's own page.
const _mostPieces = 500000;

/// The same, for the chapters of a fic on one page, and for what a writer
/// says beside one of them.
const _mostParts = 5000;
const _mostNotes = 20;

/// The chapter in [answer], which is what the script put into a site's
/// page says is there, for the page at [address].
///
/// The page is not trusted: the script runs beside the site's own, which
/// can change what it says. So everything here is made again from nothing
/// into a [Chapter], which can only hold writing, and whatever does not
/// fit is left out: a link that is not `http` or `https`, a picture not
/// over `https`, a next chapter on another site or of another fic.
///
/// Null: there is no chapter in it, or more of one than is drawn here.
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
  final reader = _MarkupReader(address);
  if (said['parts'] case final List<dynamic> given) {
    if (given.length > _mostParts) return null;
    for (final part in given) {
      if (part is! Map<String, dynamic>) continue;
      final title = _line(part['title'], most: 300);
      final before = _notes(part['before'], reader);
      final text = reader.blocks(part['html']);
      final after = _notes(part['after'], reader);
      if (before == null || after == null) return null;
      // A part with nothing at all in it is not one. One with only its
      // title, or only what its writer says beside it, is: a chapter that
      // is a note to the readers, and nothing else.
      if (title == null && text.isEmpty && before.isEmpty && after.isEmpty) {
        continue;
      }
      parts.add(
        ChapterPart(title: title, before: before, text: text, after: after),
      );
    }
  }
  if (parts.isEmpty || reader.tooMuch) return null;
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

/// Null: more notes than there ever are.
List<Note>? _notes(Object? given, _MarkupReader reader) {
  if (given is! List<dynamic>) return const [];
  if (given.length > _mostNotes) return null;
  return [
    for (final note in given)
      if (note is Map<String, dynamic>)
        if (reader.blocks(note['html']) case final text when text.isNotEmpty)
          Note(
            note['label'] == 'Summary' ? NoteKind.summary : NoteKind.notes,
            text,
          ),
  ];
}

String? _line(Object? given, {required int most}) {
  if (given is! String) return null;
  final line = given.replaceAll(_spaces, ' ').trim();
  if (line.isEmpty) return null;
  return line.length > most ? line.substring(0, most) : line;
}

/// The writing in [markup], which is HTML. See [chapterFrom].
List<Block> blocksFrom(Object? markup, {required Uri base}) =>
    _MarkupReader(base).blocks(markup);

/// The spaces HTML runs together. (A no-break space is not one of them: a
/// writer puts those where they want the room kept.)
final _spaces = RegExp(r'[ \t\n\r\f]+');

/// The marks that say which way a piece of a line runs: they are in the
/// line, and are not words.
final _runs = RegExp('[\u2066-\u2069]');

/// The blocks being made, and the line being gathered for the next one.
class _Flow {
  new({this.sits, this.rightToLeft, this.written = false, this.keeps = false});

  final blocks = <Block>[];
  final _line = <Inline>[];
  Sits? sits;
  bool? rightToLeft;

  /// True inside a paragraph its writer made one.
  bool written;

  /// True: spaces and line ends are kept as they were typed.
  final bool keeps;

  bool get _atStart {
    for (final piece in _line.reversed) {
      switch (piece) {
        case LineEnd():
          return true;
        case InlinePicture() || Glossed():
          return false;
        case Words(:final text):
          final words = text.replaceAll(_runs, '');
          if (words.isNotEmpty) return words.endsWith(' ');
      }
    }
    return true;
  }

  void say(String given, How how) {
    var text = keeps
        ? given.replaceAll('\r\n', '\n').replaceAll('\r', '\n')
        : given.replaceAll(_spaces, ' ');
    // (Only the one space the markup's own spaces ran together into: a
    // space its writer kept there, a no-break one or a wide one, stays.)
    if (!keeps && _atStart && text.startsWith(' ')) text = text.substring(1);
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
    final line = taken();
    if (line == null) return;
    if (keeps) {
      blocks.add(Verbatim(line));
      return;
    }
    blocks.add(switch (line) {
      [
        InlinePicture(
          :final address,
          :final says,
          :final ornament,
          :final link,
        ),
      ] =>
        Picture(
          address,
          says: says,
          ornament: ornament,
          link: link,
          loose: !written,
        ),
      _ => Paragraph(
        line,
        sits: sits,
        rightToLeft: rightToLeft,
        loose: !written,
      ),
    });
  }

  /// The line gathered, as headings and captions want it. Null: none.
  List<Inline>? taken() {
    final line = List.of(_line);
    _line.clear();
    if (line.isEmpty) return null;
    final blank = keeps ? RegExp(r'^[\s\u2066-\u2069]*$') : _onlyRuns;
    if (line.every((piece) => piece is Words && blank.hasMatch(piece.text))) {
      // Nothing to see: only which way words would have run, or (typed
      // text) only spaces.
      return null;
    }
    if (keeps) {
      // (A line end before the closing mark is not one more line.)
      if (line.last case Words(:final text, :final how)) {
        final ended = text.replaceFirst(RegExp(r'\n+$'), '');
        line.removeLast();
        if (ended.isNotEmpty) line.add(Words(ended, how));
      }
      return line;
    }
    if (line.every((piece) => piece is LineEnd)) {
      // Line ends and nothing else: an empty line a writer left on purpose.
      return const [Words('\u00A0')];
    }
    if (line.last is LineEnd) line.removeLast();
    if (line.last case Words(:final text, :final how) when text.endsWith(' ')) {
      line.removeLast();
      final trimmed = text.substring(0, text.length - 1);
      if (trimmed.isNotEmpty) line.add(Words(trimmed, how));
    }
    return line.isEmpty ? null : line;
  }

  static final _onlyRuns = RegExp(r'^[\u2066-\u2069]*$');
}

class _MarkupReader {
  new(this.base);

  final Uri base;

  /// True once there has been more than is made into a chapter here.
  bool tooMuch = false;
  var _pieces = 0;

  /// How many quotations deep the words being read are, and how many
  /// things have been explained so far.
  var _quoted = 0;
  var _explained = 0;

  /// The writing in [markup].
  List<Block> blocks(Object? markup) {
    if (markup is! String || markup.isEmpty) return const [];
    if (markup.length > _mostAnswer) return const [];
    final flow = _Flow();
    // Read as a page's body. (parseFragment moves every piece it made to
    // another parent, looking each one up among all of them: hundreds of
    // thousands side by side take it minutes.)
    final page = html.parse('<!DOCTYPE html><body>$markup');
    for (final node in page.body!.nodes) {
      read(node, const How(), flow, 0);
    }
    flow.end();
    return flow.blocks;
  }

  /// Never part of what was written, whatever is inside.
  static const _never = {
    'script', 'style', 'iframe', 'frame', 'object', 'embed', 'form', //
    'input', 'button', 'select', 'option', 'textarea', 'noscript', 'svg',
    'math', 'source', 'track', 'link', 'meta', 'template', 'canvas', 'head',
    'title', 'base', 'video', 'audio', 'rp',
  };

  /// Stand on lines of their own, with whatever is inside them.
  static const _apart = {
    'p', 'div', 'li', 'dt', 'figcaption', 'summary', 'caption', //
    'td', 'th', 'center', 'section',
    'article', 'header', 'footer', 'aside', 'nav', 'main', 'address',
  };

  /// Boxes of their own on a page: what is said to be behind one is
  /// behind all of it, not only behind its letters.
  static const Set<String> _boxes = {
    ..._apart, 'blockquote', 'dd', 'dl', 'figure', 'pre', 'ul', 'ol', //
    'table', 'details', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  };

  void read(dom.Node node, How inherited, _Flow flow, int depth) {
    if (++_pieces > _mostPieces) {
      tooMuch = true;
      return;
    }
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
    final how = _howIn(node, tag, inherited);
    void inside() {
      for (final child in node.nodes) {
        read(child, how, flow, depth + 1);
      }
    }

    // What is in [element] (this one, or one inside it), as blocks of
    // its own.
    List<Block> within(
      dom.Element element, {
      Sits? sits,
      bool? rightToLeft,
      bool written = false,
      bool keeps = false,
      How? as,
    }) {
      final own = _Flow(
        sits: _sits(element) ?? sits ?? flow.sits,
        rightToLeft: _direction(element) ?? rightToLeft ?? flow.rightToLeft,
        written: written,
        keeps: keeps,
      );
      final inner =
          as ??
          (identical(element, node)
              ? how
              : _howIn(element, element.localName ?? '', how));
      for (final child in element.nodes) {
        read(child, inner, own, depth + 1);
      }
      own.end();
      return own.blocks;
    }

    // [made], with what [element] says of all of it: what is behind it,
    // which way it runs, that it stands apart.
    List<Block> grouped(
      dom.Element element,
      List<Block> made, {
      bool apart = false,
      bool directed = true,
    }) {
      if (made.isEmpty) return made;
      final behind = _behind(element);
      final rightToLeft = directed ? _direction(element) : null;
      if (behind == null && rightToLeft == null && !apart) return made;
      return [
        Group(made, behind: behind, rightToLeft: rightToLeft, apart: apart),
      ];
    }

    switch (tag) {
      case 'br':
        flow.add(const LineEnd());
      case 'img':
        final address = _picture(node);
        final described = node.attributes['alt'];
        final says = _line(described, most: 500) ?? '';
        if (address != null) {
          flow.add(
            InlinePicture(
              address,
              says: says,
              // A description with nothing in it is the writer's "this is
              // only an ornament"; none at all says nothing of the kind.
              ornament: described != null && says.isEmpty,
              link: how.link,
            ),
          );
        } else if (says.isNotEmpty) {
          flow.say(says, how);
        }
      case 'hr':
        flow
          ..end()
          ..blocks.add(const Rule());
      case 'q':
        // A quotation inside a quotation has the other marks, as in print.
        final inner = _quoted.isOdd;
        _quoted++;
        flow.say(inner ? '‘' : '“', how);
        inside();
        flow.say(inner ? '’' : '”', how);
        _quoted--;
      case 'ruby':
        _glossed(node, how, flow, depth);
      case 'pre':
        flow.end();
        flow.blocks.addAll(
          grouped(node, within(node, keeps: true, as: how.but(code: true))),
        );
      case 'blockquote':
        flow.end();
        final text = within(node);
        if (text.isNotEmpty) flow.blocks.addAll(grouped(node, [Quote(text)]));
      case 'dd':
        flow.end();
        final text = within(node);
        if (text.isNotEmpty) flow.blocks.addAll(grouped(node, [Inset(text)]));
      case 'dl' || 'figure':
        flow.end();
        flow.blocks.addAll(grouped(node, within(node), apart: true));
      case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
        flow.end();
        final level = math.max(3, int.parse(tag.substring(1)));
        flow.blocks.addAll(
          grouped(node, directed: false, [
            for (final block in within(node))
              switch (block) {
                Paragraph(:final text, :final sits, :final rightToLeft) =>
                  Heading(level, text, sits: sits, rightToLeft: rightToLeft),
                _ => block,
              },
          ]),
        );
      case 'ul' || 'ol':
        flow.end();
        final sits = _sits(node) ?? flow.sits;
        final rightToLeft = _direction(node) ?? flow.rightToLeft;
        final items = <Item>[];
        // What is written between the items (another list, most often):
        // set in with them, with no mark of its own.
        _Flow? between;
        void endBetween() {
          final loose = between;
          between = null;
          if (loose == null) return;
          loose.end();
          if (loose.blocks.isNotEmpty) {
            items.add(Item(loose.blocks, marked: false));
          }
        }

        for (final child in node.nodes) {
          if (child is dom.Element && child.localName == 'li') {
            endBetween();
            // (An item with nothing in it is still one: the one after it
            // has the next number.)
            items.add(
              Item(
                grouped(
                  child,
                  directed: false,
                  within(child, sits: sits, rightToLeft: rightToLeft),
                ),
              ),
            );
          } else {
            read(
              child,
              how,
              between ??= _Flow(sits: sits, rightToLeft: rightToLeft),
              depth + 1,
            );
          }
        }
        endBetween();
        if (items.any((item) => item.text.isNotEmpty)) {
          flow.blocks.addAll(
            grouped(node, [
              Items(
                items,
                numbered: tag == 'ol',
                from: _whole(node.attributes['start'], 1, 100000) ?? 1,
              ),
            ]),
          );
        }
      case 'table':
        flow.end();
        final grid = _grid(
          node,
          within,
          sits: _sits(node) ?? flow.sits,
          rightToLeft: _direction(node) ?? flow.rightToLeft,
        );
        if (grid != null) flow.blocks.addAll(grouped(node, [grid]));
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
          sits: _sits(node) ?? flow.sits,
          rightToLeft: _direction(node) ?? flow.rightToLeft,
        );
        for (final child in node.nodes) {
          if (child != summary) read(child, how, own, depth + 1);
        }
        own.end();
        if (own.blocks.isNotEmpty || says.isNotEmpty) {
          flow.blocks.addAll(grouped(node, [Fold(says, own.blocks)]));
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
        final written = tag == 'p';
        if (_behind(node) != null || (!written && _direction(node) != null)) {
          flow.blocks.addAll(
            grouped(node, directed: !written, within(node, written: written)),
          );
        } else {
          final outer = (flow.sits, flow.rightToLeft, flow.written);
          flow
            ..sits = _sits(node) ?? flow.sits
            ..rightToLeft = _direction(node) ?? flow.rightToLeft
            ..written = written;
          inside();
          flow
            ..end()
            ..sits = outer.$1
            ..rightToLeft = outer.$2
            ..written = outer.$3;
        }
      default:
        // Words in a line that are said to run their own way: kept
        // together, as a browser keeps them.
        final runs = switch (node.attributes['dir']?.toLowerCase()) {
          'rtl' => '\u2067',
          'ltr' => '\u2066',
          'auto' => '\u2068',
          _ => null,
        };
        if (runs != null) flow.say(runs, how);
        inside();
        if (runs != null) flow.say('\u2069', how);
    }
  }

  /// A word with small words over it (`<ruby>`): each run of words up to
  /// an `<rt>` is under what that says.
  void _glossed(dom.Element ruby, How how, _Flow flow, int depth) {
    var under = _Flow();
    void put(List<Inline> pieces) {
      for (final piece in pieces) {
        if (piece case Words(:final text, :final how)) {
          flow.say(text, how);
        } else {
          flow.add(piece);
        }
      }
    }

    for (final child in ruby.nodes) {
      if (child is dom.Element && child.localName == 'rt') {
        final over = _Flow();
        for (final inner in child.nodes) {
          read(inner, _howIn(child, 'rt', how), over, depth + 2);
        }
        final above = over.taken();
        final word = under.taken();
        under = _Flow();
        if (word == null) {
          if (above != null) put(above);
        } else if (above == null) {
          put(word);
        } else {
          flow.add(Glossed(word, above));
        }
      } else {
        read(child, how, under, depth + 1);
      }
    }
    final rest = under.taken();
    if (rest != null) put(rest);
  }

  Grid? _grid(
    dom.Element table,
    List<Block> Function(dom.Element, {Sits? sits, bool? rightToLeft}) within, {
    required Sits? sits,
    required bool? rightToLeft,
  }) {
    final rows = <List<GridCell>>[];
    var caption = const <Inline>[];
    void look(dom.Element at, int? behind) {
      for (final child in at.children) {
        switch (child.localName) {
          case 'thead' || 'tbody' || 'tfoot':
            look(child, _behind(child) ?? behind);
          case 'caption' when caption.isEmpty:
            caption = [
              for (final block in within(child))
                if (block is Paragraph) ...block.text,
            ];
          case 'tr':
            final across = _sits(child) ?? sits;
            final under = _behind(child) ?? behind;
            final cells = [
              for (final cell in child.children)
                if (cell.localName == 'td' || cell.localName == 'th')
                  GridCell(
                    within(
                      cell,
                      // (A heading cell is centred unless it says not.)
                      sits: cell.localName == 'th' ? Sits.centre : across,
                      rightToLeft: rightToLeft,
                    ),
                    heading: cell.localName == 'th',
                    across: _whole(cell.attributes['colspan'], 1, 50) ?? 1,
                    down: _whole(cell.attributes['rowspan'], 1, 50) ?? 1,
                    behind: _behind(cell) ?? under,
                  ),
            ];
            if (cells.isNotEmpty) rows.add(cells);
        }
      }
    }

    look(table, null);
    if (rows.every((row) => row.every((cell) => cell.text.isEmpty))) {
      return null;
    }
    return Grid(rows, caption: caption);
  }

  /// How the words in [element] are set, where those around it are set as
  /// [inherited]. What a box says is behind it is not behind its letters:
  /// it is behind the box (see [_behind]).
  How _howIn(dom.Element element, String tag, How inherited) {
    final how = _how(element, tag, inherited);
    return _boxes.contains(tag) && how.behind != inherited.behind
        ? how.onto(inherited.behind)
        : how;
  }

  /// What [element] says of itself in its `style`, a thing at a time.
  static Iterable<(String, String)> _said(dom.Element element) sync* {
    final style = element.attributes['style'];
    if (style == null) return;
    for (final declaration in style.split(';').take(40)) {
      final colon = declaration.indexOf(':');
      if (colon < 0) continue;
      yield (
        declaration.substring(0, colon).trim().toLowerCase(),
        declaration
            .substring(colon + 1)
            .replaceAll('!important', '')
            .trim()
            .toLowerCase(),
      );
    }
  }

  /// The colour [element] says is behind it. Asked of a box only (one of
  /// [_boxes], or a part of a table): each place that asks has looked at the
  /// element's name.
  static int? _behind(dom.Element element) {
    int? behind;
    for (final (property, value) in _said(element)) {
      if (property == 'background-color') behind = _colour(value) ?? behind;
    }
    return behind;
  }

  How _how(dom.Element element, String tag, How inherited) {
    var how = switch (tag) {
      'em' || 'i' || 'cite' => inherited.but(italic: true),
      'strong' || 'b' => inherited.but(bolder: inherited.bolder + 1),
      'th' => inherited.weighing(700),
      'u' || 'ins' => inherited.but(underlined: true),
      's' || 'del' || 'strike' => inherited.but(struck: true),
      'small' => inherited.but(size: _sized(inherited.size * 0.85)),
      'big' => inherited.but(size: _sized(inherited.size * 1.2)),
      'figcaption' => inherited.but(
        size: _sized(inherited.size * 0.9),
        quiet: true,
      ),
      'sup' => inherited.but(raised: true, lowered: false),
      'sub' => inherited.but(lowered: true, raised: false),
      'code' || 'tt' || 'kbd' => inherited.but(code: true),
      'mark' => inherited.but(marked: true),
      'a' => switch (_link(element.attributes['href'])) {
        final Uri to => inherited.but(link: to, bare: false),
        null => inherited,
      },
      _ => inherited,
    };
    if (tag == 'span' || tag == 'abbr' || tag == 'acronym') {
      final means = _line(element.attributes['title'], most: 300);
      if (means != null) how = how.but(means: means, meansOf: ++_explained);
    }
    for (final (property, value) in _said(element)) {
      switch (property) {
        case 'color':
          how = how.but(colour: _colour(value));
        case 'background-color':
          how = how.onto(_colour(value) ?? how.behind);
        case 'font-size':
          final em = RegExp(r'^(\d{1,2}(?:\.\d{1,4})?)em$').firstMatch(value);
          if (em != null) {
            how = how.but(
              size: _sized(inherited.size * double.parse(em.group(1)!)),
            );
          }
        case 'font-weight':
          // In place of what the thing is of itself (a `<b>` said to be
          // ordinary is ordinary).
          how = switch (value) {
            'bold' => how.weighing(700),
            'normal' => how.weighing(400),
            'bolder' => how.weighing(
              inherited.weight,
              bolder: inherited.bolder + 1,
            ),
            _ => switch (RegExp(r'^[1-9]00$').hasMatch(value)) {
              true => how.weighing(int.parse(value)),
              false => how,
            },
          };
        case 'font-style':
          if (value == 'italic' || value == 'oblique') {
            how = how.but(italic: true);
          } else if (value == 'normal') {
            how = how.but(italic: false);
          }
        case 'text-decoration' || 'text-decoration-line':
          // In place of the line the thing has of itself (under a link,
          // under `<u>`, through `<s>`): "none" takes that away. Lines
          // from what is around it stay, as they do on a page.
          final lines = value.split(_spaces);
          how = how.but(
            underlined: inherited.underlined || lines.contains('underline'),
            struck: inherited.struck || lines.contains('line-through'),
            overlined: inherited.overlined || lines.contains('overline'),
            bare: tag == 'a' && how.link != inherited.link ? true : null,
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
        // As its first letter runs.
        'auto' => _firstRuns(element.text),
        _ => null,
      };

  static final _letter = RegExp(r'\p{L}', unicode: true);

  /// Whether the first letter of [text] is of a script written right to
  /// left (Hebrew, Arabic and their neighbours). Null: it has no letter.
  static bool? _firstRuns(String text) {
    final letter = _letter
        .firstMatch(text.length > 4000 ? text.substring(0, 4000) : text)
        ?.group(0);
    if (letter == null) return null;
    final at = letter.runes.first;
    return (at >= 0x0590 && at <= 0x08FF) ||
        (at >= 0xFB1D && at <= 0xFDFF) ||
        (at >= 0xFE70 && at <= 0xFEFF) ||
        (at >= 0x10800 && at <= 0x10FFF) ||
        (at >= 0x1E800 && at <= 0x1EFFF);
  }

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
      final of255 = rgb.group(at + 1) == '%' ? number * 255 / 100 : number;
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
