/// A chapter (or every chapter) of a fic, as the reader view shows it:
/// what was written, and nothing of the page it was on. It is made of the
/// few things below and can hold nothing else, so whatever a page held
/// that is not writing (scripts, forms, frames) has nowhere to be.
class Chapter {
  const new({
    required this.site,
    required this.title,
    required this.authors,
    required this.here,
    required this.parts,
    this.of,
    this.previous,
    this.next,
  });

  /// `ao3` or `ffn`.
  final String site;

  /// The fic's title.
  final String title;
  final List<String> authors;

  /// Which chapter this is, from 1; for a whole fic on one page, its last.
  final int here;

  /// How many chapters there are to be. Null: its writer has not said.
  final int? of;

  /// One for a chapter; every chapter for a whole fic on one page.
  final List<ChapterPart> parts;

  /// The chapter before and the chapter after, on the fic's site.
  final Uri? previous;
  final Uri? next;

  /// True for a whole fic on one page.
  bool get whole => parts.length > 1;
}

class ChapterPart {
  const new({
    required this.text,
    this.title,
    this.before = const [],
    this.after = const [],
  });

  /// "Chapter 3: The Lighthouse". Null where the site gives none.
  final String? title;

  /// What the writer says before and after the text.
  final List<Note> before;
  final List<Block> text;
  final List<Note> after;
}

enum NoteKind { summary, notes }

/// Something the writer says beside the text: folded away until asked for.
class Note {
  const new(this.kind, this.text);

  final NoteKind kind;
  final List<Block> text;
}

/// Where the lines of a block sit. Null where a block says nothing: the
/// reader's own choice then.
enum Sits { centre, right, justified }

/// A piece of the text that stands on its own lines.
sealed class Block {
  const new();
}

class Paragraph extends Block {
  const new(this.text, {this.sits, this.rightToLeft});

  final List<Inline> text;
  final Sits? sits;

  /// The writing's own direction, where the page said it. Null: as the
  /// letters themselves say.
  final bool? rightToLeft;
}

/// A heading inside the text. [level] 3 is the largest there is: the fic's
/// title and the chapter's are above it.
class Heading extends Block {
  const new(this.level, this.text, {this.sits});

  final int level;
  final List<Inline> text;
  final Sits? sits;
}

/// Quoted, or set apart: a letter, a text message, a poem.
class Quote extends Block {
  const new(this.text);

  final List<Block> text;
}

/// A break in the scene.
class Rule extends Block {
  const new();
}

class Items extends Block {
  const new(this.items, {this.numbered = false, this.from = 1});

  final List<List<Block>> items;
  final bool numbered;

  /// The number the first item has.
  final int from;
}

/// Set in from the margin: the meaning under a term.
class Inset extends Block {
  const new(this.text);

  final List<Block> text;
}

/// Text whose spaces and line ends are kept as written.
class Verbatim extends Block {
  const new(this.text);

  final String text;
}

class Picture extends Block {
  const new(this.address, {this.says = ''});

  /// Always `https`.
  final Uri address;

  /// What the picture is of, in words, where the page said.
  final String says;
}

/// Something the page played or showed from elsewhere (a video, a song):
/// here a link to it.
class Elsewhere extends Block {
  const new(this.address);

  final Uri address;
}

class Grid extends Block {
  const new(this.rows, {this.caption = const []});

  final List<List<GridCell>> rows;
  final List<Inline> caption;
}

class GridCell {
  const new(this.text, {this.heading = false, this.across = 1});

  final List<Block> text;
  final bool heading;

  /// How many columns it spans.
  final int across;
}

/// Folded away under a line of its own until the reader opens it.
class Fold extends Block {
  const new(this.says, this.text);

  final List<Inline> says;
  final List<Block> text;
}

/// A piece of a line.
sealed class Inline {
  const new();
}

class Words extends Inline {
  const new(this.text, [this.how = const How()]);

  final String text;
  final How how;
}

/// The line ends here.
class LineEnd extends Inline {
  const new();
}

/// A picture in a line of words.
class InlinePicture extends Inline {
  const new(this.address, {this.says = ''});

  final Uri address;
  final String says;
}

/// How some words are set.
class How {
  const new({
    this.bold,
    this.italic = false,
    this.underlined = false,
    this.struck = false,
    this.overlined = false,
    this.smallCaps = false,
    this.code = false,
    this.raised = false,
    this.lowered = false,
    this.marked = false,
    this.size = 1,
    this.colour,
    this.behind,
    this.link,
    this.means,
  });

  /// True: bold. False: said not to be, inside something bold. Null: as
  /// what is around it.
  final bool? bold;
  final bool italic;
  final bool underlined;
  final bool struck;
  final bool overlined;
  final bool smallCaps;

  /// In letters all of one width.
  final bool code;

  /// Above the line (a footnote's number), or below it.
  final bool raised;
  final bool lowered;

  /// Highlighted.
  final bool marked;

  /// Against the text around it: 1 is the same. 0.6 to 3.
  final double size;

  /// The colour the writer gave the letters and what is behind them, as
  /// 0xRRGGBB. Null: none given.
  final int? colour;
  final int? behind;

  /// Where the words lead. Always `http` or `https`.
  final Uri? link;

  /// What the words stand for (an abbreviation spelled out, a translation).
  final String? means;

  How but({
    bool? bold,
    bool? italic,
    bool? underlined,
    bool? struck,
    bool? overlined,
    bool? smallCaps,
    bool? code,
    bool? raised,
    bool? lowered,
    bool? marked,
    double? size,
    int? colour,
    int? behind,
    Uri? link,
    String? means,
  }) => How(
    bold: bold ?? this.bold,
    italic: italic ?? this.italic,
    underlined: underlined ?? this.underlined,
    struck: struck ?? this.struck,
    overlined: overlined ?? this.overlined,
    smallCaps: smallCaps ?? this.smallCaps,
    code: code ?? this.code,
    raised: raised ?? this.raised,
    lowered: lowered ?? this.lowered,
    marked: marked ?? this.marked,
    size: size ?? this.size,
    colour: colour ?? this.colour,
    behind: behind ?? this.behind,
    link: link ?? this.link,
    means: means ?? this.means,
  );
}

/// [value] written out the same wherever this runs: a browser says "2"
/// where a phone says "2.0".
String _number(double value) =>
    value == value.roundToDouble() ? '${value.toInt()}.0' : '$value';

/// The words of [blocks] and how they are put together, one thing to a
/// line: for looking at what a chapter came to (in a test, in a report)
/// without drawing it.
String outline(List<Block> blocks, [String indent = '']) {
  final lines = StringBuffer();
  String said(List<Inline> text) => text.map((piece) {
    switch (piece) {
      case LineEnd():
        return '⏎';
      case InlinePicture(:final address, :final says):
        return '[picture $address "$says"]';
      case Words(:final text, :final how):
        final marks = [
          if (how.bold ?? false) 'b',
          if (how.bold == false) 'not-b',
          if (how.italic) 'i',
          if (how.underlined) 'u',
          if (how.struck) 's',
          if (how.overlined) 'o',
          if (how.smallCaps) 'sc',
          if (how.code) 'code',
          if (how.raised) 'sup',
          if (how.lowered) 'sub',
          if (how.marked) 'mark',
          if (how.size != 1) 'x${_number(how.size)}',
          if (how.colour != null)
            '#${how.colour!.toRadixString(16).padLeft(6, '0')}',
          if (how.behind != null)
            'on#${how.behind!.toRadixString(16).padLeft(6, '0')}',
          if (how.link != null) '-> ${how.link}',
          if (how.means != null) '= ${how.means}',
        ];
        return marks.isEmpty ? text : '{${marks.join(' ')}: $text}';
    }
  }).join();
  for (final block in blocks) {
    switch (block) {
      case Paragraph(:final text, :final sits, :final rightToLeft):
        final about = [
          if (sits != null) sits.name,
          if (rightToLeft != null)
            if (rightToLeft) 'rtl' else 'ltr',
        ];
        lines.writeln(
          '${indent}p${about.isEmpty ? '' : '(${about.join(' ')})'}: '
          '${said(text)}',
        );
      case Heading(:final level, :final text, :final sits):
        lines.writeln(
          '${indent}h$level${sits == null ? '' : '(${sits.name})'}: '
          '${said(text)}',
        );
      case Quote(:final text):
        lines
          ..writeln('${indent}quote')
          ..write(outline(text, '$indent  '));
      case Rule():
        lines.writeln('${indent}rule');
      case Items(:final items, :final numbered, :final from):
        for (final (at, item) in items.indexed) {
          lines
            ..writeln('$indent${numbered ? '${from + at}.' : '•'}')
            ..write(outline(item, '$indent  '));
        }
      case Inset(:final text):
        lines
          ..writeln('${indent}inset')
          ..write(outline(text, '$indent  '));
      case Verbatim(:final text):
        lines.writeln('${indent}verbatim: ${text.replaceAll('\n', '⏎')}');
      case Picture(:final address, :final says):
        lines.writeln('${indent}picture $address "$says"');
      case Elsewhere(:final address):
        lines.writeln('${indent}elsewhere $address');
      case Grid(:final rows, :final caption):
        lines.writeln(
          '${indent}grid${caption.isEmpty ? '' : ': ${said(caption)}'}',
        );
        for (final row in rows) {
          lines.writeln('$indent  row');
          for (final cell in row) {
            lines
              ..writeln(
                '$indent    ${cell.heading ? 'heading ' : ''}cell'
                '${cell.across > 1 ? ' across ${cell.across}' : ''}',
              )
              ..write(outline(cell.text, '$indent      '));
          }
        }
      case Fold(:final says, :final text):
        lines
          ..writeln('${indent}fold: ${said(says)}')
          ..write(outline(text, '$indent  '));
    }
  }
  return lines.toString();
}
