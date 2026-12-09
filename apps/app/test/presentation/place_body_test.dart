// The list a place shows (`PlaceBody`) knows each row by a name of its
// own, not by where it is: a row still there after a change goes on as it
// was, and a row put where another was is not taken for that one.

import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

void main() {
  Future<void> show(WidgetTester tester, List<Widget> rows) async {
    useDevice('phone');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          // (As the app has it: what a place says can be chosen and copied.)
          body: SelectionArea(child: PlaceBody(children: rows)),
        ),
      ),
    );
  }

  testWidgets('a row still there when one is added above it goes on as it '
      'was: what is being typed in it, and the keys', (tester) async {
    List<Widget> rows(List<String> names) => [
      const Text('Notes'),
      for (final name in names)
        Padding(
          key: ValueKey(name),
          padding: const EdgeInsets.all(8),
          child: TextField(decoration: InputDecoration(labelText: name)),
        ),
    ];
    await show(tester, rows(['first', 'second']));
    final box = find.widgetWithText(TextField, 'second');
    await tester.enterText(box, 'half a thought');
    expect(tester.testTextInput.hasAnyClients, isTrue);

    await show(tester, rows(['new', 'first', 'second']));
    await tester.pump();

    expect(
      find.descendant(of: box, matching: find.text('half a thought')),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(box).focusNode ??
          Focus.of(tester.element(find.text('half a thought'))),
      isA<FocusNode>().having((node) => node.hasFocus, 'has the keys', isTrue),
    );
    expect(tester.testTextInput.hasAnyClients, isTrue);
  });

  testWidgets('a row put where a button was just pressed is not taken for '
      'that button: far off the screen, it is not kept in being', (
    tester,
  ) async {
    // (A screen that says something did not work, and is then all there:
    // the button pressed is still showing that it was when another row
    // has its place.)
    await show(tester, [
      const Text('Could not load.'),
      const Text('Nothing is lost.'),
      const Text('Check your connection.'),
      OutlinedButton(onPressed: () {}, child: const Text('Try again')),
    ]);
    await tester.tap(find.text('Try again'));
    await tester.pump(const Duration(milliseconds: 50));

    await show(tester, [
      for (final part in ['one', 'two', 'three'])
        SizedBox(height: 700, child: Text('Part $part')),
      const Column(children: [Text('Far down'), Text('Further down')]),
    ]);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Part one'), findsOneWidget);
    expect(find.text('Far down', skipOffstage: false), findsNothing);
  });

  testWidgets('rows with no name of their own are each known for what '
      'they are and which of those: two of a kind are two rows', (
    tester,
  ) async {
    await show(tester, const [
      Text('one'),
      Text('two'),
      // (The same name twice is not one row twice.)
      Text('three', key: ValueKey('same')),
      Text('four', key: ValueKey('same')),
    ]);

    for (final words in ['one', 'two', 'three', 'four']) {
      expect(find.text(words), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
