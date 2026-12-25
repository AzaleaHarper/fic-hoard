import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Whether [event] opens the link that the keyboard is on: Enter, or the
/// middle of a remote's or a pad's arrows.
bool opensLink(KeyEvent event) =>
    event is KeyDownEvent &&
    (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.select ||
        event.logicalKey == LogicalKeyboardKey.gameButtonA);

/// Makes each link in a run of lines a stop for the keyboard. A link there
/// is a piece of the text and no widget: a finger presses it where it is
/// drawn, and Tab passed it by. (Nothing here is told to a screen reader,
/// which has the links from the text itself and goes through them its own
/// way; the framework has no way to tell it that a piece of a text has the
/// keyboard.)
class LinkStops extends StatefulWidget {
  const new({required this.links, required this.child, super.key});

  /// What hears a press on each link, in the order they are read: the
  /// pieces of the text that have it are that link's words.
  final List<TapGestureRecognizer> links;

  /// The lines: a [Text], and nothing round it.
  final Widget child;

  @override
  State<LinkStops> createState() => _LinkStopsState();
}

class _LinkStopsState extends State<LinkStops> {
  final _stops = <LinkStop>[];

  // As many stops as there are links. (One the keyboard is on stays the
  // same one when the lines are drawn again.)
  void _fit() {
    while (_stops.length > widget.links.length) {
      _stops.removeLast().dispose();
    }
    while (_stops.length < widget.links.length) {
      final at = _stops.length;
      final stop = LinkStop(() => _placeOf(at));
      stop.addListener(() {
        if (stop.hasPrimaryFocus) _show(at);
      });
      _stops.add(stop);
    }
  }

  @override
  void initState() {
    super.initState();
    _fit();
  }

  @override
  void didUpdateWidget(LinkStops old) {
    super.didUpdateWidget(old);
    _fit();
  }

  @override
  void dispose() {
    for (final stop in _stops) {
      stop.dispose();
    }
    super.dispose();
  }

  RenderParagraph? get _lines {
    RenderParagraph? found;
    void look(RenderObject thing) {
      if (found != null) return;
      if (thing is RenderParagraph) {
        found = thing;
      } else {
        thing.visitChildren(look);
      }
    }

    if (context.findRenderObject() case final box?) look(box);
    return found;
  }

  /// Where the words of link [at] are in their lines: where they start,
  /// when they go on over the end of a line.
  Rect? _placeOf(int at) {
    final lines = _lines;
    if (lines == null || !lines.attached || !lines.hasSize) return null;
    final link = widget.links[at];
    var offset = 0;
    int? from;
    var to = 0;
    lines.text.visitChildren((piece) {
      // (Something set in the line takes the place of one letter.)
      final long = piece is TextSpan ? piece.text?.length ?? 0 : 1;
      if (piece is TextSpan && identical(piece.recognizer, link)) {
        from ??= offset;
        to = offset + long;
      }
      offset += long;
      return true;
    });
    final start = from;
    if (start == null) return null;
    final boxes = [
      for (final box in lines.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: to),
      ))
        box.toRect(),
    ];
    if (boxes.isEmpty) return null;
    final first = boxes.first;
    return boxes
        .takeWhile((box) => box.top < first.bottom && box.bottom > first.top)
        .reduce((one, other) => one.expandToInclude(other));
  }

  // The keyboard has come to it: brought into sight, where the lines are
  // more than a screen of them.
  void _show(int at) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || at >= widget.links.length) return;
      final place = _placeOf(at);
      if (place != null) _lines?.showOnScreen(rect: place.inflate(24));
    });
  }

  @override
  Widget build(BuildContext context) {
    var child = widget.child;
    for (final (at, stop) in _stops.indexed) {
      child = Focus(
        focusNode: stop,
        includeSemantics: false,
        onKeyEvent: (_, event) {
          // (Heard by the stops round this one too, which are other links.)
          if (!stop.hasPrimaryFocus || !opensLink(event)) {
            return KeyEventResult.ignored;
          }
          widget.links[at].onTap?.call();
          return KeyEventResult.handled;
        },
        child: child,
      );
    }
    return child;
  }
}

/// A stop that is where the words of its link are, and not all the lines
/// they are in: Tab goes through them as they are read, and the ring is
/// round them.
class LinkStop extends FocusNode {
  new(this._place) : super(debugLabel: 'a link in the chapter');

  final Rect? Function() _place;

  @override
  Rect get rect {
    final place = _place();
    final lines = context?.findRenderObject();
    if (place == null || lines is! RenderBox) return super.rect;
    return MatrixUtils.transformRect(lines.getTransformTo(null), place);
  }
}
