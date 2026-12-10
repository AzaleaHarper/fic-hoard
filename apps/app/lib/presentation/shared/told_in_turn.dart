import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// A part of something, told to a screen reader at its [turn] among the
/// parts next to it (the lowest first), wherever each of them is drawn.
///
/// Left to itself the framework tells things by where they lie: column by
/// column from the left, and down each. Of a fic's card that was its
/// squares, what is new on it and a button at its far edge, and only then
/// the title that says which fic all of it is about. Someone who goes
/// from title to title heard each fic's squares with the fic before.
///
/// What is inside is told piece by piece, as it would be without this.
/// The parts that are given a turn lie next to one another, with nothing
/// between them that has none: only what follows on one another is put in
/// order.
class ToldInTurn extends StatelessWidget {
  const new(this.turn, {required this.child, super.key});

  /// Its place among the parts next to it: the lowest is told first.
  final int turn;

  final Widget child;

  /// The same, for what tells itself as one thing already: what its
  /// `Semantics` is given to sort it by.
  static SemanticsSortKey at(int turn) => OrdinalSortKey(turn.toDouble());

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    sortKey: at(turn),
    child: child,
  );
}
