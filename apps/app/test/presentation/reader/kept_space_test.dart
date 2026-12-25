// The spaces a writer kept, as the reader view draws them: an empty line
// between two scenes, a line set in from the edge.
//
// What the chapter reader makes of a page's markup is told in
// test/infrastructure/reader/chapter_reader_test.dart ("a space its writer
// kept at the start of a line is there"). Here the same blocks are made by
// hand and drawn, so that the view cannot quietly take the spaces off
// again.

import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_reader.dart';
import '../../helpers/reader_screens.dart';

Chapter _chapter(List<Block> text) => Chapter(
  site: 'ao3',
  title: 'A Study in Rain',
  authors: const ['someone'],
  here: 3,
  of: 12,
  parts: [ChapterPart(title: 'Chapter 3: Rain', text: text)],
);

void main() {
  setUpAll(loadReaderFonts);

  testWidgets('a paragraph of only a no-break space is drawn as an empty '
      'line: the scene after it begins one line, and the room after a '
      'paragraph, lower', (tester) async {
    double between() =>
        tester.getRect(says('The second scene.')).top -
        tester.getRect(says('The first scene.')).bottom;

    await showReaderView(
      tester,
      chapter: _chapter(const [
        Paragraph([Words('The first scene.')]),
        Paragraph([Words('The second scene.')]),
      ]),
    );
    final room = between();
    final line = tester.getRect(says('The first scene.')).height;
    expect(room, greaterThan(0));
    expect(line, greaterThan(0));

    await showReaderView(
      tester,
      chapter: _chapter(const [
        Paragraph([Words('The first scene.')]),
        Paragraph([Words('\u00a0')]),
        Paragraph([Words('The second scene.')]),
      ]),
    );
    expect(between(), closeTo(room + line + room, 0.01));
  });

  testWidgets('a line set in with no-break spaces begins further in than '
      'the line above it', (tester) async {
    await showReaderView(
      tester,
      chapter: _chapter(const [
        Paragraph([Words('Low water at ten past six.')]),
        Paragraph([Words('\u00a0\u00a0\u00a0\u00a0Seven posts to the bar.')]),
      ]),
    );

    // Where the first letter of [words] is drawn: its left edge from the
    // screen's, and its width.
    (double, double) firstLetter(String words) {
      final drawn = tester.renderObject<RenderParagraph>(says(words));
      final at = drawn.text.toPlainText().indexOf(words[0]);
      final box = drawn
          .getBoxesForSelection(
            TextSelection(baseOffset: at, extentOffset: at + 1),
          )
          .single;
      return (
        drawn.localToGlobal(Offset(box.left, 0)).dx,
        box.right - box.left,
      );
    }

    final (edge, letter) = firstLetter('Low water');
    final (setIn, _) = firstLetter('Seven posts');
    // (Four spaces are wider than one letter in any typeface the reader
    // has.)
    expect(letter, greaterThan(0));
    expect(setIn, greaterThan(edge + letter));
  });
}
