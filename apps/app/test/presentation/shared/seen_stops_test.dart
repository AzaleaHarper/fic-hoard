import 'dart:async';

import 'package:fic_hoard/presentation/shared/focus_kept.dart';
import 'package:fic_hoard/presentation/shared/seen_stops.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// What the framework lays under words that can be selected, as it builds
/// it in a browser on a computer: a view of the platform's own, of
/// [kind], which the framework makes a stop of the keyboard.
class _UnderWords extends StatelessWidget {
  const new({this.kind = 'Browser__WebContextMenuViewType__'});

  final String kind;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    height: 60,
    child: PlatformViewLink(
      viewType: kind,
      surfaceFactory: (context, controller) => const SizedBox.expand(),
      onCreatePlatformView: (made) {
        scheduleMicrotask(() => made.onPlatformViewCreated(made.id));
        return _View(made.id);
      },
    ),
  );
}

class _View extends PlatformViewController {
  new(this.viewId);

  @override
  final int viewId;

  @override
  Future<void> dispatchPointerEvent(PointerEvent event) async {}

  @override
  Future<void> clearFocus() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  /// A screen with a button, what lies under its words, and a button:
  /// with the app's order of stops, or ([seen] false) the framework's.
  Future<void> show(
    WidgetTester tester, {
    bool seen = true,
    Widget under = const _UnderWords(),
  }) async {
    final screen = Column(
      children: [
        TextButton(onPressed: () {}, child: const Text('One')),
        under,
        TextButton(onPressed: () {}, child: const Text('Two')),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: seen ? SeenStops(child: screen) : screen),
      ),
    );
    await tester.pump();
  }

  /// What the keyboard is on: a button's words, or "nothing to see".
  String on(WidgetTester tester) {
    final stop = tester.binding.focusManager.primaryFocus!;
    if (SeenStops.isUnseen(stop)) return 'nothing to see';
    final words = find.descendant(
      of: find.byWidget(stop.context!.widget),
      matching: find.byType(Text),
    );
    return words.evaluate().isEmpty
        ? '$stop'
        : tester.widget<Text>(words.first).data!;
  }

  Future<String> key(WidgetTester tester, {bool back = false}) async {
    if (back) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    if (back) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    return on(tester);
  }

  testWidgets('left to the framework, Tab stops on what it lays under '
      'words that can be selected: on nothing to see', (tester) async {
    await show(tester, seen: false);

    expect(await key(tester), 'One');
    expect(await key(tester), 'nothing to see');
    expect(await key(tester), 'Two');
    expect(await key(tester, back: true), 'nothing to see');
  });

  testWidgets('Tab and Shift+Tab pass it over, all the way round', (
    tester,
  ) async {
    await show(tester);

    expect(await key(tester), 'One');
    expect(await key(tester), 'Two');
    expect(await key(tester), 'One');
    expect(await key(tester, back: true), 'Two');
    expect(await key(tester, back: true), 'One');
  });

  testWidgets('with the keyboard there after all (a right click puts it '
      'there), Tab goes on from where it is', (tester) async {
    await show(tester);
    Focus.of(tester.element(find.byType(SizedBox).last)).requestFocus();
    await tester.pump();
    expect(on(tester), 'nothing to see');

    expect(await key(tester), 'Two');

    Focus.of(tester.element(find.byType(SizedBox).last)).requestFocus();
    await tester.pump();
    expect(await key(tester, back: true), 'One');
  });

  testWidgets('a view of another kind is a stop as before', (tester) async {
    await show(tester, under: const _UnderWords(kind: 'a film'));

    expect(await key(tester), 'One');
    expect(await key(tester), isNot(anyOf('One', 'Two')));
    expect(await key(tester), 'Two');
  });

  testWidgets('when what had the keyboard goes from the screen, the '
      'keyboard goes to the nearest thing that can be seen: never to '
      'what lies under the words', (tester) async {
    var gone = false;
    late StateSetter change;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FocusKept(
            child: SeenStops(
              child: StatefulBuilder(
                builder: (context, setState) {
                  change = setState;
                  return Column(
                    children: [
                      const _UnderWords(),
                      if (!gone)
                        TextButton(
                          onPressed: () {},
                          child: const Text('Not for me'),
                        ),
                      const SizedBox(height: 200),
                      TextButton(onPressed: () {}, child: const Text('Next')),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(await key(tester), 'Not for me');

    change(() => gone = true);
    await tester.pump();
    await tester.pump();

    expect(on(tester), 'Next');
  });
}
