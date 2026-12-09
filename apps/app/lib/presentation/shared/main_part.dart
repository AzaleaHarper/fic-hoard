import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// The screen itself, as a screen reader's "main": the one part of the page
/// to jump to, past whatever is around it. Each thing in it stays a thing
/// of its own.
class MainPart extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    role: SemanticsRole.main,
    container: true,
    explicitChildNodes: true,
    child: child,
  );
}
