import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// What comes up over a button pointed at comes up for the keyboard too:
/// a button with only a picture on it says what it is for to someone who
/// reaches it with Tab, for as long as the keyboard is on it. Escape takes
/// the words away and leaves the keyboard where it is (the tooltip's own
/// doing, however it was put up).
///
/// Only for someone using a keyboard: a finger on glass has the long
/// press, and has not asked for words by pressing a button. And only on
/// what the reader walked to, with Tab or an arrow. Where the app put the
/// keyboard (in a menu a key brought, on the first button of a question)
/// nothing comes up: while words are up Escape only takes them away, and
/// there Escape is wanted for putting the menu or the question away.
///
/// One at a time, and never one brought back while it is on its way out:
/// what was up is gone before anything comes up. Changed over any sooner,
/// the browser's page has the two in another order for a moment, and to
/// put them in it the framework's engine now and then moves the whole
/// screen instead of the words. A browser takes the keyboard from
/// whatever is moved: someone who went back to the button they had just
/// left was then on nothing.
///
/// One listener here, as the ring round what the keyboard is on is one,
/// and not the tooltips' own `showOnFocus`. With that, every tooltip puts
/// a stop of its own for the keyboard above what it is on, and Flutter
/// 3.50.1 then throws while it works out what a screen reader is told,
/// when a fic's card is drawn again after something was chosen in a list
/// on it.
class FocusTip extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<FocusTip> createState() => _FocusTipState();
}

class _FocusTipState extends State<FocusTip> {
  /// The tooltip that is up for the keyboard, or comes up once the one
  /// before it has gone; null while none does.
  TooltipState? _up;
  bool _looking = false;
  bool _waiting = false;

  /// True from a key that walks until where it took the keyboard has been
  /// looked at.
  bool _walked = false;

  static final Set<LogicalKeyboardKey> _walks = {
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  };

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
    FocusManager.instance
      ..addListener(_moved)
      ..addHighlightModeListener(_handed);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    FocusManager.instance
      ..removeListener(_moved)
      ..removeHighlightModeListener(_handed);
    super.dispose();
  }

  // Only watched: every key goes on to what it is for.
  bool _key(KeyEvent event) {
    if (event is! KeyUpEvent) _walked = _walks.contains(event.logicalKey);
    return false;
  }

  // From the keyboard to a finger or back: the words are for the keyboard.
  void _handed(FocusHighlightMode _) => _moved();

  // Looked at once the frame is drawn: what the keyboard is on now has
  // its place by then, and a tooltip is put up beside that.
  void _moved() {
    if (_looking) return;
    _looking = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _looking = false;
        if (mounted) _say();
      })
      ..ensureVisualUpdate();
  }

  void _say() {
    final manager = FocusManager.instance;
    final on = manager.primaryFocus;
    final walked = _walked;
    _walked = false;
    final tip =
        !walked ||
            on == null ||
            on is FocusScopeNode ||
            manager.highlightMode != FocusHighlightMode.traditional
        ? null
        : on.context?.findAncestorStateOfType<TooltipState>();
    if (identical(tip, _up)) return;
    if (_up != null) Tooltip.dismissAllToolTips();
    _up = tip;
    if (!_waiting) _putUp();
  }

  // (Asked to go, a tooltip says so for as long as any of it is there.)
  void _putUp() {
    final tip = _up;
    if (tip == null) return;
    if (Tooltip.dismissAllToolTips()) {
      _waiting = true;
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          _waiting = false;
          if (mounted) _putUp();
        })
        ..ensureVisualUpdate();
      return;
    }
    // (False from a tooltip with nothing to say, or one told not to show.)
    if (!tip.mounted || !tip.ensureTooltipVisible()) _up = null;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
