import 'dart:ui' show Locale;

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

/// The languages a screen reader is told the things in [of] are in, [of]
/// among them. `{null}`: none is told of any of them, and all of it is read
/// out as the app's own words are.
Set<Locale?> languagesTold(SemanticsNode of) {
  final all = <Locale?>{};
  void look(SemanticsNode node) {
    all.add(node.getSemanticsData().locale);
    node.visitChildren((child) {
      look(child);
      return true;
    });
  }

  look(of);
  return all;
}

/// Presses [thing] as a screen reader does for whoever uses one: by what it
/// is told can be done with the thing, not by where the thing is drawn.
/// (Something a screen reader is given no way to press cannot be.)
Future<void> pressAsTold(WidgetTester tester, SemanticsNode thing) async {
  final data = thing.getSemanticsData();
  expect(
    data.hasAction(SemanticsAction.tap),
    isTrue,
    reason: 'a screen reader is given no way to press "${data.label}"',
  );
  thing.owner!.performAction(thing.id, SemanticsAction.tap);
  await tester.pumpAndSettle();
}
