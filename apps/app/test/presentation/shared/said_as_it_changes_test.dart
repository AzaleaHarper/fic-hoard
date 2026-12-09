import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/screen_checks.dart';
import '../../helpers/told.dart';

/// Words that are said to a screen reader as they change.
void main() {
  testWidgets('words said as they change are a thing of their own to a '
      'screen reader, told where they are drawn: not the name of what '
      'holds them, with the button over them inside it', (tester) async {
    final handle = tester.ensureSemantics();
    Future<void> show(String count) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          // (A row of a page's list, as in the app: the order to sort in
          // has gone over the count, which has no room beside it.)
          body: ListView(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OutlinedButton(onPressed: () {}, child: const Text('Sort')),
                  SaidAsItChanges(child: Text(count)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await show('4 unhoarded fics');

    final said = tester.getSemantics(find.text('4 unhoarded fics'));
    expect(said.getSemanticsData().label, '4 unhoarded fics');
    expect(said.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    expect(said.hasChildren, isFalse);
    expect(told(tester), ['Sort', '4 unhoarded fics']);
    expect(wrongOnScreen(tester), isEmpty);

    // And it is the same thing when the words change: that is what is
    // said again, and nothing else with it.
    await show('5 unhoarded fics');
    expect(tester.getSemantics(find.text('5 unhoarded fics')).id, said.id);
    handle.dispose();
  });
}
