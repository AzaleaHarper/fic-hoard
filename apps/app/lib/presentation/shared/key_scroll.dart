import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A keyboard's keys move the screen the reader is looking at, as they do
/// a page in a browser: Page Up and Page Down, Space and Shift+Space, Home
/// and End; the arrows too, where the app is a web page, and in a chapter.
///
/// Left to itself, Flutter moves with those keys only a list that holds
/// whatever has the keyboard's attention, which on a screen just opened
/// is nothing: the keys would do nothing at all. So each screen says
/// which of its parts is the one that scrolls ([ScrollsWithKeys]), and
/// that part is moved whenever the keys are not something else's (a field
/// being typed in, a button Space presses, a list of its own).
class KeyScroll extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<KeyScroll> createState() => _KeyScrollState();
}

class _KeyScrollState extends State<KeyScroll> {
  final _screens = _Screens();

  static const _up = ScrollIntent(direction: AxisDirection.up);
  static const _down = ScrollIntent(direction: AxisDirection.down);
  static const _pageUp = ScrollIntent(
    direction: AxisDirection.up,
    type: ScrollIncrementType.page,
  );
  static const _pageDown = ScrollIntent(
    direction: AxisDirection.down,
    type: ScrollIncrementType.page,
  );

  @override
  Widget build(BuildContext context) => _KeyScrollScope(
    screens: _screens,
    child: Shortcuts(
      shortcuts: const {
        // Space presses the button that has the keyboard's attention,
        // where one has.
        SingleActivator(LogicalKeyboardKey.space): PrioritizedIntents(
          orderedIntents: [ActivateIntent(), _Unclaimed(_pageDown)],
        ),
        SingleActivator(
          LogicalKeyboardKey.space,
          shift: true,
        ): PrioritizedIntents(
          orderedIntents: [ActivateIntent(), _Unclaimed(_pageUp)],
        ),
        SingleActivator(LogicalKeyboardKey.home): _ToEdge(top: true),
        SingleActivator(LogicalKeyboardKey.end): _ToEdge(top: false),
        // In a browser the arrows scroll the page. On a phone they are a
        // remote's or a game pad's way from one button to the next; in a
        // chapter, where there is the text and nothing else, they move
        // the text.
        SingleActivator(LogicalKeyboardKey.arrowUp): _Unclaimed(
          _up,
          whereArrowsScroll: true,
        ),
        SingleActivator(LogicalKeyboardKey.arrowDown): _Unclaimed(
          _down,
          whereArrowsScroll: true,
        ),
      },
      child: Actions(
        actions: {
          ScrollIntent: _ScreenScrollAction(_screens),
          _Unclaimed: _UnclaimedAction(_screens),
          _ToEdge: _ToEdgeAction(_screens),
        },
        child: widget.child,
      ),
    ),
  );
}

/// Says that [controller]'s list is the part of this screen that the
/// keyboard's keys scroll. With [arrows], the arrow keys do too, wherever
/// the app runs, while the keyboard's attention is on nothing to press
/// (on nothing at all, or on [text]: words that can be chosen).
class ScrollsWithKeys extends StatefulWidget {
  const new({
    required this.controller,
    required this.child,
    this.arrows = false,
    this.text,
    super.key,
  });

  final ScrollController controller;
  final bool arrows;
  final FocusNode? text;
  final Widget child;

  @override
  State<ScrollsWithKeys> createState() => _ScrollsWithKeysState();
}

class _ScrollsWithKeysState extends State<ScrollsWithKeys> {
  _Screens? _screens;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final screens = context
        .dependOnInheritedWidgetOfExactType<_KeyScrollScope>()
        ?.screens;
    if (identical(screens, _screens)) return;
    _screens?.all.remove(this);
    _screens = screens?..all.add(this);
  }

  @override
  void dispose() {
    _screens?.all.remove(this);
    super.dispose();
  }

  /// True while this is the screen the reader is looking at: not a place
  /// that is not the open one, and not under another screen.
  bool get _showing =>
      mounted &&
      TickerMode.valuesOf(context).enabled &&
      (ModalRoute.of(context)?.isCurrent ?? true) &&
      widget.controller.hasClients;

  ScrollableState? get _list {
    final controller = widget.controller;
    if (controller.positions.length != 1) return null;
    final inside = controller.position.context.notificationContext;
    return inside == null ? null : Scrollable.maybeOf(inside);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A screen whose one scrolling part has no other use for a controller
/// of its own: [builder] is handed one, and the keys scroll what it is
/// given to.
class KeyScrolled extends StatefulWidget {
  const new({required this.builder, super.key});

  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  @override
  State<KeyScrolled> createState() => _KeyScrolledState();
}

class _KeyScrolledState extends State<KeyScrolled> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollsWithKeys(
    controller: _scroll,
    child: Builder(builder: (context) => widget.builder(context, _scroll)),
  );
}

class _Screens {
  final all = <_ScrollsWithKeysState>[];

  /// The screen being looked at: the one opened last, of those showing.
  _ScrollsWithKeysState? get showing {
    for (final screen in all.reversed) {
      if (screen._showing) return screen;
    }
    return null;
  }
}

class _KeyScrollScope extends InheritedWidget {
  const new({required this.screens, required super.child});

  final _Screens screens;

  @override
  bool updateShouldNotify(_KeyScrollScope old) => screens != old.screens;
}

/// The list a key that scrolls up and down is for, seen from [from],
/// where the keyboard's attention is: a list around it that scrolls that
/// way, else the screen's own.
ScrollableState? _listFor(BuildContext from, _Screens screens) {
  var around = Scrollable.maybeOf(from);
  while (around != null) {
    if (axisDirectionToAxis(around.axisDirection) == Axis.vertical) {
      return around;
    }
    around = Scrollable.maybeOf(around.context);
  }
  return screens.showing?._list;
}

/// True while something is being typed into: every key is its own.
bool typingNow() {
  final at = FocusManager.instance.primaryFocus?.context;
  if (at == null) return false;
  return at.widget is EditableText ||
      at.findAncestorWidgetOfExactType<EditableText>() != null;
}

class _ScreenScrollAction extends ScrollAction {
  new(this._screens);

  final _Screens _screens;

  @override
  bool isEnabled(ScrollIntent intent, [BuildContext? context]) =>
      context != null && _listFor(context, _screens) != null;

  @override
  void invoke(ScrollIntent intent, [BuildContext? context]) {
    final inside = _listFor(
      context!,
      _screens,
    )?.position.context.notificationContext;
    if (inside != null) super.invoke(intent, inside);
  }
}

/// A key that scrolls only when it is nobody else's.
class _Unclaimed extends Intent {
  const new(this.scroll, {this.whereArrowsScroll = false});

  final ScrollIntent scroll;

  /// Only on a screen whose list the arrows scroll.
  final bool whereArrowsScroll;
}

class _UnclaimedAction extends ContextAction<_Unclaimed> {
  new(this._screens);

  final _Screens _screens;
  late final _scroll = _ScreenScrollAction(_screens);

  @override
  bool isEnabled(_Unclaimed intent, [BuildContext? context]) {
    if (context == null || typingNow()) return false;
    final screen = _screens.showing;
    if (screen == null) return false;
    // In a browser the arrows scroll the page, whatever on it has the
    // keyboard's attention. (Left to the framework they are taken, and
    // nothing done with them, by any text that can be chosen.)
    if (intent.whereArrowsScroll && !kIsWeb) {
      if (!screen.widget.arrows) return false;
      // With something to press chosen, the arrows go on from it to the
      // next thing to press.
      final focus = FocusManager.instance.primaryFocus;
      final onNothing =
          focus == null ||
          focus is FocusScopeNode ||
          focus == screen.widget.text;
      if (!onNothing) return false;
    }
    return screen._list != null;
  }

  @override
  void invoke(_Unclaimed intent, [BuildContext? context]) {
    final inside =
        _screens.showing?._list?.position.context.notificationContext;
    if (inside != null) _scroll.invoke(intent.scroll, inside);
  }
}

/// To the top of the screen, or to its end.
class _ToEdge extends Intent {
  const new({required this.top});

  final bool top;
}

class _ToEdgeAction extends ContextAction<_ToEdge> {
  new(this._screens);

  final _Screens _screens;

  @override
  bool isEnabled(_ToEdge intent, [BuildContext? context]) =>
      context != null && !typingNow() && _screens.showing?._list != null;

  @override
  void invoke(_ToEdge intent, [BuildContext? context]) {
    final position = _screens.showing?._list?.position;
    if (position == null || !position.hasPixels) return;
    if (intent.top) return position.jumpTo(position.minScrollExtent);
    _toEnd(position, 0);
  }

  /// A long list does not know its length until it has been walked: its
  /// end is gone to again while it turns out to be further on.
  void _toEnd(ScrollPosition position, int tries) {
    position.jumpTo(position.maxScrollExtent);
    if (tries >= 20) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!position.hasPixels || !position.hasContentDimensions) return;
      if (position.pixels < position.maxScrollExtent) {
        _toEnd(position, tries + 1);
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }
}
