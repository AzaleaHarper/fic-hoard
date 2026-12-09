// How a wide window is used: cards two to a row from 1000 wide (one
// column under that), what is typed into no wider than is good to read,
// and the reader's lines about 66 letters long. In the letters a device
// has (`helpers/fonts.dart`): how much fits is a matter of how wide words
// are.

import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:fic_hoard/presentation/shared/site_look.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';
import '../helpers/reader_screens.dart';
import '../helpers/screen_checks.dart';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUpAll(useDeviceFonts);

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
  });

  void useWindow(WidgetTester tester, double width) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 900);
    addTearDown(tester.view.reset);
  }

  /// The left edges the hoard's cards start at.
  Set<double> columns(WidgetTester tester) => {
    for (final card in find.byType(FicCard).evaluate())
      tester.getTopLeft(find.byWidget(card.widget)).dx,
  };

  testWidgets('from 1000 wide the hoard is two cards to a row, the first '
      'on the left; the rest of the screen is one column', (tester) async {
    useWindow(tester, 1280);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

    expect(columns(tester), hasLength(2));
    final first = tester.getRect(find.byType(FicCard).at(0));
    final second = tester.getRect(find.byType(FicCard).at(1));
    expect(second.top, first.top, reason: 'side by side');
    expect(second.left, greaterThan(first.right));
    expect(
      tester.getSize(find.widgetWithText(TextField, 'Search your hoard')).width,
      lessThanOrEqualTo(760),
    );
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('a place with no cards keeps one column in the middle, its '
      'sections as wide as the column', (tester) async {
    useWindow(tester, 1280);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/account');

    final sections = [
      for (final section in find.byType(Section).evaluate())
        tester.getRect(find.byWidget(section.widget)),
    ];
    expect(sections, isNotEmpty);
    for (final section in sections) {
      expect(section.center.dx, moreOrLessEquals(640, epsilon: 1));
      expect(section.width, sections.first.width);
    }
  });

  testWidgets('a search that finds nothing keeps the box being typed in, '
      'and the width of the place', (tester) async {
    useWindow(tester, 1280);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    final box = find.widgetWithText(TextField, 'Search your hoard');
    final wide = tester.getRect(box);

    await tester.tap(box);
    await tester.pump();
    final field = tester.state<EditableTextState>(find.byType(EditableText));
    for (final typed in ['z', 'zz', 'zzq']) {
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: typed,
          selection: TextSelection.collapsed(offset: typed.length),
        ),
      );
      await tester.pumpAndSettle();
    }

    expect(find.byType(FicCard), findsNothing, reason: 'nothing matches');
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(field),
      reason: 'the same box, not one made again',
    );
    expect(field.widget.focusNode.hasFocus, isTrue);
    expect(field.textEditingValue.text, 'zzq');
    expect(tester.getRect(box), wide);
  });

  for (final (width, print, over) in [
    (412.0, 1.3, false),
    (320.0, 1.3, false),
    (412.0, 1.6, true),
    (412.0, 2.0, true),
    (320.0, 2.0, true),
  ]) {
    testWidgets('in print $print times the usual on a phone $width wide, a '
        'card is whole: its squares have grown with the print, and its '
        'title has room for its words '
        '(${over ? 'under them' : 'beside them'})', (tester) async {
      useWindow(tester, width);
      tester.platformDispatcher.textScaleFactorTestValue = print;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final stocked = FakeHoard();
      await pumpApp(
        tester,
        hoard: stocked,
        store: await realShapedPhone(stocked),
        location: '/hoard',
      );

      final card = find.byType(FicCard).first;
      await reveal(tester, card);
      final squares = tester.getRect(
        find.descendant(of: card, matching: find.byType(SiteSquares)),
      );
      final title = tester.getRect(
        find.descendant(
          of: card,
          matching: find.textContaining('the kettle is always on'),
        ),
      );
      if (over) {
        // (All three in one row, over the title.)
        expect(squares.size, Size(3 * 30 * print + 2 * 3, 30 * print));
        expect(title.top, greaterThan(squares.bottom));
        expect(title.left, squares.left);
      } else {
        // (Two squares to a row and the gap between them.)
        expect(squares.width, 2 * 30 * print + 3);
        expect(title.left, greaterThan(squares.right));
      }
      // Seven letters of its own print across, at the least.
      expect(title.width, greaterThan(7 * 16 * print));
      expect(title.right, lessThanOrEqualTo(tester.getRect(card).right));
      expect(wrongOnScreen(tester), isEmpty);
    });
  }

  testWidgets('under 1000 wide it is one column', (tester) async {
    useWindow(tester, 960);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

    expect(columns(tester), hasLength(1));
  });

  testWidgets('what is typed into on Account is no wider than is good to '
      'read, in a wide window', (tester) async {
    useWindow(tester, 1280);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/account');

    await reveal(tester, find.widgetWithText(TextField, 'New password'));
    for (final box in ['Name for a new token', 'Current password']) {
      await reveal(tester, find.widgetWithText(TextField, box));
      expect(
        tester.getSize(find.widgetWithText(TextField, box)).width,
        lessThanOrEqualTo(readableWidth),
        reason: box,
      );
    }
  });

  testWidgets("in a wide window the reader's lines are about 66 letters "
      'long', (tester) async {
    useWindow(tester, 1280);
    await showReaderView(tester);

    // The longest paragraph's lines, all but its last (which ends where
    // the paragraph does).
    final paragraph = tester
        .renderObjectList<RenderParagraph>(find.byType(RichText))
        .reduce(
          (a, b) => a.text.toPlainText().length >= b.text.toPlainText().length
              ? a
              : b,
        );
    // The paragraph set again as it is drawn, to count the letters of
    // each line.
    final set = TextPainter(
      text: paragraph.text,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout(maxWidth: paragraph.size.width);
    addTearDown(set.dispose);
    final lines = set.computeLineMetrics();
    expect(lines.length, greaterThan(2), reason: 'a paragraph of lines');
    final perLine = [
      for (final line in lines.take(lines.length - 1))
        () {
          final at = set.getPositionForOffset(Offset(1, line.baseline));
          final range = set.getLineBoundary(at);
          return range.end - range.start;
        }(),
    ];
    final average = perLine.reduce((a, b) => a + b) / perLine.length;
    expect(average, inInclusiveRange(55, 75), reason: '$perLine');
  });
}
