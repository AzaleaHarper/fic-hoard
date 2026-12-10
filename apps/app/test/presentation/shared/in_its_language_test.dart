// A fic's own words, told to a screen reader in the language the fic is
// written in.

import 'package:fic_hoard/presentation/shared/in_its_language.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_reader.dart';

void main() {
  /// The language a screen reader is told the thing that says [words] is
  /// in. Null: none is given, and it is told as the app's own words are.
  Locale? toldIn(WidgetTester tester, String words) =>
      tester.getSemantics(find.text(words)).getSemanticsData().locale;

  /// How many things a screen reader is given, whatever they say.
  int things(WidgetTester tester) {
    var count = 0;
    void look(SemanticsNode node) {
      count++;
      node.visitChildren((child) {
        look(child);
        return true;
      });
    }

    look(
      tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    return count;
  }

  Widget among(Widget words) =>
      Column(children: [const Text('Summary'), words, const Text('Open fic')]);

  testWidgets('words in another language than the app’s are told in it, '
      'whether their site names the language in its own words or in '
      'English; what is around them is not', (tester) async {
    final handle = tester.ensureSemantics();
    const named = {
      'Русский': 'ru',
      'Russian': 'ru',
      '日本語': 'ja',
      'Español': 'es',
      // (The language alone, without the country: see the widget.)
      'Português brasileiro': 'pt',
      '中文-广东话 粵語': 'yue',
    };
    for (final MapEntry(key: name, value: code) in named.entries) {
      await pumpInApp(
        tester,
        among(
          InItsLanguage(
            language: name,
            child: const Text('Она писала ему каждый день.'),
          ),
        ),
      );

      expect(
        toldIn(tester, 'Она писала ему каждый день.'),
        Locale(code),
        reason: name,
      );
      expect(toldIn(tester, 'Summary'), isNull, reason: name);
      expect(toldIn(tester, 'Open fic'), isNull, reason: name);
    }
    handle.dispose();
  });

  testWidgets('words in the app’s own language, in none that is known, or '
      'in none at all are told just as they were: a screen reader is given '
      'nothing more to go through', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInApp(tester, among(const Text('She wrote to him every day.')));
    final before = things(tester);

    for (final name in [null, '', 'English', 'english', 'Klingon', 'Engl']) {
      await pumpInApp(
        tester,
        among(
          InItsLanguage(
            language: name,
            child: const Text('She wrote to him every day.'),
          ),
        ),
      );

      expect(
        toldIn(tester, 'She wrote to him every day.'),
        isNull,
        reason: '$name',
      );
      expect(things(tester), before, reason: '$name');
    }
    handle.dispose();
  });

  testWidgets('words that have none of the letters of the fic’s language '
      'are not told in it: a title in English over a fic in Russian is told '
      'as the app’s own words are. With letters the language shares with '
      'others, its site is taken at its word', (tester) async {
    final handle = tester.ensureSemantics();
    Future<void> show(String language, String words) => pumpInApp(
      tester,
      among(
        InItsLanguage(language: language, words: words, child: Text(words)),
      ),
    );

    await pumpInApp(tester, among(const Text('Letters from Nowhere')));
    final plain = things(tester);

    await show('Русский', 'Letters from Nowhere');
    expect(toldIn(tester, 'Letters from Nowhere'), isNull);
    expect(things(tester), plain);

    await show('Русский', 'Письма из ниоткуда');
    expect(toldIn(tester, 'Письма из ниоткуда'), const Locale('ru'));

    await show('Français', 'Letters from Nowhere');
    expect(toldIn(tester, 'Letters from Nowhere'), const Locale('fr'));
    handle.dispose();
  });

  testWidgets('something to press among them keeps its name and its press: '
      'the language is told of it too', (tester) async {
    final handle = tester.ensureSemantics();
    var pressed = 0;
    await pumpInApp(
      tester,
      InItsLanguage(
        language: 'Русский',
        child: Column(
          children: [
            const Text('Шёл дождь.'),
            TextButton(onPressed: () => pressed++, child: const Text('Маяк')),
          ],
        ),
      ),
    );

    final button = tester.getSemantics(find.text('Маяк'));
    expect(
      button,
      isSemantics(label: 'Маяк', isButton: true, hasTapAction: true),
    );
    expect(button.getSemanticsData().locale, const Locale('ru'));
    button.owner!.performAction(button.id, SemanticsAction.tap);
    expect(pressed, 1);
    handle.dispose();
  });

  testWidgets('the app’s own words among a fic’s are told in the app’s '
      'language again; anywhere else they are as they were', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInApp(
      tester,
      among(
        InItsLanguage(
          language: 'Русский',
          child: Column(
            children: [
              const Text('Шёл дождь.'),
              InTheAppsLanguage(
                child: TextButton(
                  onPressed: () {},
                  child: const Text('Open example.org'),
                ),
              ),
              const Text('Никто не возражал.'),
            ],
          ),
        ),
      ),
    );

    expect(toldIn(tester, 'Шёл дождь.'), const Locale('ru'));
    expect(toldIn(tester, 'Open example.org'), const Locale('en'));
    expect(
      tester.getSemantics(find.text('Open example.org')),
      isSemantics(
        label: 'Open example.org',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(toldIn(tester, 'Никто не возражал.'), const Locale('ru'));

    // Among words in the app's own language, and among none at all.
    await pumpInApp(tester, among(const Text('Details')));
    final before = things(tester);
    for (final name in ['English', null]) {
      await pumpInApp(
        tester,
        among(
          InItsLanguage(
            language: name,
            child: const InTheAppsLanguage(child: Text('Details')),
          ),
        ),
      );
      expect(toldIn(tester, 'Details'), isNull, reason: '$name');
      expect(things(tester), before, reason: '$name');
    }
    await pumpInApp(
      tester,
      among(const InTheAppsLanguage(child: Text('Details'))),
    );
    expect(toldIn(tester, 'Details'), isNull);
    expect(things(tester), before);
    handle.dispose();
  });

  testWidgets('nothing drawn is changed by it', (tester) async {
    Future<Size> drawn(Widget words) async {
      await pumpInApp(tester, Center(child: words));
      return tester.getSize(find.text('Она писала ему каждый день.'));
    }

    const words = Text('Она писала ему каждый день.');
    final plain = await drawn(words);
    final told = await drawn(
      const InItsLanguage(language: 'Русский', child: words),
    );

    expect(told, plain);
    expect(
      tester.widget<Text>(find.text('Она писала ему каждый день.')).locale,
      isNull,
    );
  });
}
