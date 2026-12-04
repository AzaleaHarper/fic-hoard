import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/reader/reader_fonts.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Reads the reader view's typefaces from the app's own files, as a phone
/// does the first time each is wanted. For `setUpAll`: when it completes
/// every one of them can be drawn, so nothing in a test waits on a file.
Future<void> loadReaderFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await ReaderFonts.loadAll();
}

/// Shows [child] as the app would: its theme, its wording, a screen.
Future<void> pumpInApp(WidgetTester tester, Widget child) async {
  // A press that lands on something else, or on nothing, is a failed
  // test, not a warning.
  WidgetController.hitTestWarningShouldBeFatal = true;
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

/// How [words] are set, wherever on the screen they are: the style of
/// their own piece of a line, with everything it takes from around it.
TextStyle styleOf(WidgetTester tester, String words) {
  TextStyle? found;
  void look(InlineSpan span, TextStyle around) {
    if (span is! TextSpan) return;
    final style = around.merge(span.style);
    if (span.text?.contains(words) ?? false) found ??= style;
    for (final child in span.children ?? const <InlineSpan>[]) {
      look(child, style);
    }
  }

  for (final line in tester.widgetList<RichText>(find.byType(RichText))) {
    look(line.text, const TextStyle());
  }
  if (found == null) fail('Nothing on the screen says "$words".');
  return found!;
}

/// The line that says [words], whole.
RichText lineOf(WidgetTester tester, String words) => tester.widget<RichText>(
  find
      .byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText().contains(words),
      )
      .first,
);

/// True while words of the chapter on the screen are chosen (to copy).
bool wordsChosen(WidgetTester tester) => tester
    .renderObjectList<RenderParagraph>(
      find.descendant(
        of: find.byType(ChapterView),
        matching: find.byType(RichText),
      ),
    )
    .any((words) => words.selections.any((chosen) => !chosen.isCollapsed));

/// Touches the chapter where nothing on it is to be pressed, as a reader
/// does to bring the menu: its middle, or, where that is a button (the
/// middle of a short chapter on a wide screen), the nearest place above or
/// below that is not.
Future<void> touchPage(WidgetTester tester) async {
  final page = tester.getRect(find.byType(ChapterView));
  final pressable = [
    for (final element
        in find
            .byWidgetPredicate(
              (widget) =>
                  widget is ButtonStyleButton ||
                  widget is InkWell ||
                  widget is IconButton,
            )
            .hitTestable()
            .evaluate())
      tester.getRect(find.byElementPredicate((each) => each == element)),
  ];
  final at = [
    for (var step = 0; step < 10; step++)
      for (final way in [1, -1])
        page.center + Offset(0, way * step * page.height / 20),
  ].firstWhere((point) => !pressable.any((rect) => rect.contains(point)));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

/// Words on the screen, wherever they are written (a part of a paragraph
/// as well). (`integration_test/on_device.dart` has the same, for the
/// tests run on a device, which do not reach these helpers.)
Finder says(String words) => find.textContaining(words, findRichText: true);
