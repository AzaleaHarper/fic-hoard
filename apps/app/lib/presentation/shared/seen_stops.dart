import 'package:flutter/widgets.dart';

/// Keeps Tab to what can be seen.
///
/// In a browser on a computer the framework lays an element of the page
/// under words that can be selected, so that a right click on them brings
/// up the browser's own menu (copy, search for it). It makes that element
/// a stop of the keyboard: on every screen Tab came, once on its way
/// round, to nothing. A ring was drawn round the whole of the screen's
/// main part, and a screen reader was given something with no name.
///
/// Here Tab and Shift+Tab pass it over. A right click still goes to it,
/// which is what it is for, and Tab goes on from there.
///
/// Around a part of a screen (a card of a list), it is also what keeps
/// that part's stops together: Tab goes through them all, in this same
/// order, before it goes on to what is beside the part or under it.
class SeenStops extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  static final _order = _SeenStops();

  /// Whether [stop] is that element: nothing to see, and nothing to do
  /// with a keyboard.
  static bool isUnseen(FocusNode stop) =>
      stop.context
          ?.findAncestorWidgetOfExactType<PlatformViewLink>()
          ?.viewType ==
      _underWords;

  @override
  Widget build(BuildContext context) =>
      FocusTraversalGroup(policy: _order, child: child);
}

/// The framework's own name for what it lays under words that can be
/// selected. (Private there. Were it to change, the browser test that goes
/// round every screen with Tab would find the stop again.)
const _underWords = 'Browser__WebContextMenuViewType__';

/// The order the framework goes in, without what cannot be seen.
class _SeenStops extends ReadingOrderTraversalPolicy {
  @override
  Iterable<FocusNode> sortDescendants(
    Iterable<FocusNode> descendants,
    FocusNode currentNode,
  ) => super.sortDescendants(
    // (Where the keyboard is stays in the order: it is gone on from there.)
    descendants.where(
      (stop) => stop == currentNode || !SeenStops.isUnseen(stop),
    ),
    currentNode,
  );
}
