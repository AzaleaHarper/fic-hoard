import 'package:material_ui/material_ui.dart';

/// Words that are said to a screen reader as they change: how many fics
/// are showing, how far something has got, what came of what was asked.
///
/// They are a thing of their own to it, told where they are drawn. Left to
/// themselves they are told as the name of whatever holds them, with all
/// else that is only said there: before everything in it, wherever in it
/// they are drawn, and said again together each time one of them changes.
class SaidAsItChanges extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Semantics(container: true, liveRegion: true, child: child);
}
