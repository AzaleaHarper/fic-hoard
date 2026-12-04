// Browse's filters, as the reader uses them: folded under the search box,
// saying how many are chosen; what is ticked is written in the filter
// string, and what is typed there ticks the form; the fandom box offers
// the reader's own fandoms, then any as it is typed into; a fandom chosen
// brings its characters and pairings, offered as they are typed, most
// fics first; "Clear filters" takes everything away.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

Map<String, dynamic> _owl(
  String id,
  String title, {
  String rating = 'Teen And Up Audiences',
  List<String> characters = const ['Luz Noceda'],
  List<String> relationships = const [],
  List<String> tags = const [],
  bool complete = false,
  int words = 20000,
}) => {
  ...fic(
    id: id,
    title: title,
    fandoms: ['The Owl House (Cartoon)'],
    relationships: relationships,
    tags: tags,
    complete: complete,
    words: words,
  ),
  'rating': rating,
  'characters': characters,
};

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
    [
      _owl(
        '801',
        'Moth to a Flame',
        characters: ['Luz Noceda', 'Amity Blight'],
        relationships: ['Amity Blight/Luz Noceda'],
        tags: ['Romance', 'Slow Burn'],
        complete: true,
      ),
      _owl(
        '802',
        'Grudgby Season',
        characters: ['Luz Noceda', 'Amity Blight'],
        relationships: ['Amity Blight/Luz Noceda'],
        tags: ['Humor'],
      ),
      _owl(
        '803',
        'The Owl Lady',
        rating: 'Mature',
        characters: ['Eda Clawthorne'],
        tags: ['Angst'],
        words: 90000,
      ),
      {
        ...fic(id: '804', title: 'Off the Map', fandoms: ['Gravity Falls']),
        'rating': 'T',
        'characters': ['Dipper Pines'],
        'tags': ['Romance'],
      },
    ].forEach(hoard.observe);
  });

  Future<void> browse(WidgetTester tester) async {
    useDevice('phone');
    await pumpApp(
      tester,
      hoard: hoard,
      store: phone,
      location: '/discover/browse',
    );
  }

  String line(WidgetTester tester) =>
      typingIn(tester, 'Filter string').textEditingValue.text;

  testWidgets('folded, the filters say how many are chosen; ticking writes '
      'the filter string and narrows the list; typing there ticks the form, '
      'and keeps what the form has no place for', (tester) async {
    await browse(tester);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Rating'), findsNothing);

    await openFilters(tester);
    await press(tester, 'Teen');
    await press(tester, 'Romance');

    expect(line(tester), 'rating:teen genre:romance');
    expect(await foundTitles(tester), ['Off the Map', 'Moth to a Flame']);
    await reveal(tester, find.text('Filters (2 chosen)'));

    await typeInto(tester, 'Filter string', 'rating:mature lady');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(await foundTitles(tester), ['The Owl Lady']);
    await reveal(tester, find.text('Mature'));
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Mature'))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Teen'))
          .selected,
      isFalse,
    );
    // Ticked again from the form: what was typed and has no place there
    // stays at the end.
    await press(tester, 'Teen');
    expect(line(tester), 'rating:teen,mature lady');
  });

  testWidgets("the fandom box offers the reader's own fandoms when empty, "
      'and any as it is typed into, each with how many fics it has; a '
      'fandom chosen brings its characters and pairings', (tester) async {
    // (A fic of the reader's, in Gravity Falls.)
    hoard.observe({
      ...fic(id: '805', title: 'Mystery Shack', fandoms: ['Gravity Falls']),
    });
    await hoard
        .client(token: await phone.read(StoreKey.token))
        .hoard(idOf(fic(id: '805')));
    await browse(tester);
    await openFilters(tester);
    expect(find.text('Characters'), findsNothing);

    await pressOn(tester, find.widgetWithText(TextField, 'Any fandom'));
    await expectShown(tester, 'Your fandoms');
    expect(find.text('Gravity Falls (2)'), findsOneWidget);

    await typeInto(tester, 'Any fandom', 'owl');
    await press(tester, 'The Owl House (Cartoon) (3)');

    expect(line(tester), 'fandom:"The Owl House (Cartoon)"');
    // (Newest to the catalogue first, where they were updated the same
    // day.)
    expect(await foundTitles(tester), [
      'The Owl Lady',
      'Grudgby Season',
      'Moth to a Flame',
    ]);

    // Its characters, most fics first, as they are typed.
    await reveal(tester, find.text('Characters'));
    final characters = find.descendant(
      of: find
          .ancestor(of: find.text('Characters'), matching: find.byType(Column))
          .first,
      matching: find.byType(TextField),
    );
    await pressOn(tester, characters);
    await expectShown(tester, 'Luz Noceda (2)');
    expect(
      find.text('Dipper Pines (1)'),
      findsNothing,
      reason: 'another fandom',
    );
    await tester.enterText(characters, 'ed');
    await tester.pumpAndSettle();
    await press(tester, 'Eda Clawthorne (1)');

    expect(
      line(tester),
      'fandom:"The Owl House (Cartoon)" character:"Eda Clawthorne"',
    );
    expect(await foundTitles(tester), ['The Owl Lady']);

    // Taken away again.
    await pressOn(tester, find.byTooltip('Remove Eda Clawthorne'));
    expect(line(tester), 'fandom:"The Owl House (Cartoon)"');

    // Another fandom takes the characters chosen with it; clearing it takes
    // its characters and pairings away.
    await pressOn(tester, find.byTooltip('Clear the fandom'));
    expect(line(tester), '');
    expect(find.text('Characters'), findsNothing);
  });

  testWidgets('a name not offered can be typed and chosen; words, complete '
      'only and a language are written too; "Clear filters" takes them all '
      'away', (tester) async {
    await browse(tester);
    await openFilters(tester);

    final tagsIn = find.descendant(
      of: find
          .ancestor(
            of: find.text('Tags to include'),
            matching: find.byType(Column),
          )
          .first,
      matching: find.byType(TextField),
    );
    await reveal(tester, tagsIn);
    await tester.enterText(tagsIn, 'Slow Burn');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(line(tester), 'tag:"Slow Burn"');
    expect(await foundTitles(tester), ['Moth to a Flame']);

    await typeInto(tester, 'From', '10k');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await press(tester, 'Complete only');
    await choose(tester, 'Language', 'English');

    expect(
      line(tester),
      'tag:"Slow Burn" words>10k complete:yes language:english',
    );
    await reveal(tester, find.text('Filters (4 chosen)'));

    await press(tester, 'Clear filters');

    expect(line(tester), '');
    expect(find.text('Clear filters'), findsNothing);
    expect(
      await foundTitles(tester),
      containsAll([
        'Off the Map',
        'The Owl Lady',
        'Grudgby Season',
        'Moth to a Flame',
      ]),
    );
  });

  testWidgets('the filter string offers what can come next, as a search box '
      'on a site does: keys, then their values; in the fandom written, its '
      'characters', (tester) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Filter string');
    await pressOn(tester, box);

    // Nothing typed: every key, each saying what it takes.
    await expectShown(tester, 'rating:');
    expect(find.textContaining('a fandom'), findsWidgets);

    await tester.enterText(box, 'ra');
    await tester.pumpAndSettle();
    expect(find.text('fandom:'), findsNothing);
    await press(tester, 'rating:');
    // The key is written, and its values offered straight away.
    expect(line(tester), 'rating:');
    await press(tester, 'mature');

    expect(line(tester), 'rating:mature ');
    expect(await foundTitles(tester), ['The Owl Lady']);

    await reveal(tester, box);
    await tester.enterText(box, 'rating:mature fandom:owl');
    await tester.pumpAndSettle();
    await press(tester, 'The Owl House (Cartoon)');
    expect(line(tester), 'rating:mature fandom:"The Owl House (Cartoon)" ');

    await reveal(tester, box);
    await tester.enterText(box, 'fandom:"The Owl House (Cartoon)" character:');
    await tester.pumpAndSettle();
    await expectShown(tester, 'Luz Noceda');
    expect(find.text('Dipper Pines'), findsNothing, reason: 'another fandom');
    await press(tester, 'Eda Clawthorne');

    expect(
      line(tester),
      'fandom:"The Owl House (Cartoon)" character:"Eda Clawthorne" ',
    );
    expect(await foundTitles(tester), ['The Owl Lady']);
  });

  testWidgets('with a keyboard: down and Tab take what is offered; Escape '
      'puts the list away', (tester) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Filter string');
    await pressOn(tester, box);
    await tester.enterText(box, 'com');
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(line(tester), 'complete:');
    await expectShown(tester, 'yes');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('yes'), findsNothing);
  });

  testWidgets('with a keyboard: Tab and Shift+Tab leave the box while '
      'things are offered, and write nothing (no keyboard trap)', (
    tester,
  ) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Filter string');
    await pressOn(tester, box);
    await tester.pumpAndSettle();
    await expectShown(tester, 'fandom:');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(line(tester), '');
    expect(_focusedIn(tester, box), isFalse, reason: 'Tab went on');

    await pressOn(tester, box);
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(line(tester), '');
    expect(_focusedIn(tester, box), isFalse, reason: 'Shift+Tab went back');
  });
}

/// True when the keyboard is in [box]'s text (not merely on something
/// beside it, such as its clear button).
bool _focusedIn(WidgetTester tester, Finder box) => tester
    .widget<EditableText>(
      find.descendant(of: box, matching: find.byType(EditableText)),
    )
    .focusNode
    .hasFocus;
