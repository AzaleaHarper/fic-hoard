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
  const new(this.text, {this.sits, this.rightToLeft, this.loose = false});

  final List<Inline> text;
  final Sits? sits;

  /// The writing's own direction, where the page said it. Null: that of
  /// what is around it.
  final bool? rightToLeft;

  /// True: words that were not written as a paragraph, and stand on lines
  /// of their own all the same (in a box, a list item, a cell). A line of
  /// them follows the one before with no room between, as lines of verse
  /// do.
  final bool loose;
}

/// A heading inside the text. [level] 3 is the largest there is: the fic's
/// title and the chapter's are above it.
class Heading extends Block {
  const new(this.level, this.text, {this.sits, this.rightToLeft});

  final int level;
  final List<Inline> text;
  final Sits? sits;
  final bool? rightToLeft;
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

  final List<Item> items;
  final bool numbered;

  /// The number the first item has.
  final int from;
}

class Item {
  const new(this.text, {this.marked = true});

  final List<Block> text;

  /// False: something written between the items of a list (another list,
  /// most often): set in as they are, with no mark or number of its own.
  final bool marked;
}

/// Set in from the margin: the meaning under a term.
class Inset extends Block {
  const new(this.text);

  final List<Block> text;
}

/// Text whose spaces and line ends are kept as written.
class Verbatim extends Block {
  const new(this.text);

  final List<Inline> text;
}

class Picture extends Block {
  const new(
    this.address, {
    this.says = '',
    this.ornament = false,
    this.link,
    this.loose = false,
  });

  /// Always `https`.
  final Uri address;

  /// What the picture is of, in words, where the page said.
  final String says;

  /// True where the page gave it a description with nothing in it: its
  /// writer's way of saying it is only an ornament, and that someone
  /// listening misses nothing by it. (No description at all is not that:
  /// it is a picture nobody described.)
  final bool ornament;

  /// Where pressing the picture leads. Always `http` or `https`.
  final Uri? link;

  /// As [Paragraph.loose].
  final bool loose;
}

/// Blocks that something was said of together: what is behind them, which
/// way their writing runs, or that they stand apart from what is around
/// them (a picture with its caption, a list of terms).
class Group extends Block {
  const new(this.text, {this.behind, this.rightToLeft, this.apart = false});

  final List<Block> text;

  /// The colour behind all of it, as 0xRRGGBB.
  final int? behind;
  final bool? rightToLeft;
  final bool apart;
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
  const new(
    this.text, {
    this.heading = false,
    this.across = 1,
    this.down = 1,
    this.behind,
  });

  final List<Block> text;
  final bool heading;

  /// How many columns it is across, and how many rows down.
  final int across;
  final int down;

  /// The colour behind it, as 0xRRGGBB.
  final int? behind;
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
  const new(this.address, {this.says = '', this.ornament = false, this.link});

  final Uri address;
  final String says;

  /// As [Picture.ornament].
  final bool ornament;

  /// Where pressing the picture leads. Always `http` or `https`.
  final Uri? link;
}

/// Words with small words over them: how they are read aloud (the sounds
/// of a Japanese or Chinese word, most often).
class Glossed extends Inline {
  const new(this.text, this.above);

  final List<Inline> text;
  final List<Inline> above;
}

/// How some words are set.
class How {
  const new({
    this.weight,
    this.bolder = 0,
    this.italic = false,
    this.underlined = false,
    this.struck = false,
    this.overlined = false,
    this.smallCaps = false,
    this.code = false,
    this.raised = false,
    this.lowered = false,
    this.marked = false,
    this.quiet = false,
    this.bare = false,
    this.size = 1,
    this.colour,
    this.behind,
    this.link,
    this.means,
    this.meansOf,
  });

  /// How heavy the letters are, where the writer gave a number for it:
  /// 100 (thin) to 900, 400 being ordinary and 700 bold. Null: as heavy
  /// as the reader has their text.
  final int? weight;

  /// How many times over the words were made bolder than that.
  final int bolder;

  /// How heavy the letters come to, where the text around them is [body]
  /// heavy. "Bolder" is a step up, as a browser takes it: thin to
  /// ordinary, ordinary to bold, bold to the heaviest.
  int weightIn(int body) {
    var heavy = weight ?? body;
    for (var step = 0; step < bolder; step++) {
      heavy = heavy < 350
          ? 400
          : heavy < 550
          ? 700
          : 900;
    }
    return heavy;
  }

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

  /// In the quieter ink: what is said under a picture.
  final bool quiet;

  /// A link whose writer took the line from under it.
  final bool bare;

  /// Against the text around it: 1 is the same. 0.6 to 3.
  final double size;

  /// The colour the writer gave the letters and what is behind them, as
  /// 0xRRGGBB. Null: none given.
  final int? colour;
  final int? behind;

  /// Where the words lead. Always `http` or `https`.
  final Uri? link;

  /// What the words stand for (an abbreviation spelled out, a translation);
  /// and which of the things explained in the chapter this is, so that
  /// what it stands for is said once, after the last of its words.
  final String? means;
  final int? meansOf;

  How but({
    int? bolder,
    bool? italic,
    bool? underlined,
    bool? struck,
    bool? overlined,
    bool? smallCaps,
    bool? code,
    bool? raised,
    bool? lowered,
    bool? marked,
    bool? quiet,
    bool? bare,
    double? size,
    int? colour,
    Uri? link,
    String? means,
    int? meansOf,
  }) => How(
    weight: weight,
    bolder: bolder ?? this.bolder,
    italic: italic ?? this.italic,
    underlined: underlined ?? this.underlined,
    struck: struck ?? this.struck,
    overlined: overlined ?? this.overlined,
    smallCaps: smallCaps ?? this.smallCaps,
    code: code ?? this.code,
    raised: raised ?? this.raised,
    lowered: lowered ?? this.lowered,
    marked: marked ?? this.marked,
    quiet: quiet ?? this.quiet,
    bare: bare ?? this.bare,
    size: size ?? this.size,
    colour: colour ?? this.colour,
    behind: behind,
    link: link ?? this.link,
    means: means ?? this.means,
    meansOf: meansOf ?? this.meansOf,
  );

  /// This, as heavy as [weight] says (null: as the reader has their
  /// text), made bolder [bolder] times over.
  How weighing(int? weight, {int bolder = 0}) =>
      _with(weight: weight, bolder: bolder, behind: behind);

  /// This, with [behind] behind it (or nothing, for null).
  How onto(int? behind) =>
      _with(weight: weight, bolder: bolder, behind: behind);

  How _with({
    required int? weight,
    required int bolder,
    required int? behind,
  }) => How(
    weight: weight,
    bolder: bolder,
    italic: italic,
    underlined: underlined,
    struck: struck,
    overlined: overlined,
    smallCaps: smallCaps,
    code: code,
    raised: raised,
    lowered: lowered,
    marked: marked,
    quiet: quiet,
    bare: bare,
    size: size,
    colour: colour,
    behind: behind,
    link: link,
    means: means,
    meansOf: meansOf,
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
  String colour(int value) => value.toRadixString(16).padLeft(6, '0');
  String said(List<Inline> text) => text.map((piece) {
    switch (piece) {
      case LineEnd():
        return '⏎';
      case InlinePicture(
        :final address,
        :final says,
        :final ornament,
        :final link,
      ):
        return '[picture${ornament ? '(ornament)' : ''} $address "$says"'
            '${link == null ? '' : ' -> $link'}]';
      case Glossed(:final text, :final above):
        return '[${said(text)} ^ ${said(above)}]';
      case Words(:final text, :final how):
        final marks = [
          if (how.weight != null) 'w${how.weight}',
          if (how.bolder == 1) 'b',
          if (how.bolder > 1) 'b${how.bolder}',
          if (how.italic) 'i',
          if (how.underlined) 'u',
          if (how.struck) 's',
          if (how.overlined) 'o',
          if (how.smallCaps) 'sc',
          if (how.code) 'code',
          if (how.raised) 'sup',
          if (how.lowered) 'sub',
          if (how.marked) 'mark',
          if (how.quiet) 'quiet',
          if (how.size != 1) 'x${_number(how.size)}',
          if (how.colour != null) '#${colour(how.colour!)}',
          if (how.behind != null) 'on#${colour(how.behind!)}',
          if (how.link != null) '-> ${how.link}',
          if (how.bare) 'bare',
          if (how.means != null) '= ${how.means}',
        ];
        final shown = text.replaceAll('\n', '⏎');
        return marks.isEmpty ? shown : '{${marks.join(' ')}: $shown}';
    }
  }).join();
  String direction(bool rightToLeft) => rightToLeft ? 'rtl' : 'ltr';
  for (final block in blocks) {
    switch (block) {
      case Paragraph(
        :final text,
        :final sits,
        :final rightToLeft,
        :final loose,
      ):
        final about = [
          ?sits?.name,
          if (rightToLeft != null) direction(rightToLeft),
        ];
        lines.writeln(
          '$indent${loose ? 'line' : 'p'}'
          '${about.isEmpty ? '' : '(${about.join(' ')})'}: ${said(text)}',
        );
      case Heading(:final level, :final text, :final sits, :final rightToLeft):
        final about = [
          ?sits?.name,
          if (rightToLeft != null) direction(rightToLeft),
        ];
        lines.writeln(
          '${indent}h$level${about.isEmpty ? '' : '(${about.join(' ')})'}: '
          '${said(text)}',
        );
      case Quote(:final text):
        lines
          ..writeln('${indent}quote')
          ..write(outline(text, '$indent  '));
      case Rule():
        lines.writeln('${indent}rule');
      case Items(:final items, :final numbered, :final from):
        var number = from;
        for (final item in items) {
          lines
            ..writeln(
              '$indent${!item.marked
                  ? '-'
                  : numbered
                  ? '${number++}.'
                  : '•'}',
            )
            ..write(outline(item.text, '$indent  '));
        }
      case Inset(:final text):
        lines
          ..writeln('${indent}inset')
          ..write(outline(text, '$indent  '));
      case Verbatim(:final text):
        lines.writeln('${indent}verbatim: ${said(text)}');
      case Picture(
        :final address,
        :final says,
        :final ornament,
        :final link,
        :final loose,
      ):
        lines.writeln(
          '${indent}picture${loose ? '(loose)' : ''}'
          '${ornament ? '(ornament)' : ''} $address "$says"'
          '${link == null ? '' : ' -> $link'}',
        );
      case Elsewhere(:final address):
        lines.writeln('${indent}elsewhere $address');
      case Group(:final text, :final behind, :final rightToLeft, :final apart):
        final about = [
          if (behind != null) 'on#${colour(behind)}',
          if (rightToLeft != null) direction(rightToLeft),
          if (apart) 'apart',
        ];
        lines
          ..writeln('${indent}group(${about.join(' ')})')
          ..write(outline(text, '$indent  '));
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
                '${cell.across > 1 ? ' across ${cell.across}' : ''}'
                '${cell.down > 1 ? ' down ${cell.down}' : ''}'
                '${cell.behind == null ? '' : ' on#${colour(cell.behind!)}'}',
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
