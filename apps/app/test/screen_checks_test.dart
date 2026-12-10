// The checks every screen is put through (`helpers/screen_checks.dart`)
// find what they are there to find: a check that cannot fail checks nothing.

import 'package:fic_hoard/presentation/shared/chip_button.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';
import 'helpers/screen_checks.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget screen) async {
    useDevice('phone');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: screen)),
      ),
    );
  }

  testWidgets('a screen with nothing wrong has nothing said of it', (
    tester,
  ) async {
    await show(
      tester,
      Column(
        children: [
          const Text('Nothing here is wrong, truly.'),
          FilledButton(onPressed: () {}, child: const Text('Hoard it')),
          Image.asset('assets/icon.png', excludeFromSemantics: true),
          Image.asset('assets/icon.png', semanticLabel: 'The app’s picture'),
        ],
      ),
    );

    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('a value shown by its own name is found', (tester) async {
    for (final (said, stray) in [
      ('null', true),
      ('true', true),
      ('Chapter null of 5', true),
      ('NaN% through chapter 3', true),
      ("Instance of 'Entry'", true),
      ('True North', false),
      ('Chapter 2 of 5', false),
      ('A Nullity', false),
    ]) {
      await show(tester, Text(said));

      expect(
        wrongOnScreen(tester),
        stray ? hasLength(1) : isEmpty,
        reason: said,
      );
    }
  });

  testWidgets('words cut short on a button are found, and words drawn past '
      'its edge', (tester) async {
    await show(
      tester,
      SizedBox(
        width: 90,
        child: OutlinedButton(
          onPressed: () {},
          child: const Text(
            'Mark every chapter as read',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
    expect(wrongOnScreen(tester), [contains('cut short')]);

    await show(
      tester,
      SizedBox(
        width: 90,
        child: OutlinedButton(
          onPressed: () {},
          child: const OverflowBox(
            maxWidth: 400,
            child: Text('Mark every chapter as read', softWrap: false),
          ),
        ),
      ),
    );
    expect(wrongOnScreen(tester), [contains('past the edge')]);
  });

  testWidgets('a choice with a short name that is cut short is found, and '
      'one with a long name is not', (tester) async {
    Widget choice(String name) => SizedBox(
      width: 110,
      child: DropdownButton<int>(
        value: 1,
        isExpanded: true,
        items: [
          DropdownMenuItem(
            value: 1,
            child: Text(name, overflow: TextOverflow.ellipsis),
          ),
        ],
        onChanged: (_) {},
      ),
    );

    await show(tester, choice('Newest update'));
    expect(wrongOnScreen(tester), ['a choice cut short: "Newest update"']);

    await show(tester, choice('Title'));
    expect(wrongOnScreen(tester), isEmpty);

    await show(tester, choice('A Fandom With A Very Long Name (All Media)'));
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('a picture of the app’s own that nothing describes is found', (
    tester,
  ) async {
    await show(tester, Image.asset('assets/icon.png'));

    expect(wrongOnScreen(tester), [contains('a picture nothing describes')]);
  });

  testWidgets('a bar of places that is not wholly on the screen is found', (
    tester,
  ) async {
    await show(
      tester,
      const OverflowBox(
        maxWidth: 2000,
        child: SizedBox(key: Key('places'), width: 900, height: 60),
      ),
    );

    expect(wrongOnScreen(tester), [contains('the bar of places')]);
  });

  // (As a card was made: a group to a screen reader, with what is on it
  // left to be folded into the group.)
  Widget card(List<Widget> parts, {bool each = false}) => Semantics(
    container: true,
    explicitChildNodes: each,
    child: Column(mainAxisSize: MainAxisSize.min, children: parts),
  );

  testWidgets('a progress bar that a group is taken for, with the things '
      'to press inside it, is found; a bar of its own is not', (tester) async {
    final parts = [
      const Text('Chapter 2 of 3'),
      const LinearProgressIndicator(value: 0.5, semanticsLabel: 'Progress'),
      FilledButton(onPressed: () {}, child: const Text('Continue')),
    ];
    await show(tester, card(parts));

    expect(wrongOnScreen(tester), [
      contains('a progress bar with other things inside it'),
    ]);

    await show(tester, card(parts, each: true));

    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('a heading told with what stands beside it folded into it is '
      'found, as is one with other things inside it, and words told before '
      'the heading they are under; a heading of its own is not', (
    tester,
  ) async {
    Widget heading(String text, {bool own = false}) => Semantics(
      container: own,
      header: true,
      headingLevel: 3,
      child: Text(text),
    );
    const said = Text('Everything this server holds about you.');
    final pressed = FilledButton(onPressed: () {}, child: const Text('Send'));

    // What the part says is told as its heading: a heading a part long.
    await show(tester, card([heading('Your data'), said]));
    const folded =
        'a heading told with more than its own words: "Your data" as "Your '
        'data Everything this server holds a…"';
    expect(wrongOnScreen(tester), [folded]);

    // The heading is the group, and the button is in the heading.
    await show(tester, card([heading('Your data'), pressed]));
    const holding = 'a heading with other things inside it: "Your data"';
    expect(wrongOnScreen(tester), [holding]);

    // The heading is its own, and what is said under it is the group's
    // name: told before the heading.
    await show(tester, card([heading('Your data', own: true), said]));
    const before =
        'words told before the heading they are under: "Everything this '
        'server holds about you." over "Your data"';
    expect(wrongOnScreen(tester), [before]);

    await show(
      tester,
      card([heading('Your data', own: true), said, pressed], each: true),
    );
    expect(wrongOnScreen(tester), isEmpty);

    // A heading around the one thing that is its words (a name that is
    // also a link) is a heading of its own; so is one with a link in it.
    await show(
      tester,
      Semantics(
        container: true,
        explicitChildNodes: true,
        headingLevel: 1,
        child: Semantics(
          container: true,
          link: true,
          child: InkWell(onTap: () {}, child: const Text('Fic Hoard')),
        ),
      ),
    );
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('words drawn under something and told before it are found: '
      'the titles of a form’s parts, told in one breath as the name of the '
      'form; a part named by the title over it is not, nor words beside '
      'what they go with', (tester) async {
    Widget chip(String name) =>
        FilterChip(label: Text(name), onSelected: (_) {});
    Widget part(String title, List<Widget> things) => Semantics(
      container: true,
      explicitChildNodes: true,
      label: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Text(title)),
          ...things,
        ],
      ),
    );

    // Two titles, each over its own things, and no part of its own for
    // either: both are the form's name, and "Genres" is said before the
    // ratings it is drawn under.
    await show(
      tester,
      card([
        const Text('Rating'),
        chip('General'),
        chip('Teen'),
        const Text('Genres'),
        chip('Romance'),
        const Text('Words'),
        const SizedBox(width: 200, child: TextField(autofillHints: null)),
      ]),
    );
    expect(wrongOnScreen(tester), [
      'words told before what they are drawn under: "Genres" under "Teen"',
      'words told before what they are drawn under: "Words" under "Romance"',
    ]);

    // One title over its things is the name of what holds them.
    await show(
      tester,
      card([const Text('Rating'), chip('General'), chip('Teen')]),
    );
    expect(wrongOnScreen(tester), isEmpty);

    // Each part a thing of its own, named by its title.
    await show(
      tester,
      card([
        part('Rating', [chip('General'), chip('Teen')]),
        part('Genres', [chip('Romance')]),
      ], each: true),
    );
    expect(wrongOnScreen(tester), isEmpty);

    // Words on the line of what they go with are not under it; words
    // under it that are told in their own place are told after it.
    await show(
      tester,
      card([
        const Text('Rating'),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [chip('General'), const Text('for everyone')],
        ),
        Semantics(container: true, child: const Text('Chosen: none')),
      ]),
    );
    expect(wrongOnScreen(tester), isEmpty);

    // Words kept from a screen reader are told nowhere, whatever the
    // name of what holds them says.
    await show(
      tester,
      Semantics(
        container: true,
        label: 'Genres',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            chip('General'),
            const ExcludeSemantics(child: Text('Genres')),
          ],
        ),
      ),
    );
    expect(wrongOnScreen(tester), isEmpty);

    // Words under something, further in than what holds them directly.
    await show(
      tester,
      card([
        Semantics(
          container: true,
          explicitChildNodes: true,
          child: chip('General'),
        ),
        const Padding(padding: EdgeInsets.all(8), child: Text('Genres')),
      ]),
    );
    expect(wrongOnScreen(tester), [
      'words told before what they are drawn under: "Genres" under "General"',
    ]);
  });

  testWidgets('a slider, a switch, a tick box or a picture that a group is '
      'taken for, with other things inside it, is found; each of its own is '
      'not', (tester) async {
    for (final (named, taken, alone) in [
      (
        'a slider',
        (Widget it) => Semantics(slider: true, child: it),
        Slider(value: 0.5, onChanged: (_) {}),
      ),
      (
        'a switch',
        (Widget it) => Semantics(toggled: true, child: it),
        Switch(value: true, onChanged: (_) {}),
      ),
      (
        'a tick box',
        (Widget it) => Semantics(checked: true, child: it),
        Checkbox(value: true, onChanged: (_) {}),
      ),
      (
        'a picture',
        (Widget it) => Semantics(image: true, child: it),
        Image.asset('assets/icon.png', semanticLabel: 'The app’s picture'),
      ),
    ]) {
      await show(
        tester,
        taken(
          card([
            const Text('Downloaded chapters'),
            FilledButton(onPressed: () {}, child: const Text('Continue')),
          ], each: true),
        ),
      );

      expect(wrongOnScreen(tester), [
        contains('$named with other things inside it'),
      ], reason: named);

      await show(tester, card([const Text('Downloaded chapters'), alone]));

      expect(wrongOnScreen(tester), isEmpty, reason: named);
    }
  });

  testWidgets('words that run past the lines they are given are found, '
      'however they end; words that fit are not', (tester) async {
    Widget button(int lines) => SizedBox(
      width: 240,
      child: OutlinedButton(
        onPressed: () {},
        child: Text(
          'Mark every chapter as read',
          maxLines: lines,
          overflow: TextOverflow.clip,
        ),
      ),
    );
    await show(tester, button(1));
    expect(wrongOnScreen(tester), [contains('cut short')]);

    await show(tester, button(3));
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('something to press that is called by a name without the '
      'words on it is found; a name that has them in it is not', (
    tester,
  ) async {
    Widget button(String name) => OutlinedButton(
      onPressed: () {},
      child: Text('Remove token', semanticsLabel: name),
    );
    await show(tester, button('Remove the token Kobo'));

    const found =
        'a OutlinedButton that says "Remove token" is called "Remove the '
        'token Kobo", without those words';
    expect(wrongOnScreen(tester), [found]);

    await show(tester, button('Remove token: Kobo'));
    expect(wrongOnScreen(tester), isEmpty);

    // (Words that are not on something to press are named as they are
    // meant: "12k" is "12,000 words".)
    await show(tester, const Text('12k', semanticsLabel: '12,000 words'));
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('something to press inside something else to press is found; '
      'side by side they are not', (tester) async {
    final parts = [
      InkWell(onTap: () {}, child: const Text('A Title')),
      FilledButton(onPressed: () {}, child: const Text('Continue')),
    ];
    await show(tester, card(parts));

    const found =
        'something to press inside something else to press: "Continue" '
        'inside "A Title"';
    expect(wrongOnScreen(tester), [found]);

    await show(tester, card(parts, each: true));

    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('a box to type into named only by its hint is found; one with '
      'a name, on it or given to it, is not', (tester) async {
    final told = tester.ensureSemantics();
    for (final (box, unnamed) in [
      (
        const TextField(
          autofillHints: null,
          decoration: InputDecoration(hintText: 'Type a name'),
        ),
        true,
      ),
      (const TextField(autofillHints: null), true),
      (
        const TextField(
          autofillHints: null,
          decoration: InputDecoration(
            labelText: 'Characters',
            hintText: 'Type a name',
          ),
        ),
        false,
      ),
      (
        Semantics(
          label: 'Characters',
          child: const TextField(
            autofillHints: null,
            decoration: InputDecoration(hintText: 'Type a name'),
          ),
        ),
        false,
      ),
    ]) {
      await show(tester, box);

      expect(wrongOnScreen(tester), unnamed ? hasLength(1) : isEmpty);
    }
    told.dispose();
  });

  testWidgets('a box that is no name and no password, handed to whatever '
      'fills in forms, is found; one kept from it is not', (tester) async {
    const given =
        'a box that is no name and no password is given to what fills in '
        'forms: ';

    // Left as the framework makes it: handed over, with nothing said of
    // what it is for.
    await show(
      tester,
      const TextField(decoration: InputDecoration(labelText: 'Your note')),
    );
    expect(wrongOnScreen(tester), ['$given"Your note"']);
    // (Called by its hint where it has no name: that is found as well.)
    await show(
      tester,
      const TextField(
        decoration: InputDecoration(hintText: 'Search your hoard'),
      ),
    );
    expect(wrongOnScreen(tester), contains('$given"Search your hoard"'));

    await show(
      tester,
      const TextField(
        autofillHints: null,
        decoration: InputDecoration(labelText: 'Your note'),
      ),
    );
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('a box for a name or a password that is not one of a form to '
      'be done with is found; in a form, it is not', (tester) async {
    const password = TextField(
      obscureText: true,
      autofillHints: [AutofillHints.password],
      decoration: InputDecoration(labelText: 'Your password'),
    );

    await show(tester, password);
    expect(
      wrongOnScreen(tester).single,
      'a box that is filled in for the reader is in no form that is done '
      'with: "Your password"',
    );

    await show(tester, const AutofillGroup(child: password));
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('a chip that is only ever pressed is found, as the framework '
      'tells it: to a browser it is a tick box, and never ticked. One that '
      'is chosen or not is not found, nor a button drawn as a chip', (
    tester,
  ) async {
    const finding =
        'a chip that is only pressed is a tick box to a screen reader in a '
        'browser: "Harry Potter"';
    for (final (chip, found) in <(Widget, bool)>[
      (ActionChip(label: const Text('Harry Potter'), onPressed: () {}), true),
      (FilterChip(label: const Text('Romance'), onSelected: (_) {}), false),
      (
        ChoiceChip(
          label: const Text('Reading'),
          selected: true,
          onSelected: (_) {},
        ),
        false,
      ),
      (InputChip(label: const Text('Letters'), onDeleted: () {}), false),
      (ChipButton(label: 'Harry Potter', onPressed: () {}), false),
    ]) {
      await show(tester, chip);

      expect(
        wrongOnScreen(tester),
        found ? [finding] : isEmpty,
        reason: '${chip.runtimeType}',
      );
    }
  });

  testWidgets('something on a card told before the card’s title is found: '
      'what lies to the left of the title, and what is drawn over it. A '
      'card told from its title on is not, nor a card with no title', (
    tester,
  ) async {
    final told = tester.ensureSemantics();
    final title = Semantics(header: true, child: const Text('Whitby'));
    Widget card(Widget inside) =>
        Card(child: Semantics(explicitChildNodes: true, child: inside));
    Widget down(List<Widget> parts) =>
        Column(mainAxisSize: MainAxisSize.min, children: parts);

    for (final (shown, found) in <(Widget, List<String>)>[
      (
        card(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [const Text('Mature'), const SizedBox(width: 12), title],
          ),
        ),
        ['told before the title of its card: "Mature" before "Whitby"'],
      ),
      (
        card(down([const Text('2 new chapters'), title])),
        ['told before the title of its card: "2 new chapters" before "Whitby"'],
      ),
      (card(down([title, const Text('by quillfeather')])), []),
      (card(down([const Text('Nothing new.'), const Text('Come back.')])), []),
    ]) {
      await show(tester, shown);

      expect(wrongOnScreen(tester), found);
    }
    told.dispose();
  });

  testWidgets('the same name on things to press on two cards is found; '
      'not where each is named for its card, nor on two cards of the same '
      'thing', (tester) async {
    final told = tester.ensureSemantics();
    Widget card(String title, String button) => Card(
      child: Semantics(
        explicitChildNodes: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(header: true, child: Text(title)),
            TextButton(onPressed: () {}, child: Text(button)),
          ],
        ),
      ),
    );
    Widget two(Widget one, Widget other) =>
        Column(mainAxisSize: MainAxisSize.min, children: [one, other]);

    const finding =
        'the same name on things to press on two cards: "Open fic" on '
        '"Rain" and on "Whitby"';
    for (final (shown, found) in <(Widget, List<String>)>[
      (two(card('Rain', 'Open fic'), card('Whitby', 'Open fic')), [finding]),
      (two(card('Rain', 'Open fic: Rain'), card('Whitby', 'Open: Whitby')), []),
      (two(card('Rain', 'Open fic'), card('Rain', 'Open fic')), []),
    ]) {
      await show(tester, shown);

      expect(wrongOnScreen(tester), found);
    }
    told.dispose();
  });

  testWidgets('something to press that tells a screen reader its name and '
      'nothing else is found: it is told as a button with no way to press '
      'it, and the keyboard can be on it without a screen reader being '
      'told; one named by words inside it is not, nor one that cannot be '
      'pressed now', (tester) async {
    final told = tester.ensureSemantics();
    const cannot = 'told as something to press, with no way to press it: ';
    const unsaid =
        'the keyboard can be where a screen reader is not told it can be: ';

    // Its name in place of everything it says: its press, and that the
    // keyboard can be on it, are gone with what is drawn on it.
    await show(
      tester,
      Semantics(
        button: true,
        label: 'More: mark read, shelf, note',
        excludeSemantics: true,
        child: TextButton(onPressed: () {}, child: const Text('More')),
      ),
    );
    expect(wrongOnScreen(tester), [
      '$cannot"More: mark read, shelf, note"',
      '$unsaid"More: mark read, shelf, note"',
    ]);

    // The same of something made to be pressed by hand.
    await show(
      tester,
      Semantics(
        button: true,
        checked: true,
        inMutuallyExclusiveGroup: true,
        label: 'Inter. Plain and even.',
        excludeSemantics: true,
        child: InkWell(onTap: () {}, child: const Text('Inter')),
      ),
    );
    expect(wrongOnScreen(tester), [
      '$cannot"Inter. Plain and even."',
      '$unsaid"Inter. Plain and even."',
    ]);

    // Named by the words on it, which say more to a screen reader than
    // they show: all of the button is told.
    await show(
      tester,
      TextButton(
        onPressed: () {},
        child: const Text('More', semanticsLabel: 'More: mark read, shelf'),
      ),
    );
    expect(wrongOnScreen(tester), isEmpty);

    // Named from outside, with only the words drawn on it kept back.
    await show(
      tester,
      Semantics(
        button: true,
        label: 'Inter. Plain and even.',
        child: InkWell(
          onTap: () {},
          child: const ExcludeSemantics(child: Text('Inter')),
        ),
      ),
    );
    expect(wrongOnScreen(tester), isEmpty);

    // Not to be pressed now: said so, and no stop for the keyboard.
    await show(
      tester,
      const FilledButton(onPressed: null, child: Text('Hoard it')),
    );
    expect(wrongOnScreen(tester), isEmpty);
    await show(
      tester,
      Semantics(
        button: true,
        enabled: false,
        label: 'Make text larger',
        excludeSemantics: true,
        child: const InkWell(child: Text('A+')),
      ),
    );
    expect(wrongOnScreen(tester), isEmpty);
    told.dispose();
  });

  testWidgets('somewhere the keyboard stops that has no name is found, and '
      'somewhere it stops that a screen reader is told nothing of; what '
      'only watches the keyboard is not, nor a box to type into', (
    tester,
  ) async {
    final told = tester.ensureSemantics();
    await show(
      tester,
      Column(
        children: [
          FilledButton(onPressed: () {}, child: const Text('Hoard it')),
          const Focus(child: SizedBox(width: 80, height: 48)),
        ],
      ),
    );
    expect(wrongOnScreen(tester), [
      'the keyboard can be on something with no name (80 by 48)',
    ]);

    await show(
      tester,
      Column(
        children: [
          const Text('Your hoard'),
          ExcludeSemantics(
            child: FilledButton(onPressed: () {}, child: const Text('Add')),
          ),
        ],
      ),
    );
    expect(
      wrongOnScreen(tester).single,
      'the keyboard can be where a screen reader is not told it can be: '
      '"Add"',
    );

    await show(
      tester,
      Column(
        children: [
          FilledButton(onPressed: () {}, child: const Text('Hoard it')),
          const Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            child: TextField(
              autofillHints: null,
              decoration: InputDecoration(labelText: 'From'),
            ),
          ),
          // (Where the keyboard is from the start, in a dialog: never come
          // to with Tab.)
          const Focus(skipTraversal: true, child: Text('Remove this token?')),
        ],
      ),
    );
    expect(wrongOnScreen(tester), isEmpty);
    told.dispose();
  });

  testWidgets('a badge whose count is too faint on it is found', (
    tester,
  ) async {
    for (final (ink, faint) in [
      (const Color(0xFF2A1F45), true), // dark on rust: 2.59:1
      (const Color(0xFFFFFFFF), false), // white on rust: 5.88:1
    ]) {
      await show(
        tester,
        Badge(
          backgroundColor: const Color(0xFFA44A17),
          textColor: ink,
          label: const Text('1'),
          child: const Icon(Icons.home),
        ),
      );

      expect(wrongOnScreen(tester), faint ? hasLength(1) : isEmpty);
    }
  });

  testWidgets('a chosen chip drawn other than as the app draws what is '
      'chosen is found, in both schemes; and one not chosen that is filled '
      'as if it were', (tester) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final colors = theme.extension<HoardColors>()!;
      Future<List<String>> wrongWith(Widget chip) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(body: Center(child: chip)),
          ),
        );
        await tester.pumpAndSettle();
        return wrongOnScreen(tester);
      }

      final name = theme.brightness.name;
      // As the app draws them: nothing to say.
      for (final chosen in [true, false]) {
        expect(
          await wrongWith(
            FilterChip(
              label: const Text('Teen'),
              selected: chosen,
              onSelected: (_) {},
            ),
          ),
          isEmpty,
          reason: '$name, chosen: $chosen',
        );
      }
      expect(
        await wrongWith(
          ChoiceChip(
            label: const Text('Reading  2'),
            selected: true,
            onSelected: (_) {},
          ),
        ),
        isEmpty,
        reason: name,
      );
      // Chosen, in a colour of its own (the old way: the other scheme's).
      expect(
        await wrongWith(
          ChoiceChip(
            label: const Text('Reading  2'),
            selected: true,
            selectedColor: theme.brightness == Brightness.dark
                ? const Color(0xFFF1ECFF)
                : const Color(0xFF2A1F45),
            onSelected: (_) {},
          ),
        ),
        [contains('a chosen chip not filled with the chosen colour')],
        reason: name,
      );
      // Chosen, with words that cannot be read on it.
      expect(
        await wrongWith(
          FilterChip(
            label: Text('AO3', style: TextStyle(color: colors.chosen)),
            selected: true,
            onSelected: (_) {},
          ),
        ),
        [contains('words on a chosen chip too faint to read')],
        reason: name,
      );
      // Chosen, on something of its own colour.
      expect(
        await wrongWith(
          Material(
            color: colors.chosen,
            child: FilterChip(
              label: const Text('AO3'),
              selected: true,
              onSelected: (_) {},
            ),
          ),
        ),
        [contains('does not stand out from what it is on')],
        reason: name,
      );
      // Not chosen, and filled as if it were.
      expect(
        await wrongWith(
          FilterChip(
            label: const Text('SB'),
            backgroundColor: colors.chosen,
            onSelected: (_) {},
          ),
        ),
        [contains('a chip not chosen, filled as if it were')],
        reason: name,
      );
    }
  });

  testWidgets('a dialog that does not stand apart from the page dimmed '
      'behind it is found; one lighter than it, or with an edge, is not', (
    tester,
  ) async {
    const page = Color(0xFF171226);
    for (final (surface, edge, lost) in [
      (page, null, true),
      (const Color(0xFF3A2E57), null, false),
      (page, const Color(0xFF7D7299), false),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(scaffoldBackgroundColor: page),
          home: Scaffold(
            body: Dialog(
              backgroundColor: surface,
              shape: RoundedRectangleBorder(
                side: edge == null ? BorderSide.none : BorderSide(color: edge),
              ),
              child: const Text('Remove this token?'),
            ),
          ),
        ),
      );

      expect(
        wrongOnScreen(tester),
        lost ? hasLength(1) : isEmpty,
        reason: '$surface $edge',
      );
    }
  });
}
