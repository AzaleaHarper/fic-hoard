import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:material_ui/material_ui.dart';

/// A part of a screen under a line of its own, which opens and closes it:
/// the line, an arrow at its end, and nothing drawn around either.
///
/// What is in it is told to a screen reader piece by piece, after that
/// line. Left to itself, what is only said in a fold is told as the name
/// of the fold's place in the page: before the line that opens it, and
/// all in one breath, whatever boxes and buttons stand between the words.
/// And a lone box to type into becomes that place: a box named by every
/// word in the fold, as large as the fold, with the fold's buttons in it.
class Fold extends StatelessWidget {
  const new({
    required this.title,
    required this.open,
    required this.onChanged,
    required this.children,
    this.under = 8,
    super.key,
  });

  /// The line that opens and closes it.
  final Widget title;

  /// Whether it is open when it is first shown. (To have it follow
  /// something afterwards, give it a key that changes with that.)
  final bool open;

  /// Told when it was opened (true) or closed.
  final ValueChanged<bool> onChanged;

  final List<Widget> children;

  /// The room under what is in it.
  final double under;

  @override
  Widget build(BuildContext context) => InPieces(
    child: ExpansionTile(
      initiallyExpanded: open,
      onExpansionChanged: onChanged,
      title: title,
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.only(bottom: under),
      shape: const Border(),
      collapsedShape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      expandedAlignment: Alignment.topLeft,
      children: children,
    ),
  );
}
