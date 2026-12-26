import 'dart:async';
import 'dart:math' as math;

import 'package:fic_hoard/application/reader/chapter_screen.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/readable.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/reader/link_stops.dart';
import 'package:fic_hoard/presentation/reader/reader_fonts.dart';
import 'package:fic_hoard/presentation/shared/in_its_language.dart';
import 'package:fic_hoard/presentation/shared/key_scroll.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Where a picture in a chapter comes from. (A test gives its own.)
typedef PictureOf = ImageProvider Function(Uri address);

ImageProvider _fromTheWeb(Uri address) => NetworkImage(address.toString());

/// Where a picture drawn from lines and shapes (an SVG) is had from.
typedef DrawingOf = BytesLoader Function(Uri address);

BytesLoader _drawingFromTheWeb(Uri address) => switch (address.data) {
  final data? => SvgBytesLoader(data.contentAsBytes()),
  null => SvgNetworkLoader(address.toString()),
};

/// True for a picture drawn from lines and shapes: an SVG, which a
/// browser draws, and which is not an image of dots.
bool _isDrawing(Uri address) =>
    address.data?.mimeType == 'image/svg+xml' ||
    (!address.isScheme('data') && address.path.toLowerCase().endsWith('.svg'));

/// Where the reader is in the chapter a [ChapterView] shows, and the way
/// to take them somewhere in it. One is made by whoever shows the view and
/// handed to it.
class ChapterPlace implements ChapterScreen {
  final _scroll = ScrollController();
  final GlobalKey<State<StatefulWidget>> _foot = GlobalKey();
  var _laidOut = false;

  /// What the view was last told to go to before it could.
  double? _wanted;

  /// The chapter's words, for the keyboard, while a view draws them.
  FocusNode? _keys;

  /// Gives the keyboard to the chapter (its keys move it), where it is
  /// drawn: as it opens, and when what had the keyboard over it went.
  void takeKeyboard() => _keys?.requestFocus();

  /// True while the keyboard is on the chapter.
  bool get hasKeyboard => _keys?.hasFocus ?? false;

  /// True while the chapter is at its top (or not drawn yet): its title
  /// is then the first thing on the screen.
  bool get atTop => !_scroll.hasClients || _scroll.offset <= 0;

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
    this.out,
    this.headroom = 0,
    this.language,
    this.onPrevious,
    this.onNext,
    this.onKudos,
    this.onLaidOut,
    this.onTap,
    this.pictureOf = _fromTheWeb,
    this.drawingOf = _drawingFromTheWeb,
    super.key,
  });

  final Chapter chapter;

  /// How many chapters are out, where the screen this is on says so
  /// elsewhere (the reader's line: "chapter 4 of 7"): the end of the
  /// chapter then says that number, not the number its writer plans.
  /// Null: nothing else says, and the chapter's own count is given.
  final int? out;

  /// Room left empty above the fic's title: as tall as what the screen
  /// lays over the top of the page by itself (the reader's line), so that
  /// the chapter starts below it and nothing covers its title.
  final double headroom;

  /// The language the fic is written in, as its site names it ("Русский",
  /// "Russian"): what a screen reader is told the fic's own words are in.
  /// Null: its site does not say.
  final String? language;

  final TextLook look;
  final ChapterPlace place;

  /// The reader pressed a link in the text.
  final ValueChanged<Uri> onLink;

  /// The reader asked for the chapter before, or after. Null: there is
  /// none.
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  /// Shows the fic's kudos button on its site. Null: this is not the end
  /// of a whole fic, or its site has no kudos.
  final VoidCallback? onKudos;

  /// The chapter is on screen in the typeface asked for, and its place
  /// can be told.
  final VoidCallback? onLaidOut;

  /// The page was touched and let go, where nothing on it is to be
  /// pressed and with no words chosen.
  final VoidCallback? onTap;

  /// Where the chapter's pictures are had from: the web, but for a test.
  final PictureOf pictureOf;
  final DrawingOf drawingOf;

  @override
  State<ChapterView> createState() => _ChapterViewState();
}

class _ChapterViewState extends State<ChapterView> {
  /// The look drawn: the one asked for, once its typeface can be drawn.
  TextLook? _drawn;

  /// True while the reader has words of the chapter chosen.
  var _choosing = false;
  final _chosen = GlobalKey<SelectionAreaState>();

  /// The keyboard's attention, while it is on the chapter's words.
  final _words = FocusNode(debugLabel: 'chapter words');

  static bool _canDraw(TextLook look) =>
      ReaderFonts.ready(look.font) && ReaderFonts.ready(ReaderFonts.code);

  @override
  void initState() {
    super.initState();
    _draw(widget.look, keep: null);
    widget.place._keys = _words;
    // The keyboard starts on the chapter, unless it is already on
    // something: its keys move it, and the reader's keys (the menu's) are
    // heard.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final on = FocusManager.instance.primaryFocus;
      if (mounted && (on == null || on is FocusScopeNode)) {
        _words.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    if (identical(widget.place._keys, _words)) widget.place._keys = null;
    _words.dispose();
    super.dispose();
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
      language: widget.language,
      onLink: widget.onLink,
      pictureOf: widget.pictureOf,
      drawingOf: widget.drawingOf,
    );
    Widget column(List<Widget> children) => Center(
      child: ConstrainedBox(
        // About 66 letters to a line: what is easiest to read.
        constraints: BoxConstraints(maxWidth: 33 * set.em),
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
            focusNode: _words,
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
                // A keyboard's keys (a page-turner's) move the chapter.
                child: ScrollsWithKeys(
                  controller: widget.place._scroll,
                  arrows: true,
                  text: _words,
                  child: CustomScrollView(
                    // Another chapter is another page: from its top, with
                    // nothing of the last one's left open.
                    key: ObjectKey(chapter),
                    controller: widget.place._scroll,
                    slivers: [
                      SliverToBoxAdapter(
                        child: column([
                          SizedBox(
                            height: widget.headroom + _Head.above * set.em,
                          ),
                          // The page's headings in their order: the
                          // fic's name, under it the chapter's, under
                          // that the writer's own.
                          InItsLanguage(
                            language: set.language,
                            words: chapter.title,
                            child: Semantics(
                              header: true,
                              headingLevel: 1,
                              child: Text(
                                chapter.title,
                                style: set.body.copyWith(
                                  fontSize: 1.45 * set.em,
                                  height: 1.25,
                                  fontWeight: _Setting.weighing(
                                    _Setting.heading,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (chapter.authors.isNotEmpty) ...[
                            SizedBox(height: _Head.belowTitle * set.em),
                            Text(
                              words.readerBy(chapter.authors.join(', ')),
                              style: set.body.copyWith(
                                fontSize: 0.95 * set.em,
                                color: set.quiet,
                              ),
                            ),
                          ],
                        ]),
                      ),
                      if (chapter.whole)
                        // Every chapter of a fic can be a great deal to lay
                        // out at once: each is laid out as it comes near.
                        SliverList.builder(
                          itemCount: chapter.parts.length,
                          itemBuilder: (context, at) => column([
                            _Part(
                              chapter.parts[at],
                              set,
                              above: at == 0
                                  ? _Head.below(chapter)
                                  : _Part.room(chapter.parts[at - 1]).$2,
                            ),
                          ]),
                        )
                      else
                        SliverToBoxAdapter(
                          child: column([
                            _Part(
                              chapter.parts.single,
                              set,
                              above: _Head.below(chapter),
                            ),
                          ]),
                        ),
                      SliverToBoxAdapter(
                        child: KeyedSubtree(
                          key: widget.place._foot,
                          child: column([
                            SizedBox(
                              height:
                                  math.max(
                                    2.5,
                                    _Part.room(chapter.parts.last).$2,
                                  ) *
                                  set.em,
                            ),
                            if (widget.onNext != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: FilledButton(
                                  onPressed: widget.onNext,
                                  child: Text(words.readerNext),
                                ),
                              ),
                            if (widget.onKudos != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: set.ink,
                                    iconColor: set.ink,
                                    side: BorderSide(color: set.rule),
                                  ),
                                  onPressed: widget.onKudos,
                                  icon: const Icon(
                                    Icons.favorite_border,
                                    size: 20,
                                  ),
                                  label: Text(words.leaveKudos),
                                ),
                              ),
                            if (widget.onPrevious != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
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
                              padding: const EdgeInsets.only(
                                top: 24,
                                bottom: 40,
                              ),
                              child: Text(
                                chapter.next == null
                                    ? words.readerEndNewest(
                                        chapter.here,
                                        (widget.out ?? chapter.of)
                                                ?.toString() ??
                                            words.readerUnknownCount,
                                      )
                                    : words.readerEnd(
                                        chapter.here,
                                        (widget.out ?? chapter.of)
                                                ?.toString() ??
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
    required this.language,
    required this.onLink,
    required this.pictureOf,
    required this.drawingOf,
  }) : ink = Color(0xFF000000 | colours.ink),
       quiet = Color(0xFF000000 | colours.quiet),
       rule = Color(0xFF000000 | colours.rule),
       link = Color(0xFF000000 | colours.link),
       paper = colours.paper,
       ground = colours.paper,
       beside = false,
       _scale = 1;

  new _aside(_Setting of)
    : look = of.look,
      words = of.words,
      language = of.language,
      onLink = of.onLink,
      pictureOf = of.pictureOf,
      drawingOf = of.drawingOf,
      ink = of.quiet,
      quiet = of.quiet,
      rule = of.rule,
      link = of.link,
      paper = of.paper,
      ground = of.ground,
      beside = true,
      _scale = 0.92;

  new _on(_Setting of, this.ground)
    : look = of.look,
      words = of.words,
      language = of.language,
      onLink = of.onLink,
      pictureOf = of.pictureOf,
      drawingOf = of.drawingOf,
      ink = of.ink,
      quiet = of.quiet,
      rule = of.rule,
      link = of.link,
      paper = of.paper,
      beside = of.beside,
      _scale = of._scale;

  /// This, for what is beside the text and not of it (a writer's note):
  /// a little smaller and quieter.
  late final aside = _Setting._aside(this);

  /// This, for what sits on a ground the writer gave it (a box, a cell):
  /// [behind], where the reader has the writer's colours.
  _Setting on(int? behind) =>
      behind == null || !look.colours ? this : _Setting._on(this, behind);

  /// True for what is beside the text.
  final bool beside;

  final double _scale;

  final TextLook look;
  final AppLocalizations words;

  /// The language the fic is written in, as its site names it. Null: its
  /// site does not say.
  final String? language;
  final ValueChanged<Uri> onLink;
  final PictureOf pictureOf;
  final DrawingOf drawingOf;
  final Color ink;
  final Color quiet;
  final Color rule;
  final Color link;

  /// The paper the chapter is on, and what this part of it is drawn on
  /// (the paper, or a ground of the writer's): as `0xRRGGBB`.
  final int paper;
  final int ground;

  /// [chosen] (null: the ink) as it is drawn on [on] (null: on [ground]):
  /// where it would not read there, as near to it as reads (a writer's
  /// colours were chosen for one paper, not for all). Null where that is
  /// just the ink on the paper.
  Color? readable(Color? chosen, {int? on}) {
    final under = on ?? ground;
    if (chosen == null && under == paper) return null;
    final colour = (chosen ?? ink).toARGB32() & 0xFFFFFF;
    final drawn = readableOn(colour, under);
    return drawn == colour && chosen != null
        ? chosen
        : Color(0xFF000000 | drawn);
  }

  /// The height of the letters: what every other measure is against.
  double get em => look.size * _scale;

  /// Letters as heavy as [heavy] says, 100 to 900.
  static FontWeight weighing(int heavy) =>
      FontWeight.values[(heavy ~/ 100 - 1).clamp(0, 8)];

  FontWeight get weight => weighing(look.weight);

  /// What a title or a heading is set in: bold, however heavy the text.
  static const heading = 700;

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
}

/// The room round the head of a chapter (the fic's title, and who it is
/// by), in heights of a letter of the text.
abstract final class _Head {
  static const double above = 1.3 * 1.45;
  static const double belowTitle = 0.25 * 1.45;

  /// What the head asks for below itself.
  static double below(Chapter chapter) =>
      chapter.authors.isEmpty ? belowTitle : 1.2 * 0.95;
}

class _Part extends StatelessWidget {
  const new(this.part, this.set, {required this.above});

  final ChapterPart part;
  final _Setting set;

  /// The room what is over this part asks for below itself, in heights
  /// of a letter. (As between blocks: the larger of the two is left, not
  /// both. See [_room].)
  final double above;

  /// The room a part's title asks for.
  static const (double, double) _title = (2 * 1.15, 1.15);

  /// The room what a writer says beside a part asks for.
  static const _note = (1.0, 1.0);

  static List<(double, double)> _rooms(ChapterPart part) => [
    if (part.title != null) _title,
    for (final _ in part.before) _note,
    if (part.text.isNotEmpty)
      (_room(part.text.first, 0).$1, _room(part.text.last, 0).$2),
    for (final _ in part.after) _note,
  ];

  /// The room [part] asks for above its first thing and below its last.
  static (double, double) room(ChapterPart part) {
    final rooms = _rooms(part);
    return rooms.isEmpty ? (0, 0) : (rooms.first.$1, rooms.last.$2);
  }

  @override
  Widget build(BuildContext context) {
    final title = part.title;
    final things = [
      // (Not told in the fic's language, as the text is: its first words,
      // "Chapter 3", are its site's.)
      if (title != null)
        Semantics(
          header: true,
          headingLevel: 2,
          child: Text(
            title,
            style: set.body.copyWith(
              fontSize: 1.15 * set.em,
              height: 1.3,
              fontWeight: _Setting.weighing(_Setting.heading),
            ),
          ),
        ),
      for (final note in part.before) _NoteBox(note, set),
      if (part.text.isNotEmpty)
        InItsLanguage(language: set.language, child: _Blocks(part.text, set)),
      for (final note in part.after) _NoteBox(note, set),
    ];
    final rooms = _rooms(part);
    final children = <Widget>[];
    var over = above;
    for (final (at, thing) in things.indexed) {
      final room = math.max(over, rooms[at].$1);
      if (room > 0) children.add(SizedBox(height: room * set.em));
      children.add(thing);
      over = rooms[at].$2;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// The room a block asks for above and below itself, in heights of a
/// letter: what a page gives each kind of thing. Between two blocks there
/// is the larger of what the one asks for below and the other above, not
/// both; and a block that only holds others (a quotation, a list) asks
/// for at least what its first and last ask for.
(double, double) _room(Block block, int listsDeep) {
  (double, double) around(double own, List<Block> inside, [int? deep]) =>
      inside.isEmpty
      ? (own, own)
      : (
          math.max(own, _room(inside.first, deep ?? listsDeep).$1),
          math.max(own, _room(inside.last, deep ?? listsDeep).$2),
        );
  return switch (block) {
    // A paragraph, a line's height before the next. Words that were not
    // written as one (a line of a letter, of a poem) follow on at once.
    Paragraph(:final loose) || Picture(:final loose) => (0, loose ? 0 : 1),
    Elsewhere() => (0, 1),
    Heading() => (1.6, 0.8),
    Rule() => (2, 2),
    Verbatim() || Fold() => (1, 1),
    Grid() => (0, 0),
    Quote(:final text) => around(1, text),
    Inset(:final text) => around(0, text),
    Group(:final text, :final apart) => around(apart ? 1 : 0, text),
    // (A list inside a list is one with it.)
    Items(:final items) => around(listsDeep > 0 ? 0 : 1, [
      ...items.first.text.take(1),
      if (items.last.text.isNotEmpty) items.last.text.last,
    ], listsDeep + 1),
  };
}

/// Blocks one under another, with the room between them that each asks
/// for.
class _Blocks extends StatelessWidget {
  const new(this.blocks, this.set, {this.listsDeep = 0, this.closed = false});

  final List<Block> blocks;
  final _Setting set;

  /// How many lists these are inside.
  final int listsDeep;

  /// True where the room the first block asks for above itself and the
  /// last below is inside what holds these (a cell of a table), not
  /// outside it.
  final bool closed;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    if (closed && blocks.isNotEmpty) {
      final room = _room(blocks.first, listsDeep).$1;
      if (room > 0) children.add(SizedBox(height: room * set.em));
    }
    for (final (at, block) in blocks.indexed) {
      if (at > 0) {
        final room = math.max(
          _room(blocks[at - 1], listsDeep).$2,
          _room(block, listsDeep).$1,
        );
        if (room > 0) children.add(SizedBox(height: room * set.em));
      }
      children.add(_block(block));
    }
    if (closed && blocks.isNotEmpty) {
      final room = _room(blocks.last, listsDeep).$2;
      if (room > 0) children.add(SizedBox(height: room * set.em));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  /// [text], inside this; on a ground of the writer's, where [on] is one.
  Widget _inside(List<Block> text, {int? listsDeep, int? on}) =>
      _Blocks(text, set.on(on), listsDeep: listsDeep ?? this.listsDeep);

  Widget _block(Block block) => switch (block) {
    Paragraph(:final text, :final sits, :final rightToLeft, :final loose) =>
      _Lines(text, set, sits: sits, rightToLeft: rightToLeft, loose: loose),
    Heading(:final level, :final text, :final sits, :final rightToLeft) =>
      Semantics(
        header: true,
        headingLevel: level.clamp(3, 6),
        child: _Lines(
          text,
          set,
          sits: sits,
          rightToLeft: rightToLeft,
          heading: true,
        ),
      ),
    Quote(:final text) => DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(start: BorderSide(color: set.rule, width: 3)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: set.em),
        child: _inside(text),
      ),
    ),
    Rule() => FractionallySizedBox(
      widthFactor: 0.6,
      child: Divider(height: 1, thickness: 1, color: set.rule),
    ),
    Items() => _items(block),
    Inset(:final text) => Padding(
      padding: EdgeInsetsDirectional.only(start: 2 * set.em),
      child: _inside(text),
    ),
    Verbatim(:final text) => _Lines(text, set, verbatim: true),
    Picture() => _picture(block),
    Elsewhere(:final address) => InTheAppsLanguage(
      child: OutlinedButton(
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
    ),
    Group(:final text, :final behind, :final rightToLeft) => _group(
      _inside(text, on: behind),
      behind: behind,
      rightToLeft: rightToLeft,
    ),
    Grid() => _GridBox(block, set),
    Fold(:final says, :final text) => _FoldBox(
      says: says.isEmpty
          ? Text(set.words.readerFold)
          : _Lines(says, set, loose: true),
      ours: says.isEmpty,
      set: set,
      child: _inside(text),
    ),
  };

  Widget _picture(Picture picture) {
    final box = _PictureBox(
      picture.address,
      picture.says,
      set,
      ornament: picture.ornament,
      link: picture.link,
    );
    final placed = Align(
      alignment: AlignmentDirectional.centerStart,
      child: box,
    );
    return box.toldByTheApp ? InTheAppsLanguage(child: placed) : placed;
  }

  Widget _group(Widget child, {int? behind, bool? rightToLeft}) {
    var group = child;
    if (behind != null && set.look.colours) {
      group = ColoredBox(color: Color(0xFF000000 | behind), child: group);
    }
    if (rightToLeft != null) {
      group = Directionality(
        textDirection: rightToLeft ? TextDirection.rtl : TextDirection.ltr,
        child: group,
      );
    }
    return group;
  }

  Widget _items(Items list) {
    final children = <Widget>[];
    var number = list.from;
    for (final (at, item) in list.items.indexed) {
      if (at > 0) {
        final before = list.items[at - 1].text;
        final room = math.max(
          before.isEmpty ? 0.0 : _room(before.last, listsDeep + 1).$2,
          item.text.isEmpty ? 0.0 : _room(item.text.first, listsDeep + 1).$1,
        );
        if (room > 0) children.add(SizedBox(height: room * set.em));
      }
      children.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: (list.numbered ? 2.4 : 1.4) * set.em,
              child: !item.marked
                  ? null
                  : list.numbered
                  ? Text('${number++}.', textAlign: TextAlign.end)
                  : _Mark(listsDeep, set),
            ),
            SizedBox(width: 0.5 * set.em),
            Expanded(child: _inside(item.text, listsDeep: listsDeep + 1)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// The mark before an item of a list: a dot, a ring for a list inside a
/// list, a square for one inside that, as a page has them. They are
/// drawn: not every typeface has all three.
class _Mark extends StatelessWidget {
  const new(this.listsDeep, this.set);

  final int listsDeep;
  final _Setting set;

  @override
  Widget build(BuildContext context) {
    final across = 0.34 * set.em;
    return Semantics(
      label: '•',
      // As tall as a line of the text, the mark in the middle of it.
      child: SizedBox(
        height: set.em * set.look.spacing,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Container(
            width: across,
            height: across,
            decoration: switch (listsDeep) {
              0 => BoxDecoration(color: set.ink, shape: BoxShape.circle),
              1 => BoxDecoration(
                border: Border.all(color: set.ink, width: across / 5),
                shape: BoxShape.circle,
              ),
              _ => BoxDecoration(color: set.ink),
            },
          ),
        ),
      ),
    );
  }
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
    this.loose = false,
    this.verbatim = false,
  });

  final List<Inline> text;
  final _Setting set;
  final Sits? sits;
  final bool? rightToLeft;
  final bool heading;

  /// As [Paragraph.loose]: not a paragraph, so not set as one where the
  /// reader has paragraphs justified.
  final bool loose;

  /// True for text set as it was typed: in letters of one width.
  final bool verbatim;

  @override
  State<_Lines> createState() => _LinesState();
}

class _LinesState extends State<_Lines> {
  /// What listens for a press on each link: made with the links, and
  /// let go of with them.
  final _presses = <TapGestureRecognizer>[];

  /// Those of them that are in the text of these lines, and not in a small
  /// line of their own set in them.
  final _inLine = <TapGestureRecognizer>[];

  /// For each thing explained in these lines, the last of its pieces:
  /// what it means is said once, after that one.
  final _lastOf = <int, Words>{};

  void _forget() {
    for (final press in _presses) {
      press.dispose();
    }
    _presses.clear();
    _inLine.clear();
  }

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  void _explained(List<Inline> text) {
    for (final piece in text) {
      switch (piece) {
        case Words(:final how):
          if (how.meansOf case final of?) _lastOf[of] = piece;
        case Glossed(:final text, :final above):
          _explained(text);
          _explained(above);
        case LineEnd() || InlinePicture():
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _forget();
    _lastOf.clear();
    _explained(widget.text);
    final set = widget.set;
    var base = set.body;
    if (widget.heading) {
      base = base.copyWith(fontWeight: _Setting.weighing(_Setting.heading));
    }
    if (widget.verbatim) {
      base = base.copyWith(fontFamily: ReaderFonts.code.family);
    }
    // Paragraphs of the text are what the reader has justified: not a
    // heading, a line that is no paragraph, typed text, or a note.
    final justified =
        set.look.justified &&
        !(widget.heading || widget.loose || widget.verbatim || set.beside);
    final lines = Text.rich(
      TextSpan(
        style: base,
        // (A link in the line, and the words either side of it, are told
        // the fic's language with their own words: what is told around
        // the text does not reach them.)
        locale: languageToTell(context, set.language),
        children: [for (final piece in widget.text) _span(piece, base)],
      ),
      textAlign: switch (widget.sits) {
        Sits.centre => TextAlign.center,
        Sits.right => TextAlign.right,
        Sits.justified => TextAlign.justify,
        null => justified ? TextAlign.justify : TextAlign.start,
      },
      textDirection: switch (widget.rightToLeft) {
        true => TextDirection.rtl,
        false => TextDirection.ltr,
        null => null,
      },
    );
    return _inLine.isEmpty
        ? lines
        : LinkStops(links: [..._inLine], child: lines);
  }

  /// [piece], set against [base]; [scale] times its size, for the small
  /// words over a word.
  InlineSpan _span(Inline piece, TextStyle base, {double scale = 1}) {
    final set = widget.set;
    switch (piece) {
      case LineEnd():
        return const TextSpan(text: '\n');
      case InlinePicture(
        :final address,
        :final says,
        :final ornament,
        :final link,
      ):
        final box = _PictureBox(
          address,
          says,
          set,
          ornament: ornament,
          link: link,
        );
        // Standing on the line, as a letter does.
        return WidgetSpan(
          alignment: PlaceholderAlignment.aboveBaseline,
          baseline: TextBaseline.alphabetic,
          child: box.toldByTheApp ? InTheAppsLanguage(child: box) : box,
        );
      case Glossed(:final text, :final above):
        // The small words over the word: a line of their own above it,
        // the word itself standing on the line it is in.
        return WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            verticalDirection: VerticalDirection.up,
            children: [
              Text.rich(
                TextSpan(
                  style: base.copyWith(height: 1.2),
                  children: [
                    for (final under in text) _span(under, base, scale: scale),
                  ],
                ),
              ),
              Text.rich(
                TextSpan(
                  style: base.copyWith(
                    fontSize: set.em * scale * 0.5,
                    height: 1.2,
                  ),
                  children: [
                    for (final over in above)
                      _span(over, base, scale: scale * 0.5),
                  ],
                ),
              ),
            ],
          ),
        );
      case Words(:final text, :final how):
        final size = set.em * how.size * scale;
        final link = how.link;
        final heavy = how.weightIn(
          widget.heading ? _Setting.heading : set.look.weight,
        );
        var style = TextStyle(
          fontWeight: _Setting.weighing(heavy),
          fontStyle: how.italic ? FontStyle.italic : null,
          fontFamily: how.code ? ReaderFonts.code.family : null,
          fontSize: how.size == 1 && scale == 1 ? null : size,
          color: set.readable(
            link != null
                ? set.link
                : set.look.colours && how.colour != null
                ? Color(0xFF000000 | how.colour!)
                : how.quiet
                ? set.quiet
                : null,
            on: set.look.colours ? how.behind : null,
          ),
          backgroundColor: set.look.colours && how.behind != null
              ? Color(0xFF000000 | how.behind!)
              : how.marked
              ? set.rule
              : null,
        );
        final lines = [
          if (how.underlined || (link != null && !how.bare))
            TextDecoration.underline,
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
          if (!how.raised && !how.lowered) _inLine.add(press);
        }
        final means = identical(_lastOf[how.meansOf], piece) ? how.means : null;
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
          final mark = Text.rich(TextSpan(style: small, children: pieces));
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
                child: press == null
                    ? mark
                    : LinkStops(links: [press], child: mark),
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

/// A picture, fetched when the reader comes near it: a chapter of many
/// pictures does not ask for them all as it opens. Pressed, it leads where
/// the link it is in leads.
class _PictureBox extends StatefulWidget {
  const new(
    this.address,
    this.says,
    this.set, {
    required this.ornament,
    this.link,
  });

  final Uri address;
  final String says;
  final _Setting set;

  /// As [Picture.ornament].
  final bool ornament;
  final Uri? link;

  /// What someone listening is told it is: what the page said it is of;
  /// where the page said nothing, that it is a picture nobody described,
  /// so that they know something is there. Nothing (null) where its writer
  /// marked it as an ornament, unless it is a link: that needs a name to
  /// be pressed by.
  String? get told => says.isNotEmpty
      ? says
      : ornament && link == null
      ? null
      : set.words.readerPictureUndescribed;

  /// True where what is told of it is the app's own words, and not its
  /// writer's.
  bool get toldByTheApp => says.isEmpty && told != null;

  @override
  State<_PictureBox> createState() => _PictureBoxState();
}

class _PictureBoxState extends State<_PictureBox> {
  /// How far from the part of the chapter on the screen a picture is
  /// fetched: a few screens away, so it is there by the time it is read.
  static const _near = 1250.0;

  ScrollableState? _page;
  ScrollPosition? _position;
  var _wanted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final page = Scrollable.maybeOf(context, axis: Axis.vertical);
    final position = page?.position;
    if (!identical(position, _position)) {
      _position?.removeListener(_soon);
      _position = position;
      if (!_wanted) position?.addListener(_soon);
    }
    _page = page;
    if (page == null) {
      // Nothing scrolls it: it is where it is.
      _wanted = true;
    } else {
      _soon();
    }
  }

  @override
  void didUpdateWidget(_PictureBox old) {
    super.didUpdateWidget(old);
    // (Smaller letters bring everything below them nearer.)
    _soon();
  }

  @override
  void dispose() {
    _position?.removeListener(_soon);
    super.dispose();
  }

  var _looking = false;

  /// Looks where the picture is once the page has been laid out again:
  /// as it scrolls, things are where they were until then.
  void _soon() {
    if (_wanted || _looking) return;
    _looking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _looking = false;
      _look();
    });
  }

  void _look() {
    if (_wanted || !mounted) return;
    final box = context.findRenderObject();
    final page = _page?.context.findRenderObject();
    if (box is! RenderBox || page is! RenderBox) return;
    if (!box.attached || !box.hasSize || !page.attached || !page.hasSize) {
      return;
    }
    final top = box.localToGlobal(Offset.zero, ancestor: page).dy;
    if (top > page.size.height + _near || top + box.size.height < -_near) {
      return;
    }
    _position?.removeListener(_soon);
    setState(() => _wanted = true);
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final says = widget.says;
    final link = widget.link;
    final told = widget.told;
    if (!_wanted) {
      const room = SizedBox.square(dimension: 1);
      if (told == null) return room;
      return Semantics(label: told, image: true, child: room);
    }
    // A picture that will not come is what it was of, in words. (They
    // are what is told of it then; of an ornament nothing is.)
    Widget missing(BuildContext context, Object error, StackTrace? stack) =>
        ExcludeSemantics(
          excluding: told == null,
          child: Text(
            says.isEmpty ? set.words.readerPictureMissing : says,
            style: set.body.copyWith(
              color: set.quiet,
              fontStyle: FontStyle.italic,
            ),
          ),
        );
    final picture = ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: _isDrawing(widget.address)
          // Drawn as a browser draws it, as the app before this one did.
          ? SvgPicture(
              set.drawingOf(widget.address),
              semanticsLabel: told,
              excludeFromSemantics: told == null,
              errorBuilder: missing,
            )
          : Image(
              image: set.pictureOf(widget.address),
              semanticLabel: told,
              excludeFromSemantics: told == null,
              errorBuilder: missing,
            ),
    );
    if (link == null) return picture;
    // One thing to a screen reader: a picture, by its name, that leads
    // somewhere when pressed.
    return MergeSemantics(
      child: Semantics(
        link: true,
        child: Focus(
          onKeyEvent: (_, event) {
            if (!opensLink(event)) return KeyEventResult.ignored;
            set.onLink(link);
            return KeyEventResult.handled;
          },
          child: GestureDetector(onTap: () => set.onLink(link), child: picture),
        ),
      ),
    );
  }
}

class _GridBox extends StatelessWidget {
  const new(this.grid, this.set);

  final Grid grid;
  final _Setting set;

  @override
  Widget build(BuildContext context) {
    // Where each cell is: the next place in its row that no cell from a
    // row above reaches down into.
    final taken = <(int, int)>{};
    final cells = <Widget>[];
    final captioned = grid.caption.isEmpty ? 0 : 1;
    var columns = 1;
    for (final (at, row) in grid.rows.indexed) {
      var column = 0;
      for (final cell in row) {
        while (taken.contains((at, column))) {
          column++;
        }
        final down = math.min(cell.down, grid.rows.length - at);
        for (var below = 0; below < down; below++) {
          for (var beside = 0; beside < cell.across; beside++) {
            taken.add((at + below, column + beside));
          }
        }
        final behind = cell.behind;
        cells.add(
          _Cell(
            row: at + captioned,
            column: column,
            across: cell.across,
            down: down,
            behind: behind != null && set.look.colours
                ? Color(0xFF000000 | behind)
                : null,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 0.5 * set.em,
                vertical: 0.3 * set.em,
              ),
              child: _Blocks(cell.text, set.on(behind), closed: true),
            ),
          ),
        );
        column += cell.across;
        if (column > columns) columns = column;
      }
    }
    if (captioned == 1) {
      // What the table is called, over all of it and as wide.
      cells.add(
        _Cell(
          row: 0,
          column: 0,
          across: columns,
          down: 1,
          ruled: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: 0.3 * set.em),
            child: _Lines(grid.caption, set, sits: Sits.centre, loose: true),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: _SpanTable(
          columns: columns,
          rows: grid.rows.length + captioned,
          fit: box.maxWidth,
          rule: set.rule,
          rightToLeft: Directionality.of(context) == TextDirection.rtl,
          children: cells,
        ),
      ),
    );
  }
}

/// Where a cell is in a [_SpanTable], and how far it reaches.
class _Cell extends ParentDataWidget<_CellAt> {
  const new({
    required this.row,
    required this.column,
    required this.across,
    required this.down,
    required super.child,
    this.ruled = true,
    this.behind,
  });

  final int row;
  final int column;
  final int across;
  final int down;

  /// False for what is called a cell only to be laid out with them (the
  /// table's caption): no line round it, and it does not widen a column.
  final bool ruled;
  final Color? behind;

  @override
  void applyParentData(RenderObject renderObject) {
    final at = renderObject.parentData! as _CellAt;
    if (at.row == row &&
        at.column == column &&
        at.across == across &&
        at.down == down &&
        at.ruled == ruled &&
        at.behind == behind) {
      return;
    }
    at
      ..row = row
      ..column = column
      ..across = across
      ..down = down
      ..ruled = ruled
      ..behind = behind;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _SpanTable;
}

class _CellAt extends ContainerBoxParentData<RenderBox> {
  int row = 0;
  int column = 0;
  int across = 1;
  int down = 1;
  bool ruled = true;
  Color? behind;

  /// The room the cell has, lines not counted.
  Rect room = Rect.zero;
}

/// A table whose cells can be across several columns and down several
/// rows. It is as wide as what is in it wants where that fits in [fit],
/// and as narrow as its longest words let it be where it does not (it is
/// then scrolled sideways by what holds it): as a browser lays a table
/// out.
class _SpanTable extends MultiChildRenderObjectWidget {
  const new({
    required this.columns,
    required this.rows,
    required this.fit,
    required this.rule,
    required this.rightToLeft,
    super.children,
  });

  final int columns;
  final int rows;
  final double fit;
  final Color rule;
  final bool rightToLeft;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSpanTable()
    ..columns = columns
    ..rows = rows
    ..fit = fit
    ..rule = rule
    ..rightToLeft = rightToLeft;

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderSpanTable renderObject,
  ) {
    renderObject
      ..columns = columns
      ..rows = rows
      ..fit = fit
      ..rule = rule
      ..rightToLeft = rightToLeft;
  }
}

class _RenderSpanTable extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _CellAt>,
        RenderBoxContainerDefaultsMixin<RenderBox, _CellAt> {
  /// How thick the lines between cells are.
  static const _line = 1.0;

  int _columns = 1;
  int get columns => _columns;
  set columns(int value) {
    if (value == _columns) return;
    _columns = value;
    markNeedsLayout();
  }

  int _rows = 1;
  int get rows => _rows;
  set rows(int value) {
    if (value == _rows) return;
    _rows = value;
    markNeedsLayout();
  }

  double _fit = double.infinity;
  double get fit => _fit;
  set fit(double value) {
    if (value == _fit) return;
    _fit = value;
    markNeedsLayout();
  }

  Color _rule = const Color(0xFF000000);
  Color get rule => _rule;
  set rule(Color value) {
    if (value == _rule) return;
    _rule = value;
    markNeedsPaint();
  }

  bool _rightToLeft = false;
  bool get rightToLeft => _rightToLeft;
  set rightToLeft(bool value) {
    if (value == _rightToLeft) return;
    _rightToLeft = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _CellAt) child.parentData = _CellAt();
  }

  Iterable<(RenderBox, _CellAt)> get _cells sync* {
    var child = firstChild;
    while (child != null) {
      final at = child.parentData! as _CellAt;
      // (A cell said to be somewhere the table does not reach is kept
      // inside it.)
      if (at.column < columns && at.row < rows) yield (child, at);
      child = at.nextSibling;
    }
  }

  static double _sum(List<double> of, int from, int count) {
    var sum = 0.0;
    for (var at = from; at < from + count && at < of.length; at++) {
      sum += of[at];
    }
    return sum;
  }

  /// The least each column can be (its longest word) and the most it
  /// wants (everything on one line).
  (List<double>, List<double>) _wants() {
    final least = List<double>.filled(columns, 0);
    final most = List<double>.filled(columns, 0);
    final wide = <(RenderBox, _CellAt)>[];
    for (final (child, at) in _cells) {
      if (at.across > 1 || !at.ruled) {
        wide.add((child, at));
        continue;
      }
      least[at.column] = math.max(
        least[at.column],
        child.getMinIntrinsicWidth(double.infinity),
      );
      most[at.column] = math.max(
        most[at.column],
        child.getMaxIntrinsicWidth(double.infinity),
      );
    }
    // A cell across several columns widens them, each by as much, where
    // they are not wide enough for it together. Narrower ones first.
    wide.sort((a, b) => a.$2.across.compareTo(b.$2.across));
    for (final (child, at) in wide) {
      final across = math.min(at.across, columns - at.column);
      void widen(List<double> widths, double wanted) {
        final short =
            wanted - (across - 1) * _line - _sum(widths, at.column, across);
        if (short <= 0) return;
        for (var column = at.column; column < at.column + across; column++) {
          widths[column] += short / across;
        }
      }

      widen(least, child.getMinIntrinsicWidth(double.infinity));
      if (at.ruled) widen(most, child.getMaxIntrinsicWidth(double.infinity));
    }
    for (var column = 0; column < columns; column++) {
      most[column] = math.max(most[column], least[column]);
    }
    return (least, most);
  }

  List<double> _widths() {
    final (least, most) = _wants();
    final room = fit - (columns + 1) * _line;
    final wanted = _sum(most, 0, columns);
    if (!room.isFinite || wanted <= room) return most;
    final needed = _sum(least, 0, columns);
    if (needed >= room) return least;
    final share = (room - needed) / (wanted - needed);
    return [
      for (var column = 0; column < columns; column++)
        least[column] + (most[column] - least[column]) * share,
    ];
  }

  Size _layOut(ChildLayouter layOut, {required bool place}) {
    final widths = _widths();
    final heights = List<double>.filled(rows, 0);
    final sizes = <RenderBox, Size>{};
    double wide(_CellAt at) {
      final across = math.min(at.across, columns - at.column);
      return _sum(widths, at.column, across) + (across - 1) * _line;
    }

    for (final (child, at) in _cells) {
      final size = layOut(child, BoxConstraints.tightFor(width: wide(at)));
      sizes[child] = size;
      if (at.down == 1) {
        heights[at.row] = math.max(heights[at.row], size.height);
      }
    }
    // A cell down several rows that is taller than they are together
    // makes the last of them taller.
    for (final (child, at) in _cells) {
      if (at.down == 1) continue;
      final down = math.min(at.down, rows - at.row);
      final short =
          sizes[child]!.height -
          (down - 1) * _line -
          _sum(heights, at.row, down);
      if (short > 0) heights[at.row + down - 1] += short;
    }
    final width = _sum(widths, 0, columns) + (columns + 1) * _line;
    final height = _sum(heights, 0, rows) + (rows + 1) * _line;
    if (place) {
      for (final (child, at) in _cells) {
        final down = math.min(at.down, rows - at.row);
        final across = wide(at);
        final tall = _sum(heights, at.row, down) + (down - 1) * _line;
        final left = _sum(widths, 0, at.column) + (at.column + 1) * _line;
        final top = _sum(heights, 0, at.row) + (at.row + 1) * _line;
        at
          ..room = Rect.fromLTWH(
            rightToLeft ? width - left - across : left,
            top,
            across,
            tall,
          )
          // In the middle of its room, top to bottom, as on a page.
          ..offset = at.room.topLeft.translate(
            0,
            (tall - sizes[child]!.height) / 2,
          );
      }
    }
    return Size(width, height);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _sum(_wants().$1, 0, columns) + (columns + 1) * _line;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _sum(_wants().$2, 0, columns) + (columns + 1) * _line;

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) {
    final widths = _widths();
    final heights = List<double>.filled(rows, 0);
    for (final (child, at) in _cells) {
      final across = math.min(at.across, columns - at.column);
      final tall = child.getMaxIntrinsicHeight(
        _sum(widths, at.column, across) + (across - 1) * _line,
      );
      final last = math.min(at.row + at.down, rows) - 1;
      heights[last] = math.max(heights[last], tall / (last - at.row + 1));
    }
    return _sum(heights, 0, rows) + (rows + 1) * _line;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    _layOut(ChildLayoutHelper.dryLayoutChild, place: false),
  );

  @override
  void performLayout() {
    size = constraints.constrain(
      _layOut(ChildLayoutHelper.layoutChild, place: true),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _line
      ..color = rule;
    for (final (_, at) in _cells) {
      if (!at.ruled) continue;
      final room = at.room.shift(offset);
      if (at.behind case final behind?) {
        context.canvas.drawRect(room, Paint()..color = behind);
      }
      // (The line is round the room, in the gap between it and the next:
      // two cells side by side share one.)
      context.canvas.drawRect(room.inflate(_line / 2), line);
    }
    defaultPaint(context, offset);
  }
}

/// Something the writer said beside the text, folded away under its name.
class _NoteBox extends StatelessWidget {
  const new(this.note, this.set);

  final Note note;
  final _Setting set;

  @override
  Widget build(BuildContext context) => _FoldBox(
    says: Text(switch (note.kind) {
      NoteKind.summary => set.words.readerNoteSummary,
      NoteKind.notes => set.words.readerNoteNotes,
    }),
    ours: true,
    set: set.aside,
    child: InItsLanguage(
      language: set.language,
      child: DefaultTextStyle(
        style: set.aside.body,
        child: _Blocks(note.text, set.aside),
      ),
    ),
  );
}

/// What is under a line of its own until the reader opens it.
class _FoldBox extends StatefulWidget {
  const new({
    required this.says,
    required this.ours,
    required this.set,
    required this.child,
  });

  /// What it is called: on the line that opens it.
  final Widget says;

  /// True where that is the app's own words ("Details", "Author's notes"),
  /// and not its writer's.
  final bool ours;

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
    final line = Semantics(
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
                    style: style.copyWith(fontWeight: FontWeight.w600),
                    child: widget.says,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: set.rule),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // (Around the whole line: it is one thing told, by its name.)
          if (widget.ours) InTheAppsLanguage(child: line) else line,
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
