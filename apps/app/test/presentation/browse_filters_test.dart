// Browse's filters, as the reader uses them: folded under the search box,
// saying how many are chosen; what is ticked is written in the filter
// string, and what is typed there ticks the form; the fandom box offers
// the reader's own fandoms, then any as it is typed into; a fandom chosen
// brings its characters and pairings, offered as they are typed, most
// fics first; "Clear filters" takes everything away.

import 'dart:ui' show Tristate;

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/shared/contrast.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';
import '../helpers/told.dart';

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

  testWidgets('each part of the form is one thing to a screen reader, named '
      'by the title over it, with its buttons and boxes in it: a warning '
      'ticked is told as one of the "Warnings to leave out", and "From" as '
      'a number of words; a title over one box is that box’s name, and is '
      'not told twice', (tester) async {
    final handle = tester.ensureSemantics();
    await browse(tester);
    await openFilters(tester);

    // What is in the part called [title], thing by thing in its order.
    // (Gone to first: a screen reader is told of what is near the part of
    // the page that is showing.)
    Future<List<String>> inPart(String title) async {
      final part = find.bySemanticsLabel(title);
      await reveal(tester, part);
      return told(tester, of: tester.getSemantics(part));
    }

    expect(await inPart('Rating'), [
      'General',
      'Teen',
      'Mature',
      'Explicit',
      'Not rated',
    ]);
    final genres = await inPart('Genres');
    expect(genres, hasLength(9));
    expect(genres.first, 'Romance');
    expect(genres.last, 'Show all genres');
    expect(await inPart('Tags to include'), [
      'Tags to include / Type a name (box)',
    ]);
    expect(await inPart('Categories (Archive of Our Own)'), contains('F/F'));
    expect(
      await inPart('Warnings to leave out (Archive of Our Own)'),
      contains('Major Character Death'),
    );
    expect(await inPart('Words'), ['From (box)', 'To (box)']);

    // The fandom box is all there is under its title: the title is its
    // name, and no part is told around it.
    final box = find.widgetWithText(TextField, 'Any fandom');
    await reveal(tester, box);
    final fandom = tester
        .getSemantics(
          find.descendant(of: box, matching: find.byType(EditableText)),
        )
        .getSemanticsData();
    expect(fandom.flagsCollection.isTextField, isTrue);
    expect(fandom.label, 'Fandom\nAny fandom');
    expect(find.bySemanticsLabel('Fandom'), findsNothing);

    // A name chosen is in the part with the box it was typed into.
    final tagsOut = find.descendant(
      of: find
          .ancestor(
            of: find.text('Tags to leave out'),
            matching: find.byType(Column),
          )
          .first,
      matching: find.byType(TextField),
    );
    await reveal(tester, tagsOut);
    await tester.enterText(tagsOut, 'Angst');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(await inPart('Tags to leave out'), [
      'Angst',
      'Remove Angst',
      'Tags to leave out / Type a name (box)',
    ]);
    handle.dispose();
  });

  testWidgets('with a keyboard: the two boxes for words are the only stops '
      'there, with nothing unseen to stop on before them; leaving them '
      'searches for what was typed', (tester) async {
    await browse(tester);
    await openFilters(tester);

    // Where the keyboard is: the box, or the chip, it is in.
    String? at() {
      final context = FocusManager.instance.primaryFocus?.context;
      final box = context?.findAncestorWidgetOfExactType<TextField>();
      final chip = context?.findAncestorWidgetOfExactType<FilterChip>();
      final tick = context?.findAncestorWidgetOfExactType<CheckboxListTile>();
      return box?.decoration?.labelText ??
          (chip?.label as Text?)?.data ??
          (tick?.title as Text?)?.data;
    }

    await reveal(tester, find.widgetWithText(TextField, 'From'));
    await tester.tap(find.widgetWithText(TextField, 'From'));
    await tester.pumpAndSettle();
    expect(at(), 'From');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(at(), 'Creator Chose Not To Use Archive Warnings');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(at(), 'From');
    tester.testTextInput.enterText('10k');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(at(), 'To');
    expect(line(tester), '');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(at(), 'Complete only');
    expect(line(tester), 'words>10k');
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

  testWidgets('with a keyboard: Enter takes what the arrows lit, and the '
      'line is not left; with nothing lit it searches for the line as it '
      'is', (tester) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Filter string');
    await pressOn(tester, box);
    await tester.enterText(box, 'com');
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(line(tester), 'complete:');
    expect(_focusedIn(tester, box), isTrue, reason: 'still typing there');
    await expectShown(tester, 'yes');

    // Nothing lit: what is written is searched for, as before.
    await tester.enterText(box, 'rating:mature');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(line(tester), 'rating:mature');
    expect(await foundTitles(tester), ['The Owl Lady']);
  });

  testWidgets('Enter pressed on a keyboard is a key of its own to the '
      'line: taken by what the arrows lit, and the keyboard is not asked '
      'whether the typing is done (asked, a browser lets go of the box '
      'while it is drawn as having the keys); held, it takes no more; '
      'with nothing lit it is left to the box', (tester) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Filter string');
    await pressOn(tester, box);
    await tester.enterText(box, 'com');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();

    expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isTrue);
    await tester.pumpAndSettle();
    expect(line(tester), 'complete:');
    expect(_focusedIn(tester, box), isTrue, reason: 'still typing there');
    await expectShown(tester, 'yes');

    // Held down: the same press, which has been used.
    expect(await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter), isTrue);
    await tester.pumpAndSettle();
    expect(line(tester), 'complete:');
    expect(_focusedIn(tester, box), isTrue);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);

    // The pad's Enter is Enter too.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(
      await tester.sendKeyDownEvent(LogicalKeyboardKey.numpadEnter),
      isTrue,
    );
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.numpadEnter);
    // (A value taken is done with: the next filter can be typed.)
    expect(line(tester), 'complete:yes ');

    // Nothing lit: the box's own, which searches for the line as it is.
    await tester.enterText(box, 'rating:mature');
    await tester.pumpAndSettle();
    expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isFalse);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
  });

  testWidgets('what the filter string offers is drawn and told for the '
      'keyboard: the one the arrows are on stands out as what is chosen '
      'does, stays in sight up the list as down it, and is said to a '
      'screen reader as it moves; the list says how many it offers when '
      'it comes and when that changes, and that there are none left', (
    tester,
  ) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Filter string');
    await pressOn(tester, box);
    await expectShown(tester, 'rating:');

    // The list is a thing of its own, which says how many it offers; each
    // of them is something to press.
    var list = _offered(tester);
    expect(list.said, '14 suggestions');
    expect(list.options, hasLength(14));
    expect(list.options.take(2), [
      'fandom:\na fandom',
      'rating:\nteen, mature, …; several: teen,mature',
    ]);
    expect(list.lit, isEmpty);
    expect(_drawnLit(tester), isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    list = _offered(tester);
    expect(list.lit, ['rating:\nteen, mature, …; several: teen,mature']);
    expect(list.said, 'rating: teen, mature, …; several: teen,mature, 2 of 14');
    // Drawn as what is chosen is, everywhere in the app: seen against the
    // list (3:1), and read on it (4.5:1).
    final lit = _drawnLit(tester).single;
    final theme = Theme.of(tester.element(box));
    expect(lit.selectedTileColor, HoardColors.light.chosen);
    expect(lit.selectedColor, HoardColors.light.onChosen);
    expect(
      contrast(lit.selectedTileColor!, theme.colorScheme.surfaceContainerHigh),
      greaterThanOrEqualTo(3),
    );
    expect(
      contrast(lit.selectedColor!, lit.selectedTileColor!),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      tester
          .widget<Text>(
            find.descendant(
              of: find.byWidget(lit),
              matching: find.textContaining('several'),
            ),
          )
          .style
          ?.color,
      HoardColors.light.onChosen,
      reason: 'the word on what it takes is read on the same ground',
    );

    // Down to the last, which the list scrolls to; and back up to the
    // first, which it scrolls back to.
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    }
    await tester.pumpAndSettle();
    expect(_offered(tester).said, 'site: ao3 or ffn, 14 of 14');
    expect(_litInSight(tester), isTrue, reason: 'the last, lit');
    for (var i = 0; i < 13; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    }
    await tester.pumpAndSettle();
    expect(_offered(tester).said, 'fandom: a fandom, 1 of 14');
    expect(_litInSight(tester), isTrue, reason: 'the first, lit again');

    // Typed into: another list, which says how many it has; nothing is
    // lit in it yet.
    tester.takeAnnouncements();
    await tester.enterText(box, 'ra');
    await tester.pumpAndSettle();
    list = _offered(tester);
    expect(list.said, '1 suggestion');
    expect(list.lit, isEmpty);

    // Nothing left to offer: said, since a list that goes says nothing.
    await tester.enterText(box, 'author:');
    await tester.pumpAndSettle();
    expect(_list(tester), isNull);
    expect(_announced(tester), ['No suggestions']);

    // Put away by the reader, or left: nothing is said of that.
    await tester.enterText(box, 'ra');
    await tester.pumpAndSettle();
    tester.takeAnnouncements();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_list(tester), isNull);
    expect(_announced(tester), isEmpty);
  });

  testWidgets('the box says how its list is used to someone who has a '
      'keyboard, after its name: at a desk from the start, on a phone once '
      'its keys are pressed; a finger on glass is told no keys', (
    tester,
  ) async {
    const keys = 'Down arrow goes through the suggestions, Enter takes one';
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Filter string');
    await pressOn(tester, box);
    await tester.pumpAndSettle();
    String hint() => tester
        .getSemantics(
          find.descendant(of: box, matching: find.byType(EditableText)),
        )
        .getSemanticsData()
        .hint;

    expect(hint(), isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(hint(), keys);

    // A desk has a keyboard, whatever was last pressed there (in a
    // browser, coming to a box by itself counts as a finger).
    await tester.tap(box);
    await tester.pumpAndSettle();
    expect(hint(), isEmpty);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.pumpWidget(const SizedBox());
    await browse(tester);
    await openFilters(tester);
    await pressOn(tester, box);
    await tester.pumpAndSettle();
    expect(hint(), keys);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('in the fandom box the one that Enter (or a phone '
      'keyboard’s Search key) takes is lit from the start, for a finger on '
      'glass as for a keyboard; the arrows move it, and a screen reader is '
      'told which it is', (tester) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Any fandom');
    await pressOn(tester, box);
    await tester.enterText(box, 'fal');
    await tester.pumpAndSettle();

    // A finger on glass: the first offered is the one lit.
    var list = _offered(tester);
    expect(list.options, ['Gravity Falls (1)']);
    expect(list.said, 'Gravity Falls (1), 1 of 1');
    await tester.enterText(box, 'o');
    await tester.pumpAndSettle();
    list = _offered(tester);
    expect(list.options, [
      'The Owl House (Cartoon) (3)',
      'Sherlock Holmes - Arthur Conan Doyle (2)',
      'Les Misérables - Victor Hugo (1)',
    ]);
    expect(list.said, 'The Owl House (Cartoon) (3), 1 of 3');
    expect(list.lit, ['The Owl House (Cartoon) (3)']);
    expect(_drawnLit(tester), hasLength(1));

    // On a keyboard: the same one.
    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    list = _offered(tester);
    expect(list.lit, ['The Owl House (Cartoon) (3)']);
    expect(list.said, 'The Owl House (Cartoon) (3), 1 of 3');
    expect(_drawnLit(tester), hasLength(1));

    final before = scrolledTo(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    list = _offered(tester);
    expect(list.lit, ['Sherlock Holmes - Arthur Conan Doyle (2)']);
    expect(list.said, 'Sherlock Holmes - Arthur Conan Doyle (2), 2 of 3');
    expect(scrolledTo(tester), before, reason: 'the page stays where it is');

    // Typed into again: another list, and its first is the one lit.
    await tester.enterText(box, 'fal');
    await tester.pumpAndSettle();
    expect(_offered(tester).said, 'Gravity Falls (1), 1 of 1');
    await tester.enterText(box, 'o');
    await tester.pumpAndSettle();
    expect(_offered(tester).said, 'The Owl House (Cartoon) (3), 1 of 3');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(line(tester), 'fandom:"Sherlock Holmes - Arthur Conan Doyle"');
  });

  testWidgets('on a phone, with a finger: the first fandom offered is lit '
      'as it is typed for, and the keyboard’s Search key takes that one', (
    tester,
  ) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Any fandom');
    await pressOn(tester, box);
    await tester.enterText(box, 'o');
    await tester.pumpAndSettle();

    expect(_offered(tester).lit, ['The Owl House (Cartoon) (3)']);
    expect(_drawnLit(tester), hasLength(1));

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(line(tester), 'fandom:"The Owl House (Cartoon)"');
  });

  testWidgets('in the fandom box an arrow pressed by someone who came with '
      'a finger goes on from the first, which was lit already', (tester) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Any fandom');
    await pressOn(tester, box);
    await tester.enterText(box, 'o');
    await tester.pumpAndSettle();
    expect(_offered(tester).said, 'The Owl House (Cartoon) (3), 1 of 3');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(
      _offered(tester).said,
      'Sherlock Holmes - Arthur Conan Doyle (2), 2 of 3',
    );

    // A finger again, on another of them: that one is taken.
    await press(tester, 'Les Misérables - Victor Hugo (1)');
    expect(line(tester), 'fandom:"Les Misérables - Victor Hugo"');
  });

  testWidgets('someone who walks into the fandom box with Tab finds the '
      'first lit, as Enter takes it', (tester) async {
    await browse(tester);
    await openFilters(tester);
    final box = find.widgetWithText(TextField, 'Any fandom');
    await reveal(tester, box);
    // (From the button before it.)
    final before = find.text('Show all genres');
    Focus.of(tester.element(before)).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(_focusedIn(tester, box), isTrue);

    final list = _offered(tester);
    expect(list.lit, hasLength(1));
    expect(list.said, endsWith(', 1 of ${list.options.length}'));
  });

  testWidgets('with a keyboard in a box of names: nothing is lit until an '
      'arrow lights the first; Enter takes what is lit, and what is typed '
      'when nothing is', (tester) async {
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
    await pressOn(tester, tagsIn);
    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
    await tester.enterText(tagsIn, 'r');
    await tester.pumpAndSettle();

    var list = _offered(tester);
    expect(list.options, [
      'Slow Burn (3)',
      'Romance (2)',
      'Character Study (1)',
      'Humor (1)',
    ]);
    expect(list.said, '4 suggestions');
    expect(list.lit, isEmpty, reason: 'Enter takes what is typed');
    expect(_drawnLit(tester), isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    list = _offered(tester);
    expect(list.lit, ['Slow Burn (3)'], reason: 'the first, not the second');
    expect(list.said, 'Slow Burn (3), 1 of 4');
    expect(_drawnLit(tester), hasLength(1));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(_offered(tester).said, 'Romance (2), 2 of 4');

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(line(tester), 'tag:Romance');

    // Typed and not lit: what is typed is taken, though others are
    // offered.
    await reveal(tester, tagsIn);
    await pressOn(tester, tagsIn);
    await tester.enterText(tagsIn, 'Hum');
    await tester.pumpAndSettle();
    expect(_offered(tester).lit, isEmpty, reason: 'a new list, none lit');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(line(tester), 'tag:Romance tag:Hum');
  });
}

/// What is said to a screen reader in passing, since the last time this
/// was asked.
List<String> _announced(WidgetTester tester) => [
  for (final said in tester.takeAnnouncements()) said.message,
];

/// The list under a box as a screen reader has it: what it says of itself
/// (how many it offers, or the one the keyboard is on), each thing in it
/// that can be pressed, and those of them marked as the chosen one.
({String said, List<String> options, List<String> lit}) _offered(
  WidgetTester tester,
) {
  final list = _list(tester);
  expect(list, isNotNull, reason: 'a list that says what it offers');
  final options = <String>[];
  final lit = <String>[];
  void each(SemanticsNode node) {
    final told = node.getSemanticsData();
    if (told.flagsCollection.isButton) {
      expect(told.hasAction(SemanticsAction.tap), isTrue);
      options.add(told.label);
      if (told.flagsCollection.isSelected == Tristate.isTrue) {
        lit.add(told.label);
      }
    }
    node.visitChildren((child) {
      each(child);
      return true;
    });
  }

  list!.visitChildren((child) {
    each(child);
    return true;
  });
  return (said: list.getSemanticsData().label, options: options, lit: lit);
}

/// The list under a box, to a screen reader: the thing that says how many
/// it offers, or which of them the keyboard is on. Null while no box is
/// offering anything.
SemanticsNode? _list(WidgetTester tester) {
  SemanticsNode? list;
  void look(SemanticsNode node) {
    final told = node.getSemanticsData();
    if (told.flagsCollection.isLiveRegion &&
        RegExp(r'(suggestions?| of \d+)$').hasMatch(told.label)) {
      expect(list, isNull, reason: 'one list at a time');
      list = node;
    }
    node.visitChildren((child) {
      look(child);
      return true;
    });
  }

  look(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return list;
}

/// The rows of a list under a box that are drawn as the one the keyboard
/// is on.
List<ListTile> _drawnLit(WidgetTester tester) => [
  for (final row in tester.widgetList<ListTile>(find.byType(ListTile)))
    if (row.selected) row,
];

/// True when all of the row the keyboard is on is inside what its list
/// shows.
bool _litInSight(WidgetTester tester) {
  final row = find.byWidget(_drawnLit(tester).single);
  final at = tester.getRect(row);
  final list = tester.getRect(
    find.ancestor(of: row, matching: find.byType(Scrollable)).first,
  );
  return at.top >= list.top - 0.5 && at.bottom <= list.bottom + 0.5;
}

/// True when the keyboard is in [box]'s text (not merely on something
/// beside it, such as its clear button).
bool _focusedIn(WidgetTester tester, Finder box) => tester
    .widget<EditableText>(
      find.descendant(of: box, matching: find.byType(EditableText)),
    )
    .focusNode
    .hasFocus;
