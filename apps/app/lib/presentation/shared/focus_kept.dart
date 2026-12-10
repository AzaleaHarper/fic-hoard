import 'package:fic_hoard/presentation/shared/seen_stops.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the keyboard where it was when what it was on goes from the
/// screen: a card that leaves its shelf, one marked seen or not wanted, a
/// button that gives way to "Loading more…". Left to itself the keyboard
/// falls to the screen as a whole, and the next Tab starts again from the
/// top. Here it goes to whatever can have it nearest to where that was:
/// as a rule the next card, moved up into its place.
///
/// Only for someone using a keyboard. Not where the keyboard was let go of
/// on purpose (a box put away once something was chosen in it): only
/// where what it was on is gone.
class FocusKept extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<FocusKept> createState() => _FocusKeptState();
}

class _FocusKeptState extends State<FocusKept> {
  /// Where the keyboard last was in each scope (a screen, a dialog), and
  /// on what: as it was in the last frame drawn.
  final _last = Expando<({FocusNode on, Rect at})>();

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_moved);
    SchedulerBinding.instance.addPersistentFrameCallback(_drawn);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_moved);
    super.dispose();
  }

  // After every frame: where what has the keyboard is now (lists scroll).
  void _drawn(Duration _) {
    if (!mounted) return;
    final on = FocusManager.instance.primaryFocus;
    if (on == null || on is FocusScopeNode || on.context == null) return;
    final scope = on.nearestScope;
    final box = on.context!.findRenderObject();
    if (scope == null || box is! RenderBox || !box.attached || !box.hasSize) {
      return;
    }
    _last[scope] = (on: on, at: on.rect);
  }

  void _moved() {
    final scope = FocusManager.instance.primaryFocus;
    if (scope is! FocusScopeNode) return;
    final was = _last[scope];
    // (Still there: let go of on purpose.)
    if (was == null || was.on.parent != null) return;
    _last[scope] = null;
    if (FocusManager.instance.highlightMode != FocusHighlightMode.traditional) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || FocusManager.instance.primaryFocus != scope) return;
      _nearest(scope, was.at)?.requestFocus();
    });
  }

  /// What can have the keyboard in [scope] nearest to [at].
  static FocusNode? _nearest(FocusScopeNode scope, Rect at) {
    FocusNode? best;
    var bestBy = double.infinity;
    for (final node in scope.traversalDescendants) {
      if (node is FocusScopeNode || !node.canRequestFocus) continue;
      // (Not what lies under the words of a screen in a browser: it is as
      // large as the screen's main part, and so near to everything.)
      if (SeenStops.isUnseen(node)) continue;
      final box = node.context?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final by = (node.rect.topLeft - at.topLeft).distance;
      if (by < bestBy) {
        best = node;
        bestBy = by;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
