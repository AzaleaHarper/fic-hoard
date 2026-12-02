// How the reader has the text set: what can be chosen, and how a choice
// is kept between one reading and the next.

import 'dart:convert';
import 'dart:math' as math;

import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:flutter_test/flutter_test.dart';

/// How much lighter or darker one colour is than another, as WCAG counts
/// it: 4.5 and over is text anyone can read.
double _contrast(int one, int other) {
  double light(int colour) {
    double part(int shift) {
      final value = ((colour >> shift) & 0xFF) / 255;
      return value <= 0.03928
          ? value / 12.92
          : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * part(16) + 0.7152 * part(8) + 0.0722 * part(0);
  }

  final (a, b) = (light(one), light(other));
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}

void main() {
  group('the look of the text', () {
    test('is, until the reader says otherwise, a face made to be easy to '
        'read at a size to read, on paper that follows the phone', () {
      const look = TextLook();

      expect(look.font, ReaderFont.atkinson);
      expect(look.font.kind, FontKind.clear);
      expect(
        (look.size, look.weight, look.spacing, look.margin),
        (18, 400, 1.55, 22),
      );
      expect(
        (look.paper, look.justified, look.colours),
        (Paper.phone, false, true),
      );
    });

    test('comes back as it was kept', () {
      for (final look in [
        const TextLook(),
        const TextLook(
          paper: Paper.black,
          font: ReaderFont.openDyslexic,
          size: 32,
          weight: 700,
          spacing: 2,
          margin: 40,
          justified: true,
          colours: false,
        ),
        for (final font in ReaderFont.values) TextLook(font: font),
        for (final paper in Paper.values) TextLook(paper: paper),
      ]) {
        final kept =
            jsonDecode(jsonEncode(look.toJson())) as Map<String, dynamic>;

        expect(TextLook.fromJson(kept), look);
      }
    });

    test('kept by the app there was before, comes back the same: its three '
        'typefaces are not there now, so the usual one is used', () {
      // The keys and values of the Android app this one replaces.
      final old = TextLook.fromJson(const {
        'theme': 'sepia',
        'font': 'sans',
        'size': 20,
        'weight': 500,
        'spacing': 1.75,
        'margin': 40,
        'justify': true,
        'colours': false,
      });

      expect(
        old,
        const TextLook(
          paper: Paper.sepia,
          size: 20,
          weight: 500,
          spacing: 1.75,
          margin: 40,
          justified: true,
          colours: false,
        ),
      );
    });

    test('with anything in it that is not a choice is the usual there', () {
      expect(TextLook.fromJson(const {}), const TextLook());
      expect(
        TextLook.fromJson(const {
          'theme': 'neon',
          'font': 'comic-sans',
          'size': 'huge',
          'weight': 450,
          'spacing': 9,
          'margin': 23,
          'justify': 'yes',
          'colours': null,
        }),
        const TextLook(),
      );
      expect(TextLook.fromJson(const {'size': 4}).size, 13);
      expect(TextLook.fromJson(const {'size': 400}).size, 32);
      expect(TextLook.fromJson(const {'spacing': 2}).spacing, 2);
    });

    test('a weight a typeface is not drawn in is the nearest it has, the '
        'heavier of two as near', () {
      expect(ReaderFont.lora.nearest(300), 400);
      expect(ReaderFont.openDyslexic.nearest(300), 400);
      expect(ReaderFont.openDyslexic.nearest(500), 400);
      expect(ReaderFont.openDyslexic.nearest(700), 700);
      expect(ReaderFont.literata.nearest(300), 300);
      expect(
        const TextLook(weight: 300).but(font: ReaderFont.lora).weight,
        400,
      );
      expect(
        const TextLook(font: ReaderFont.lora).but(weight: 300).weight,
        400,
      );
      expect(
        TextLook.fromJson(const {'font': 'opendyslexic', 'weight': 500}).weight,
        400,
      );
      for (final font in ReaderFont.values) {
        expect(font.weights, contains(400), reason: font.key);
        expect(font.weights, contains(700), reason: font.key);
        expect(TextLook.weights, containsAll(font.weights), reason: font.key);
      }
    });

    test('a size is never past the smallest or the largest', () {
      expect(const TextLook().but(size: 2).size, TextLook.smallest);
      expect(const TextLook().but(size: 200).size, TextLook.largest);
    });

    test('changing one thing leaves the rest', () {
      const look = TextLook(
        paper: Paper.dusk,
        font: ReaderFont.inter,
        size: 20,
        weight: 500,
        spacing: 1.75,
        margin: 12,
        justified: true,
        colours: false,
      );

      expect(look.but(), look);
      expect(look.but(size: 21), isNot(look));
      expect(look.but(size: 21).but(size: 20), look);
      expect(look.but(colours: true).but(colours: false), look);
      expect(look.but(justified: false).but(justified: true), look);
      expect(look.hashCode, look.but().hashCode);
    });
  });

  group('the papers', () {
    test('are each kept under the name the app before this kept them', () {
      expect(Paper.values.map((paper) => paper.key), [
        'system',
        'light',
        'sepia',
        'dark',
        'black',
      ]);
    });

    test('matching the phone is paper by day and dusk by night', () {
      expect(
        PaperColours.of(Paper.phone, phoneIsDark: false).paper,
        PaperColours.of(Paper.paper, phoneIsDark: true).paper,
      );
      expect(
        PaperColours.of(Paper.phone, phoneIsDark: true).paper,
        PaperColours.of(Paper.dusk, phoneIsDark: false).paper,
      );
    });

    test('every ink on every paper can be read by anyone (4.5 to 1)', () {
      for (final paper in Paper.values) {
        for (final dark in [true, false]) {
          final colours = PaperColours.of(paper, phoneIsDark: dark);

          for (final (name, ink) in [
            ('ink', colours.ink),
            ('quiet', colours.quiet),
            ('link', colours.link),
          ]) {
            expect(
              _contrast(ink, colours.paper),
              greaterThanOrEqualTo(4.5),
              reason: '$name on ${paper.name}',
            );
          }
          expect(
            colours.dark,
            _contrast(colours.paper, 0xFFFFFF) > _contrast(colours.paper, 0),
            reason: paper.name,
          );
        }
      }
    });
  });
}
