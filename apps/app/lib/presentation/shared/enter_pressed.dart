import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Enter, pressed on a keyboard in the text box below, taken as a key of
/// its own: [onEnter] is asked, and says whether it used the press.
///
/// For a box that may still have the keys once Enter is done with: one
/// that takes something offered and goes on, or one that says what is
/// missing and stays. Left to the box, Enter is the keyboard saying that
/// the typing is done, and the box's tie to the keyboard is made again
/// while it has the keys. In a browser that leaves the keys nowhere: the
/// box is drawn as having them, and takes no typing until it is pressed
/// again. (Flutter 3.50.1, with what a screen reader is told turned on, as
/// it always is here: its engine lets go of the box a moment late, after
/// the box was taken up again.) A press used here never becomes that.
///
/// The key of a keyboard on glass is no key pressed: it stays the box's
/// own `onSubmitted`.
class EnterPressed extends StatefulWidget {
  const new({required this.onEnter, required this.child, super.key});

  /// Asked when Enter goes down: true when the press was used.
  final bool Function() onEnter;

  final Widget child;

  @override
  State<EnterPressed> createState() => _EnterPressedState();
}

class _EnterPressedState extends State<EnterPressed> {
  // True while an Enter that was used is still held down: what a held key
  // repeats is the same press, and is nobody else's either.
  bool _used = false;

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (event is KeyUpEvent) {
      _used = false;
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) _used = widget.onEnter();
    return _used ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: _key,
    child: widget.child,
  );
}
