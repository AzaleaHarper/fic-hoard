// A writer's own colours, drawn on whatever paper the reader chose.

import 'package:fic_hoard/domain/reader/readable.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('black on white is 21 to 1, and a colour on itself 1 to 1', () {
    expect(contrastOf(0x000000, 0xFFFFFF), closeTo(21, 0.01));
    expect(contrastOf(0xB3261E, 0xB3261E), 1);
  });

  test('a colour that can be read is drawn as the writer chose it', () {
    expect(readableOn(0xB3261E, 0xFBF7EF), 0xB3261E); // red on cream
    expect(readableOn(0xFFD54F, 0x1B1730), 0xFFD54F); // amber on night
  });

  test('one that cannot is made lighter or darker, its hue kept, only as '
      'far as it takes', () {
    // Red on the dark paper: 2.65 to 1 as the writer chose it.
    final red = readableOn(0xB3261E, 0x1B1730);
    expect(contrastOf(red, 0x1B1730), inInclusiveRange(4.5, 4.7));
    expect((red >> 16) & 0xFF, greaterThan(red & 0xFF), reason: 'still red');
    expect((red >> 16) & 0xFF, greaterThan((red >> 8) & 0xFF));

    // Pale yellow on cream: darker.
    final yellow = readableOn(0xFFF59D, 0xFBF7EF);
    expect(contrastOf(yellow, 0xFBF7EF), greaterThanOrEqualTo(4.5));
    expect((yellow >> 16) & 0xFF, greaterThan(yellow & 0xFF));
  });

  test('every colour, on every paper, can be read', () {
    final colours = [
      0x000000, 0x000080, 0x8B0000, 0x006400, 0x4B0082, 0x808080, //
      0xFFFFFF, 0xFFFF00, 0xFFC0CB, 0x00FFFF, 0xFF0000, 0x0000FF,
    ];
    for (final paper in Paper.values) {
      for (final dark in [true, false]) {
        final ground = PaperColours.of(paper, phoneIsDark: dark).paper;
        for (final colour in colours) {
          expect(
            contrastOf(readableOn(colour, ground), ground),
            greaterThanOrEqualTo(4.5),
            reason:
                '${colour.toRadixString(16)} on ${paper.name} '
                '(${dark ? 'dark' : 'light'} phone)',
          );
        }
      }
    }
    // And on a ground halfway between black and white.
    expect(
      contrastOf(readableOn(0x777777, 0x777777), 0x777777),
      greaterThanOrEqualTo(4.5),
    );
  });
}
