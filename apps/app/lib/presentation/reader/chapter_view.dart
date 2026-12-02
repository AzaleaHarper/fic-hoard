import 'dart:async';

import 'package:fic_hoard/application/reader/chapter_screen.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/reader/reader_fonts.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Where a picture in a chapter comes from. (A test gives its own.)
typedef PictureOf = ImageProvider Function(Uri address);

ImageProvider _fromTheWeb(Uri address) => NetworkImage(address.toString());

/// Where the reader is in the chapter a [ChapterView] shows, and the way
/// to take them somewhere in it. One is made by whoever shows the view and
/// handed to it.
class ChapterPlace implements ChapterScreen {
  final _scroll = ScrollController();
  final GlobalKey<State<StatefulWidget>> _foot = GlobalKey();
  var _laidOut = false;

  /// What the view was last told to go to before it could.
  double? _wanted;

  @override
  bool get ready => _laidOut && _scroll.hasClients;

  double get _range => _scroll.position.maxScrollExtent;

  @override
  double? get through {
    if (!ready) return null;
    final range = _range;
    return range <= 0 ? 0 : (_scroll.offset / range).clamp(0.0, 1.0);
  }

  @override
  bool get atEnd {
    if (!ready) return false;
    final foot = _foot.currentContext?.size?.height ?? 0;
    return _scroll.offset >= _range - foot;
  }

  @override
  void goTo(double fraction) {
    if (!ready) {
      _wanted = fraction;
      return;
    }
    _scroll.jumpTo((fraction.clamp(0.0, 1.0) * _range).roundToDouble());
  }

  void dispose() => _scroll.dispose();
}

/// A chapter, drawn: the fic's title and who it is by, each part with what
/// its writer says around it, the way to the chapters either side, and
/// where the chapter ends.
///
/// It draws a [Chapter], which holds writing and nothing else. Nothing a
/// site's page did can happen here: there is no page.
class ChapterView extends StatefulWidget {
  const new({
    required this.chapter,
    required this.look,
    required this.place,
    required this.onLink,
    this.onPrevious,
    this.onNext,
    this.onLaidOut,
    this.onTap,
    this.pictureOf = _fromTheWeb,
    super.key,
  });

  final Chapter chapter;
  final TextLook look;
  final ChapterPlace place;

  /// The reader pressed a link in the text.
  final ValueChanged<Uri> onLink;

  /// The reader asked for the chapter before, or after. Null: there is
  /// none.
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  /// The chapter is on screen in the typeface asked for, and its place
  /// can be told.
  final VoidCallback? onLaidOut;

  /// The page was touched and let go, where nothing on it is to be
  /// pressed and with no words chosen.
  final VoidCallback? onTap;
  final PictureOf pictureOf;

  @override
  State<ChapterView> createState() => _ChapterViewState();
}

class _ChapterViewState extends State<ChapterView> {
  /// The look drawn: the one asked for, once its typeface can be drawn.
  TextLook? _drawn;

  /// True while the reader has words of the chapter chosen.
  var _choosing = false;
  final _chosen = GlobalKey<SelectionAreaState>();

  static bool _canDraw(TextLook look) =>
      ReaderFonts.ready(look.font) && ReaderFonts.ready(ReaderFonts.code);

  @override
  void initState() {
    super.initState();
    _draw(widget.look, keep: null);
  }

  @override
  void didUpdateWidget(ChapterView old) {
    super.didUpdateWidget(old);
    if (!identical(widget.chapter, old.chapter)) {
      // Another chapter: from its top, or from where it is sent next.
      widget.place._laidOut = false;
      if (widget.look != _drawn) {
        _draw(widget.look, keep: null);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _laidOut(null));
      }
    } else if (widget.look != old.look) {
      // The lines are about to fall differently: the reader stays as far
      // through the chapter as they were, not as many points down it.
      _draw(widget.look, keep: widget.place.through);
    }
  }

  /// Draws the chapter as [look] has it, [keep] of the way through: now
  /// if its typeface is there to draw with, and when it is if not (what
  /// was drawn before stays until then).
  void _draw(TextLook look, {required double? keep}) {
    void laidOut() =>
        WidgetsBinding.instance.addPostFrameCallback((_) => _laidOut(keep));
    if (_canDraw(look)) {
      // Called while this is being built or rebuilt: what is set here is
      // what the build that follows draws.
      _drawn = look;
      laidOut();
      return;
    }
    unawaited(
      Future.wait([
        ReaderFonts.load(look.font),
        ReaderFonts.load(ReaderFonts.code),
      ]).then((_) {
        if (!mounted || look != widget.look) return;
        setState(() => _drawn = look);
        laidOut();
      }),
    );
  }

  void _laidOut(double? through) {
    if (!mounted) return;
    final place = widget.place.._laidOut = true;
    final to = place._wanted ?? through;
    place._wanted = null;
    if (to != null && place.ready) place.goTo(to);
    widget.onLaidOut?.call();
  }

  @override
  Widget build(BuildContext context) {
    final look = _drawn;
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final colours = PaperColours.of(
      (look ?? widget.look).paper,
      phoneIsDark: dark,
    );
    final paper = Color(0xFF000000 | colours.paper);
    if (look == null) {
      return ColoredBox(color: paper, child: const SizedBox.expand());
    }
    final words = AppLocalizations.of(context);
    final chapter = widget.chapter;
    final set = _Setting(
      look: look,
      colours: colours,
      words: words,
      onLink: widget.onLink,
      pictureOf: widget.pictureOf,
    );
    Widget column(List<Widget> children) => Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 40 * set.em),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: look.margin.toDouble()),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        brightness: colours.dark ? Brightness.dark : Brightness.light,
        textSelectionTheme: TextSelectionThemeData(
          selectionColor: set.link.withValues(alpha: 0.3),
        ),
      ),
      child: ColoredBox(
        color: paper,
        child: DefaultTextStyle(
          style: set.body,
          child: SelectionArea(
            key: _chosen,
            onSelectionChanged: (chosen) =>
                _choosing = chosen != null && chosen.plainText.isNotEmpty,
            // Under the selection, so that a touch that is not on a link or
            // a button is this one's; with words chosen, it lets go of them
            // and is nothing more.
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              excludeFromSemantics: true,
              onTap: widget.onTap == null
                  ? null
                  : () {
                      if (_choosing) {
                        _chosen.currentState?.selectableRegion
                          ?..hideToolbar()
                          ..clearSelection();
                      } else {
                        widget.onTap!();
                      }
                    },
              child: Scrollbar(
                controller: widget.place._scroll,
                child: CustomScrollView(
                  // Another chapter is another page: from its top, with
                  // nothing of the last one's left open.
                  key: ObjectKey(chapter),
                  controller: widget.place._scroll,
                  slivers: [
                    SliverToBoxAdapter(
                      child: column([
                        SizedBox(height: 1.3 * set.em),
                        Semantics(
                          header: true,
                          child: Text(
                            chapter.title,
                            style: set.body.copyWith(
                              fontSize: 1.45 * set.em,
                              height: 1.25,
                              fontWeight: set.bolder,
                            ),
                          ),
                        ),
                        SizedBox(height: 0.25 * set.em),
                        if (chapter.authors.isNotEmpty)
                          Text(
                            words.readerBy(chapter.authors.join(', ')),
                            style: set.body.copyWith(
                              fontSize: 0.95 * set.em,
                              color: set.quiet,
                            ),
                          ),
                        SizedBox(height: 1.2 * set.em),
                      ]),
                    ),
                    if (chapter.whole)
                      // Every chapter of a fic can be a great deal to lay
                      // out at once: each is laid out as it comes near.
                      SliverList.builder(
                        itemCount: chapter.parts.length,
                        itemBuilder: (context, at) =>
                            column([_Part(chapter.parts[at], set)]),
                      )
                    else
                      SliverToBoxAdapter(
                        child: column([_Part(chapter.parts.single, set)]),
                      ),
                    SliverToBoxAdapter(
                      child: KeyedSubtree(
                        key: widget.place._foot,
                        child: column([
                          SizedBox(height: 2.5 * set.em),
                          if (widget.onNext != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: FilledButton(
                                onPressed: widget.onNext,
                                child: Text(words.readerNext),
                              ),
                            ),
                          if (widget.onPrevious != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: set.ink,
                                  side: BorderSide(color: set.rule),
                                ),
                                onPressed: widget.onPrevious,
                                child: Text(words.readerPrevious),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 24, bottom: 40),
                            child: Text(
                              chapter.next == null
                                  ? words.readerEndNewest(
                                      chapter.here,
                                      chapter.of?.toString() ??
                                          words.readerUnknownCount,
                                    )
                                  : words.readerEnd(
                                      chapter.here,
                                      chapter.of?.toString() ??
                                          words.readerUnknownCount,
                                    ),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: set.quiet,
                                fontSize: 15,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How everything in a chapter is drawn: the reader's look, worked out.
class _Setting {
  new({
    required this.look,
    required PaperColours colours,
    required this.words,
    required this.onLink,
    required this.pictureOf,
  }) : ink = Color(0xFF000000 | colours.ink),
       quiet = Color(0xFF000000 | colours.quiet),
       rule = Color(0xFF000000 | colours.rule),
       link = Color(0xFF000000 | colours.link),
       _scale = 1;

  new _aside(_Setting of)
    : look = of.look,
      words = of.words,
      onLink = of.onLink,
      pictureOf = of.pictureOf,
      ink = of.quiet,
      quiet = of.quiet,
      rule = of.rule,
      link = of.link,
      _scale = 0.92;

  /// This, for what is beside the text and not of it (a writer's note):
  /// a little smaller and quieter.
  late final aside = _Setting._aside(this);

  final double _scale;

  final TextLook look;
  final AppLocalizations words;
  final ValueChanged<Uri> onLink;
  final PictureOf pictureOf;
  final Color ink;
  final Color quiet;
  final Color rule;
  final Color link;

  /// The height of the letters: what every other measure is against.
  double get em => look.size * _scale;

  FontWeight get weight => FontWeight.values[look.weight ~/ 100 - 1];

  /// Bold, against the weight the text is in.
  FontWeight get bolder =>
      look.weight >= 700 ? FontWeight.w900 : FontWeight.w700;

  late final body = TextStyle(
    fontFamily: look.font.family,
    fontSize: em,
    fontWeight: weight,
    fontStyle: FontStyle.normal,
    height: look.spacing,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    color: ink,
    decoration: TextDecoration.none,
  );

  late final code = TextStyle(fontFamily: ReaderFonts.code.family);
}

class _Part extends StatelessWidget {
  const new(this.part, this.set);

  final ChapterPart part;
  final _Setting set;

  @override
  Widget build(BuildContext context) {
    final title = part.title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          SizedBox(height: 0.8 * set.em),
          Semantics(
            header: true,
            child: Text(
              title,
              style: set.body.copyWith(
                fontSize: 1.15 * set.em,
                height: 1.3,
                fontWeight: set.bolder,
              ),
            ),
          ),
          SizedBox(height: set.em),
        ],
        for (final note in part.before) _NoteBox(note, set),
        _Blocks(part.text, set),
        for (final note in part.after) _NoteBox(note, set),
        SizedBox(height: set.em),
      ],
    );
  }
}

/// Blocks one under another, a line's height between them.
class _Blocks extends StatelessWidget {
  const new(this.blocks, this.set);

  final List<Block> blocks;
  final _Setting set;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (at, block) in blocks.indexed)
        Padding(
          padding: EdgeInsets.only(
            bottom: at == blocks.length - 1 ? 0 : set.em,
          ),
          child: _block(block),
        ),
    ],
  );

  Widget _block(Block block) => switch (block) {
    Paragraph(:final text, :final sits, :final rightToLeft) => _Lines(
      text,
      set,
      sits: sits,
      rightToLeft: rightToLeft,
    ),
    Heading(:final text, :final sits) => Padding(
      padding: EdgeInsets.only(top: 0.6 * set.em),
      child: Semantics(
        header: true,
        child: _Lines(text, set, sits: sits, heading: true),
      ),
    ),
    Quote(:final text) => DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(start: BorderSide(color: set.rule, width: 3)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: set.em),
        child: _Blocks(text, set),
      ),
    ),
    Rule() => Padding(
      padding: EdgeInsets.symmetric(vertical: set.em),
      child: FractionallySizedBox(
        widthFactor: 0.6,
        child: Divider(height: 1, thickness: 1, color: set.rule),
      ),
    ),
    Items(:final items, :final numbered, :final from) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (at, item) in items.indexed)
          Padding(
            padding: EdgeInsets.only(
              bottom: at == items.length - 1 ? 0 : 0.4 * set.em,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: (numbered ? 2.4 : 1.4) * set.em,
                  child: Text(
                    numbered ? '${from + at}.' : '•',
                    textAlign: TextAlign.end,
                  ),
                ),
                SizedBox(width: 0.5 * set.em),
                Expanded(child: _Blocks(item, set)),
              ],
            ),
          ),
      ],
    ),
    Inset(:final text) => Padding(
      padding: EdgeInsetsDirectional.only(start: 2 * set.em),
      child: _Blocks(text, set),
    ),
    Verbatim(:final text) => Text(text, style: set.code),
    Picture(:final address, :final says) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: _PictureBox(address, says, set),
    ),
    Elsewhere(:final address) => OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: set.link,
        side: BorderSide(color: set.rule),
        padding: const EdgeInsets.all(12),
      ),
      onPressed: () => set.onLink(address),
      child: Text(
        set.words.readerElsewhere(
          address.host.startsWith('www.')
              ? address.host.substring(4)
              : address.host,
        ),
      ),
    ),
    Grid() => _GridBox(block, set),
    Fold(:final says, :final text) => _FoldBox(
      says: says.isEmpty ? Text(set.words.readerFold) : _Lines(says, set),
      set: set,
      child: _Blocks(text, set),
    ),
  };
}

/// A line of words (as many lines as it takes), each piece set as it was
/// written.
class _Lines extends StatefulWidget {
  const new(
    this.text,
    this.set, {
    this.sits,
    this.rightToLeft,
    this.heading = false,
  });

  final List<Inline> text;
  final _Setting set;
  final Sits? sits;
  final bool? rightToLeft;
  final bool heading;

  @override
  State<_Lines> createState() => _LinesState();
}

class _LinesState extends State<_Lines> {
  /// What listens for a press on each link: made with the links, and
  /// let go of with them.
  final _presses = <TapGestureRecognizer>[];

  void _forget() {
    for (final press in _presses) {
      press.dispose();
    }
    _presses.clear();
  }

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _forget();
    final set = widget.set;
    final base = widget.heading
        ? set.body.copyWith(fontWeight: set.bolder)
        : set.body;
    return Text.rich(
      TextSpan(
        style: base,
        children: [for (final piece in widget.text) _span(piece, base)],
      ),
      textAlign: switch (widget.sits) {
        Sits.centre => TextAlign.center,
        Sits.right => TextAlign.right,
        Sits.justified => TextAlign.justify,
        null => set.look.justified ? TextAlign.justify : TextAlign.start,
      },
      textDirection: switch (widget.rightToLeft) {
        true => TextDirection.rtl,
        false => TextDirection.ltr,
        null => null,
      },
    );
  }

  InlineSpan _span(Inline piece, TextStyle base) {
    final set = widget.set;
    switch (piece) {
      case LineEnd():
        return const TextSpan(text: '\n');
      case InlinePicture(:final address, :final says):
        return WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _PictureBox(address, says, set),
        );
      case Words(:final text, :final how):
        final size = set.em * how.size;
        final link = how.link;
        final weight = switch (how.bold) {
          true => set.bolder,
          false => set.weight,
          null => base.fontWeight!,
        };
        var style = TextStyle(
          fontWeight: weight,
          fontStyle: how.italic ? FontStyle.italic : null,
          fontFamily: how.code ? ReaderFonts.code.family : null,
          fontSize: how.size == 1 ? null : size,
          color: link != null
              ? set.link
              : set.look.colours && how.colour != null
              ? Color(0xFF000000 | how.colour!)
              : null,
          backgroundColor: set.look.colours && how.behind != null
              ? Color(0xFF000000 | how.behind!)
              : how.marked
              ? set.rule
              : null,
        );
        final lines = [
          if (how.underlined || link != null) TextDecoration.underline,
          if (how.struck) TextDecoration.lineThrough,
          if (how.overlined) TextDecoration.overline,
        ];
        if (lines.isNotEmpty) {
          style = style.copyWith(decoration: TextDecoration.combine(lines));
        } else if (how.means != null) {
          style = style.copyWith(
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.dotted,
          );
        }
        TapGestureRecognizer? press;
        if (link != null) {
          press = TapGestureRecognizer()..onTap = () => set.onLink(link);
          _presses.add(press);
        }
        final means = how.means;
        final pieces = <InlineSpan>[
          // A press is heard by the piece that holds the words, and by no
          // piece around it.
          if (how.smallCaps)
            ..._smallCaps(text, size, press)
          else
            TextSpan(text: text, recognizer: press),
          if (means != null)
            TextSpan(
              text: ' ($means)',
              style: TextStyle(
                color: set.quiet,
                fontSize: size * 0.85,
                decoration: TextDecoration.none,
              ),
            ),
        ];
        if (how.raised || how.lowered) {
          // Text has no way to lift part of a line, so this part is a
          // small line of its own, set above or below where it stands.
          final small = base
              .merge(style)
              .copyWith(fontSize: size * 0.75, height: 1);
          return WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            // (Room is kept where it is moved to: a touch is only taken
            // inside the room a thing has in its line, and a footnote's
            // mark is a link.)
            child: Padding(
              padding: how.raised
                  ? EdgeInsets.only(top: 0.4 * size)
                  : EdgeInsets.only(bottom: 0.15 * size),
              child: Transform.translate(
                offset: Offset(0, how.raised ? -0.4 * size : 0.15 * size),
                child: Text.rich(TextSpan(style: small, children: pieces)),
              ),
            ),
          );
        }
        return TextSpan(style: style, children: pieces);
    }
  }

  /// Small capitals: what was written small is set as capitals a little
  /// smaller than the real ones. (Not every typeface has its own.)
  static final _small = RegExp(r'[\p{Ll}]+|[^\p{Ll}]+', unicode: true);
  static final _lower = RegExp(r'^\p{Ll}', unicode: true);

  List<InlineSpan> _smallCaps(
    String text,
    double size,
    TapGestureRecognizer? press,
  ) => [
    for (final run in _small.allMatches(text).map((match) => match[0]!))
      if (_lower.hasMatch(run))
        TextSpan(
          text: run.toUpperCase(),
          style: TextStyle(fontSize: size * 0.8),
          recognizer: press,
        )
      else
        TextSpan(text: run, recognizer: press),
  ];
}

class _PictureBox extends StatelessWidget {
  const new(this.address, this.says, this.set);

  final Uri address;
  final String says;
  final _Setting set;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: Image(
      image: set.pictureOf(address),
      semanticLabel: says.isEmpty ? null : says,
      // A picture that will not come is what it was of, in words.
      errorBuilder: (context, error, stack) => Text(
        says.isEmpty ? set.words.readerPictureMissing : says,
        style: set.body.copyWith(color: set.quiet, fontStyle: FontStyle.italic),
      ),
    ),
  );
}

class _GridBox extends StatelessWidget {
  const new(this.grid, this.set);

  final Grid grid;
  final _Setting set;

  @override
  Widget build(BuildContext context) {
    // A table has to have as many cells in every row: a cell across
    // several columns is followed by empty ones, and a short row is
    // filled out.
    final columns = grid.rows
        .map((row) => row.fold(0, (sum, cell) => sum + cell.across))
        .reduce((most, count) => count > most ? count : most);
    Widget cell(GridCell? cell) => Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 0.5 * set.em,
        vertical: 0.3 * set.em,
      ),
      child: cell == null
          ? const SizedBox.shrink()
          : ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 16 * set.em),
              child: _Blocks(cell.text, set),
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (grid.caption.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: 0.4 * set.em),
            child: _Lines(grid.caption, set),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.all(color: set.rule),
            children: [
              for (final row in grid.rows)
                TableRow(
                  children: [
                    for (final given in row) ...[
                      cell(given),
                      for (var more = 1; more < given.across; more++)
                        cell(null),
                    ],
                    for (
                      var short = row.fold(0, (sum, cell) => sum + cell.across);
                      short < columns;
                      short++
                    )
                      cell(null),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Something the writer said beside the text, folded away under its name.
class _NoteBox extends StatelessWidget {
  const new(this.note, this.set);

  final Note note;
  final _Setting set;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: set.em),
    child: _FoldBox(
      says: Text(switch (note.kind) {
        NoteKind.summary => set.words.readerNoteSummary,
        NoteKind.notes => set.words.readerNoteNotes,
      }),
      set: set.aside,
      child: DefaultTextStyle(
        style: set.aside.body,
        child: _Blocks(note.text, set.aside),
      ),
    ),
  );
}

/// What is under a line of its own until the reader opens it.
class _FoldBox extends StatefulWidget {
  const new({required this.says, required this.set, required this.child});

  final Widget says;
  final _Setting set;
  final Widget child;

  @override
  State<_FoldBox> createState() => _FoldBoxState();
}

class _FoldBoxState extends State<_FoldBox> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final style = set.body;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: set.rule),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 0.9 * set.em,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _open ? Icons.expand_more : Icons.chevron_right,
                        color: style.color,
                        size: 1.2 * set.em,
                      ),
                      SizedBox(width: 0.4 * set.em),
                      Expanded(
                        child: DefaultTextStyle.merge(
                          style: style.copyWith(fontWeight: set.bolder),
                          child: widget.says,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: EdgeInsets.fromLTRB(
                0.9 * set.em,
                0,
                0.9 * set.em,
                0.9 * set.em,
              ),
              child: widget.child,
            ),
        ],
      ),
    );
  }
}
