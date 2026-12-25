// "How the text looks": every setting of the reader view, and the choice
// of typeface, each shown in itself.

import 'dart:ui' show CheckedState;

import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/presentation/reader/text_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/pump_reader.dart';
import '../../helpers/told.dart';

class _Panel {
  TextLook look = const TextLook();
  final changes = <TextLook>[];
  int closed = 0;
}

/// Shows the panel as the reader view does: under what it changes, and
/// shown again with each change.
Future<_Panel> _show(WidgetTester tester, {TextLook? look}) async {
  final panel = _Panel();
  if (look != null) panel.look = look;
  await pumpInApp(
    tester,
    StatefulBuilder(
      builder: (context, setState) => Column(
        children: [
          const Spacer(),
          TextPanel(
            look: panel.look,
            onChanged: (to) => setState(() {
              panel.changes.add(to);
              panel.look = to;
            }),
            onClose: () => panel.closed++,
          ),
        ],
      ),
    ),
  );
  return panel;
}

/// The choice called [name]: the thing that is pressed.
Finder _option(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(InkWell)).first;

/// Presses [name], scrolling the panel to it first.
Future<void> _pick(WidgetTester tester, String name) async {
  await reveal(tester, find.text(name));
  await press(tester, name);
}

/// Whether the choice called [name] is the one chosen, as it is read out.
bool _chosen(WidgetTester tester, String name) =>
    tester
        .getSemantics(
          find.ancestor(
            of: find.text(name),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.inMutuallyExclusiveGroup == true,
            ),
          ),
        )
        .flagsCollection
        .isChecked ==
    CheckedState.isTrue;

void main() {
  setUpAll(loadReaderFonts);
  setUp(() => useDevice('phone'));

  group('how the text looks', () {
    testWidgets('names every setting, with what each is now', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(tester);

      for (final setting in [
        'Colours',
        'Typeface',
        'Size',
        'Weight',
        'Line spacing',
        'Margins',
        'Line ends',
        'Coloured text',
      ]) {
        await reveal(tester, find.text(setting));
        expect(find.text(setting), findsOneWidget, reason: setting);
      }
      expect(find.text('How the text looks'), findsOneWidget);
      expect(_chosen(tester, 'Ragged'), isTrue);
      expect(_chosen(tester, 'Justified'), isFalse);
      expect(_chosen(tester, 'As written'), isTrue);
      await reveal(tester, find.text('Match phone'));
      expect(_chosen(tester, 'Match phone'), isTrue);
      expect(_chosen(tester, 'Sepia'), isFalse);
      expect(find.text('Atkinson Hyperlegible Next'), findsOneWidget);
      expect(find.text('18'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('each choice changes the one thing it names, at once', (
      tester,
    ) async {
      final panel = await _show(tester);

      for (final (name, expected) in [
        ('Sepia', const TextLook(paper: Paper.sepia)),
        ('Paper', const TextLook(paper: Paper.paper)),
        ('Dusk', const TextLook(paper: Paper.dusk)),
        ('Black', const TextLook(paper: Paper.black)),
        ('Match phone', const TextLook()),
        ('Light', const TextLook(weight: 300)),
        ('Medium', const TextLook(weight: 500)),
        ('Bold', const TextLook(weight: 700)),
        ('Regular', const TextLook()),
        ('Tight', const TextLook(spacing: 1.35)),
        ('Roomy', const TextLook(spacing: 1.75)),
        ('Justified', const TextLook(spacing: 1.75, justified: true)),
        ('Ragged', const TextLook(spacing: 1.75)),
        ('Plain', const TextLook(spacing: 1.75, colours: false)),
        ('As written', const TextLook(spacing: 1.75)),
      ]) {
        await _pick(tester, name);

        expect(panel.look, expected, reason: name);
      }
      expect(panel.changes, hasLength(15));
    });

    testWidgets('two settings have a Normal and a Wide: each is its own', (
      tester,
    ) async {
      final panel = await _show(
        tester,
        look: const TextLook(spacing: 1.35, margin: 12),
      );
      Future<void> pick(Finder choice) async {
        await reveal(tester, choice);
        await pressOn(tester, choice);
      }

      await pick(find.text('Wide').first);
      expect(panel.look, const TextLook(spacing: 2, margin: 12));

      await pick(find.text('Wide').last);
      expect(panel.look, const TextLook(spacing: 2, margin: 40));

      await pick(find.text('Normal').first);
      await pick(find.text('Normal').last);
      expect(panel.look, const TextLook());

      await pick(find.text('Narrow'));
      expect(panel.look, const TextLook(margin: 12));
    });

    testWidgets('the size goes up and down by one, and no further than it '
        'can', (tester) async {
      final handle = tester.ensureSemantics();
      final panel = await _show(tester, look: const TextLook(size: 31));
      final larger = find.bySemanticsLabel('Make text larger');
      final smaller = find.bySemanticsLabel('Make text smaller');
      await reveal(tester, larger);

      await pressOn(tester, larger);
      expect(panel.look.size, 32);
      expect(find.text('32'), findsOneWidget);

      await tester.tap(larger, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(panel.look.size, 32);
      expect(
        tester.getSemantics(larger).flagsCollection.isEnabled.toBoolOrNull(),
        isFalse,
      );

      await pressOn(tester, smaller);
      expect(panel.look.size, 31);

      handle.dispose();
    });

    testWidgets('to a screen reader the two that change the size are '
        'buttons it can press, called by what they do, and it is told when '
        'the keyboard is on one', (tester) async {
      final handle = tester.ensureSemantics();
      final panel = await _show(tester, look: const TextLook(size: 20));
      final larger = find.bySemanticsLabel('Make text larger');
      await reveal(tester, larger);

      expect(
        tester.getSemantics(larger),
        isSemantics(
          label: 'Make text larger',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
          isFocused: false,
        ),
      );

      await pressAsTold(tester, tester.getSemantics(larger));
      expect(panel.look.size, 21);
      await pressAsTold(
        tester,
        tester.getSemantics(find.bySemanticsLabel('Make text smaller')),
      );
      expect(panel.look.size, 20);

      Focus.of(tester.element(find.text('+'))).requestFocus();
      await tester.pumpAndSettle();
      expect(tester.getSemantics(larger), isSemantics(isFocused: true));
      handle.dispose();
    });

    testWidgets('the smallest size cannot be made smaller', (tester) async {
      final handle = tester.ensureSemantics();
      final panel = await _show(tester, look: const TextLook(size: 13));
      final smaller = find.bySemanticsLabel('Make text smaller');
      await reveal(tester, smaller);

      await tester.tap(smaller, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(panel.look.size, 13);
      expect(panel.changes, isEmpty);
      handle.dispose();
    });

    testWidgets('the one chosen has a check mark before its name, and the '
        'others have none: its colour is not the only thing that tells it', (
      tester,
    ) async {
      await _show(tester);
      await reveal(tester, find.text('Regular'));

      Finder mark(String name) => find.descendant(
        of: _option(name),
        matching: find.byIcon(Icons.check),
      );
      expect(mark('Regular'), findsOneWidget);
      expect(
        tester.getTopRight(mark('Regular')).dx,
        lessThanOrEqualTo(tester.getTopLeft(find.text('Regular')).dx),
        reason: 'before its name',
      );
      for (final other in ['Light', 'Medium', 'Bold']) {
        expect(mark(other), findsNothing, reason: other);
      }

      await _pick(tester, 'Bold');

      expect(mark('Bold'), findsOneWidget);
      expect(mark('Regular'), findsNothing);
      // What is done, not chosen, has none.
      expect(mark('Choose typeface'), findsNothing);
    });

    testWidgets('each choice of colours shows them before its name: a '
        'letter in its ink on a disc of its paper', (tester) async {
      await _show(tester);

      (Color?, Color?) shown(String name) {
        final letter = find.descendant(
          of: _option(name),
          matching: find.text('A'),
        );
        final disc = tester.widget<Container>(
          find.ancestor(of: letter, matching: find.byType(Container)).first,
        );
        return (
          (disc.decoration! as BoxDecoration).color,
          tester.widget<Text>(letter).style?.color,
        );
      }

      expect(shown('Paper'), (
        const Color(0xFFFBF7EF),
        const Color(0xFF1D1830),
      ));
      expect(shown('Sepia'), (
        const Color(0xFFF4ECD8),
        const Color(0xFF43341F),
      ));
      expect(shown('Dusk'), (const Color(0xFF1B1730), const Color(0xFFE8E4F0)));
      expect(shown('Black'), (
        const Color(0xFF000000),
        const Color(0xFFD0D0D0),
      ));
      // "Match phone" is what the phone is now: light here.
      expect(shown('Match phone'), shown('Paper'));
      expect(
        tester
            .getTopRight(
              find.descendant(of: _option('Sepia'), matching: find.text('A')),
            )
            .dx,
        lessThan(tester.getTopLeft(find.text('Sepia')).dx),
        reason: 'before its name',
      );
      // A choice that is not of colours has none.
      await reveal(tester, find.text('Regular'));
      expect(
        find.descendant(of: _option('Regular'), matching: find.text('A')),
        findsNothing,
      );
    });

    testWidgets('on a phone that is dark, "Match phone" shows the dark '
        'colours', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _show(tester);

      final letter = find.descendant(
        of: _option('Match phone'),
        matching: find.text('A'),
      );
      expect(tester.widget<Text>(letter).style?.color, const Color(0xFFE8E4F0));
    });

    testWidgets('it takes no more than two fifths of the screen: most of '
        'the screen is still the chapter it changes', (tester) async {
      useDevice('phone');
      await _show(tester);

      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      final panel = tester.getSize(find.byType(TextPanel));
      expect(panel.height, lessThanOrEqualTo(screen.height * 0.4));
      // (And it is not a strip too low to use: three settings show whole.)
      expect(panel.height, greaterThan(screen.height * 0.3));
      // What does not fit is scrolled to.
      await reveal(tester, find.text('Coloured text'));
      expect(find.text('Coloured text'), findsOneWidget);
    });

    testWidgets('with larger print it takes more, its own heading being '
        'larger: up to a little over half', (tester) async {
      expect(TextPanel.shareAt(1), 0.4);
      expect(TextPanel.shareAt(1.2), closeTo(0.48, 1e-9));
      expect(TextPanel.shareAt(2), 0.55);
      expect(TextPanel.shareAt(0.85), 0.4);
    });

    testWidgets('Close closes it, changing nothing', (tester) async {
      final panel = await _show(tester);

      await press(tester, 'Close');

      expect(panel.closed, 1);
      expect(panel.changes, isEmpty);
    });

    testWidgets('fits the largest print on the narrowest phone, every '
        'setting still reachable', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final panel = await _show(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(TextPanel)).height,
        lessThanOrEqualTo(568 * 0.55 + 1),
      );

      await _pick(tester, 'Plain');
      await _pick(tester, 'Choose typeface');
      await _pick(tester, 'OpenDyslexic');

      expect(tester.takeException(), isNull);
      expect(
        panel.look,
        const TextLook(font: ReaderFont.openDyslexic, colours: false),
      );
    });
  });

  group('choosing a typeface', () {
    testWidgets('shows every one by its own name, set in itself, with a '
        'line of reading in it and what it is for', (tester) async {
      await _show(tester);
      await _pick(tester, 'Choose typeface');

      expect(find.text('Typeface'), findsOneWidget);
      expect(find.text('How the text looks'), findsNothing);
      const sample = 'The rain had not let up since morning.';
      expect(find.text(sample), findsNWidgets(ReaderFont.values.length));
      for (final (font, about) in [
        (ReaderFont.literata, 'Made for reading books on a screen.'),
        (ReaderFont.lora, 'Brushed curves; a little warmer.'),
        (ReaderFont.libreBaskerville, 'A classic book face, wide and open.'),
        (ReaderFont.inter, 'Plain and even; made for screens.'),
        (ReaderFont.atkinson, 'Every letter drawn to be told from the others.'),
        (
          ReaderFont.openDyslexic,
          'Heavy at the bottom; some dyslexic readers find it easier.',
        ),
        (ReaderFont.atkinsonMono, 'Every letter the same width.'),
        (ReaderFont.phone, 'Whatever your phone uses everywhere else.'),
      ]) {
        final name = font.family ?? "Phone's typeface";
        await reveal(tester, find.text(name));

        expect(
          tester.widget<Text>(find.text(name)).style!.fontFamily,
          font.family,
          reason: name,
        );
        final row = find.ancestor(
          of: find.text(name),
          matching: find.byType(InkWell),
        );
        expect(
          tester
              .widget<Text>(
                find.descendant(of: row, matching: find.text(sample)),
              )
              .style!
              .fontFamily,
          font.family,
          reason: name,
        );
        expect(
          find.descendant(of: row, matching: find.text(about)),
          findsOneWidget,
          reason: name,
        );
      }
    });

    testWidgets('to a screen reader each is a choice it can make: called by '
        'its name and what it is for, said to be the one chosen or not, and '
        'pressed', (tester) async {
      final handle = tester.ensureSemantics();
      final panel = await _show(tester);
      await _pick(tester, 'Choose typeface');
      const inter = 'Inter. Plain and even; made for screens.';
      await reveal(tester, find.bySemanticsLabel(inter));

      expect(
        tester.getSemantics(find.bySemanticsLabel(inter)),
        isSemantics(
          label: inter,
          isButton: true,
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
          isFocusable: true,
        ),
      );

      await pressAsTold(
        tester,
        tester.getSemantics(find.bySemanticsLabel(inter)),
      );

      expect(panel.look.font, ReaderFont.inter);
      expect(
        tester.getSemantics(find.bySemanticsLabel(inter)),
        isSemantics(label: inter, isChecked: true),
      );
      handle.dispose();
    });

    testWidgets('lays them out by kind, in the order of the kinds', (
      tester,
    ) async {
      await _show(tester);
      await _pick(tester, 'Choose typeface');

      final down = <String>[];
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(TextPanel),
          matching: find.byType(Text, skipOffstage: false),
        ),
      )) {
        final says = text.data!;
        if (const {
              'Serif',
              'Sans serif',
              'Letters that are hard to mix up',
              'Fixed width',
              "Your phone's own",
            }.contains(says) ||
            ReaderFont.values.any((font) => font.family == says) ||
            says == "Phone's typeface") {
          down.add(says);
        }
      }

      expect(down, [
        'Serif',
        'Literata',
        'Lora',
        'Libre Baskerville',
        'Sans serif',
        'Inter',
        'Letters that are hard to mix up',
        'Atkinson Hyperlegible Next',
        'OpenDyslexic',
        'Fixed width',
        'Atkinson Hyperlegible Mono',
        "Your phone's own",
        "Phone's typeface",
      ]);
    });

    testWidgets('says which is chosen, and a press chooses another at once '
        'and stays for the next to be tried', (tester) async {
      final handle = tester.ensureSemantics();
      final panel = await _show(tester);
      await _pick(tester, 'Choose typeface');
      Finder face(String name) => find.bySemanticsLabel(RegExp('^$name\\. '));
      bool chosen(String name) =>
          tester.getSemantics(face(name)).flagsCollection.isChecked ==
          CheckedState.isTrue;
      await reveal(tester, face('Atkinson Hyperlegible Next'));
      expect(chosen('Atkinson Hyperlegible Next'), isTrue);
      await reveal(tester, face('Literata'));
      expect(chosen('Literata'), isFalse);

      await pressOn(tester, face('Literata'));

      expect(panel.look, const TextLook(font: ReaderFont.literata));
      expect(chosen('Literata'), isTrue);
      await reveal(tester, face('Atkinson Hyperlegible Next'));
      expect(chosen('Atkinson Hyperlegible Next'), isFalse);

      await reveal(tester, face('Lora'));
      await pressOn(tester, face('Lora'));

      expect(panel.look, const TextLook(font: ReaderFont.lora));
      handle.dispose();
    });

    testWidgets('Go back returns to the settings, which name the typeface '
        'chosen in itself', (tester) async {
      await _show(tester);
      await _pick(tester, 'Choose typeface');
      await _pick(tester, 'Inter');

      await press(tester, 'Go back');

      expect(find.text('How the text looks'), findsOneWidget);
      expect(find.text('Literata'), findsNothing);
      await reveal(tester, find.text('Inter'));
      expect(
        tester.widget<Text>(find.text('Inter')).style!.fontFamily,
        'Inter',
      );
    });

    testWidgets('only the weights a typeface is drawn in are offered, and '
        'one it lacks becomes the nearest it has', (tester) async {
      final panel = await _show(tester, look: const TextLook(weight: 300));
      await reveal(tester, find.text('Light'));
      expect(find.text('Light'), findsOneWidget);

      await _pick(tester, 'Choose typeface');
      await _pick(tester, 'OpenDyslexic');
      await press(tester, 'Go back');

      expect(panel.look, const TextLook(font: ReaderFont.openDyslexic));
      await reveal(tester, find.text('Weight'));
      expect(find.text('Light'), findsNothing);
      expect(find.text('Medium'), findsNothing);
      expect(find.text('Regular'), findsOneWidget);
      expect(find.text('Bold'), findsOneWidget);

      await _pick(tester, 'Choose typeface');
      await _pick(tester, 'Lora');
      await press(tester, 'Go back');

      await reveal(tester, find.text('Weight'));
      expect(find.text('Light'), findsNothing);
      expect(find.text('Medium'), findsOneWidget);
    });
  });
}
