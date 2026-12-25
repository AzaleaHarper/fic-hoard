import 'package:fic_hoard/presentation/shared/focus_ring.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Goes round the screen that is showing with Tab, as someone on a
/// keyboard does, and says what is wrong with the way round:
///
///   - Tab that does not come round to where it started, or does not
///     move on from somewhere (what was before it is no longer there to
///     go to: a list builds only what is near the screen);
///   - a card that Tab leaves and comes back to. The framework takes the
///     things on a screen in the order they are drawn, line by line: with
///     two cards side by side that is a title, the title beside it, a
///     button of the second card, a button of the first.
///   - a box to type into that shows two signs of the keyboard (its own
///     edge in the theme's colour and the ring inside it), or none.
///
/// Empty when nothing is. It moves the keyboard, and with it what the
/// screen shows: the last thing to ask of a screen. (Asked for with
/// `tester.ensureSemantics()` first: a stop is called by what a screen
/// reader is told of it.)
Future<List<String>> wrongRoundWithTab(
  WidgetTester tester, {
  int atMost = 400,
}) async {
  final wrong = <String>[];
  var names = <String>[];
  var cards = <Element?>[];
  FocusNode? first;
  FocusNode? last;
  var round = false;
  for (var presses = 0; presses < atMost && !round; presses++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final on = FocusManager.instance.primaryFocus;
    final where = on?.context;
    // (On nothing yet: the screen as a whole.)
    if (on == null || where == null || on is FocusScopeNode) continue;
    if (on == first) {
      round = true;
    } else if (on == last) {
      wrong.add('Tab does not move on from "${names.last}"');
      break;
    } else {
      first ??= on;
      last = on;
      names.add(_called(where));
      if (where.findAncestorWidgetOfExactType<EditableText>() != null) {
        // (Its edge has turned to its colour: that takes a moment.)
        await tester.pump(const Duration(milliseconds: 300));
        final signs = _signsOn(tester, where);
        if (signs != 1) {
          wrong.add(
            'the box "${names.last}" shows $signs signs of the keyboard: '
            'one is asked (its own edge in the theme’s colour, or the ring '
            'where it has no edge)',
          );
        }
      }
      Element? card;
      where.visitAncestorElements((above) {
        if (above.widget is! Card) return true;
        card = above;
        return false;
      });
      cards.add(card);
    }
  }
  // (A screen with nothing to stop on has no way round to go wrong.)
  if (!round && wrong.isEmpty && names.isNotEmpty) {
    wrong.add(
      'Tab does not come round to where it started: ${names.length} stops '
      'in $atMost presses',
    );
  }

  // The way round is a ring, and the walk starts wherever the keyboard
  // was: read from where one card ends and another thing begins, so that
  // a card it started inside is not taken for one it came back to.
  final seam = [
    for (var at = 0; at < cards.length; at++)
      if (cards[at] != cards[(at + cards.length - 1) % cards.length]) at,
  ].firstOrNull;
  if (round && seam != null) {
    names = [...names.skip(seam), ...names.take(seam)];
    cards = [...cards.skip(seam), ...cards.take(seam)];
  }
  final left = <Element>{};
  final told = <Element>{};
  for (var at = 1; at < cards.length; at++) {
    final before = cards[at - 1];
    final here = cards[at];
    if (here == before) continue;
    if (before != null) left.add(before);
    if (here == null || !left.contains(here) || !told.add(here)) continue;
    // Where it was last in this card, and what it went to between.
    final was = cards.sublist(0, at).lastIndexOf(here);
    wrong.add(
      'Tab leaves a card and comes back to it: from "${names[was]}" to '
      '"${names[was + 1]}" (not of that card), and later to "${names[at]}" '
      '(of that card again)',
    );
  }

  // What the walk left showing (a tip over the last stop) is put away.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  return wrong;
}

/// How many signs of the keyboard the box at [stop] shows: the ring that
/// the app draws round what the keyboard is on, and the box's own edge
/// drawn in the theme's colour.
int _signsOn(WidgetTester tester, BuildContext stop) {
  final ring = find.byType(FocusRing);
  final ringed =
      ring.evaluate().isNotEmpty &&
      tester.state<FocusRingState>(ring).at != null;
  final colour = Theme.of(stop).colorScheme.primary.toARGB32();
  Element? box;
  stop.visitAncestorElements((above) {
    if (above.widget is! InputDecorator) return true;
    box = above;
    return false;
  });
  final edged =
      box != null &&
      // (What `paints` gives is a matcher, though its type does not say so.)
      ((paints..something((method, arguments) {
                final paint = arguments.whereType<Paint>().firstOrNull;
                return paint != null &&
                    paint.style == PaintingStyle.stroke &&
                    paint.strokeWidth > 0 &&
                    paint.color.toARGB32() == colour;
              }))
              as Matcher)
          .matches(box!.findRenderObject(), <dynamic, dynamic>{});
  return (ringed ? 1 : 0) + (edged ? 1 : 0);
}

/// What a stop of the keyboard is called: by what a screen reader is told
/// of it, or failing that by what kind of thing it is.
String _called(BuildContext stop) {
  for (
    var thing = stop.findRenderObject();
    thing != null;
    thing = thing.parent
  ) {
    final data = thing.debugSemantics?.getSemanticsData();
    if (data == null) continue;
    final name = data.label.isNotEmpty ? data.label : data.tooltip;
    if (name.isNotEmpty) return name.replaceAll('\n', ' / ');
  }
  return '${stop.widget.runtimeType}';
}
