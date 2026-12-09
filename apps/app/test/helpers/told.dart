import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a screen reader is told, thing by thing in the order it goes
/// through them: each thing's name (what it says, or what it is called
/// when pointed at), with "(box)" after a box to type into. Of all that is
/// on the screen, or of what is inside [of]. (Asked for with
/// `tester.ensureSemantics()` first.)
List<String> told(WidgetTester tester, {SemanticsNode? of}) {
  final all = <String>[];
  void look(SemanticsNode node) {
    final data = node.getSemanticsData();
    if (data.flagsCollection.isHidden) return;
    final name = [
      data.label,
      data.tooltip,
    ].where((part) => part.isNotEmpty).join(' / ').replaceAll('\n', ' / ');
    if (name.isNotEmpty && node != of) {
      all.add(data.flagsCollection.isTextField ? '$name (box)' : name);
    }
    if (node.mergeAllDescendantsIntoThisNode) return;
    node
        .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)
        .forEach(look);
  }

  if (of != null) {
    look(of);
  } else {
    for (final view in tester.binding.renderViews) {
      look(view.owner!.semanticsOwner!.rootSemanticsNode!);
    }
  }
  return all;
}
