import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Something to press, drawn as a small chip: one of the reader's fandoms
/// on Browse.
///
/// To a screen reader it is a button, by this widget's word and not by the
/// chip's. The framework tells every chip as something chosen or not, and
/// to a browser as a tick box, ticked or not: one that is only ever
/// pressed was a tick box that is never ticked. So what the chip says of
/// itself is left out, and what went with it is said here: its name, that
/// it can be pressed, and whether the keyboard is on it.
class ChipButton extends StatefulWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.says,
    super.key,
  });

  /// The words drawn on it.
  final String label;

  /// What a screen reader calls it, when that is more than [label].
  final String? says;

  final VoidCallback onPressed;

  @override
  State<ChipButton> createState() => _ChipButtonState();
}

class _ChipButtonState extends State<ChipButton> {
  /// Where the keyboard is when it is on the chip: the chip's own, held
  /// here to be told of.
  final _keyboard = FocusNode(debugLabel: 'ChipButton');

  @override
  void initState() {
    super.initState();
    _keyboard.addListener(_keyboardMoved);
  }

  @override
  void dispose() {
    _keyboard
      ..removeListener(_keyboardMoved)
      ..dispose();
    super.dispose();
  }

  void _keyboardMoved() => setState(() {});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: true,
    label: widget.says ?? widget.label,
    focusable: true,
    focused: _keyboard.hasPrimaryFocus,
    // (As the framework has it for anything the keyboard can be on.)
    onFocus: defaultTargetPlatform == TargetPlatform.iOS
        ? null
        : _keyboard.requestFocus,
    // (And as it has a press that comes from a screen reader: heard.)
    onTap: () {
      unawaited(Feedback.forTap(context));
      widget.onPressed();
    },
    excludeSemantics: true,
    child: ActionChip(
      focusNode: _keyboard,
      label: Text(widget.label),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onPressed: widget.onPressed,
    ),
  );
}
