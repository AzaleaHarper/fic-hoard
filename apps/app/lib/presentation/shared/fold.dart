import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

/// A part of a screen under a line of its own, which opens and closes it:
/// the line, an arrow at its end, and nothing drawn around either.
///
/// The line is written here, the same for every fold: quiet, as a line
/// that says less than what is around it. (Each screen wrote its own, and
/// "Filters" was bold over a grey "Show search tips".)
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
    this.said,
    this.under = 8,
    super.key,
  });

  /// The line that opens and closes it.
  final String title;

  /// What a screen reader is told in place of [title], where the line
  /// alone does not say what it opens (one of many down a list).
  final String? said;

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
      title: Text(
        title,
        semanticsLabel: said,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: HoardColors.of(context).muted),
      ),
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
