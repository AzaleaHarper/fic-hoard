// The typefaces the reader view comes with: that each is there, whole,
// under its licence, and really has the weights and the italic the reader
// is offered.

@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/presentation/reader/reader_fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_reader.dart';

const _folder = 'assets/reader-fonts';

/// How wide a line is in [font], set as [style] says.
double _width(ReaderFont font, TextStyle style) {
  final line = TextPainter(
    text: TextSpan(
      text: 'The quick brown fox jumps over the lazy dog',
      style: style.copyWith(fontFamily: font.family, fontSize: 40),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  addTearDown(line.dispose);
  return line.width;
}

/// A line in the typeface registered as [family], set as [style] says, as
/// the dots it is drawn with.
Future<Uint8List> _drawn(String? family, TextStyle style) async {
  final line = TextPainter(
    text: TextSpan(
      text: 'Hamburgefonstiv 0O1lI agq',
      style: TextStyle(
        fontFamily: family,
        fontSize: 40,
        color: const Color(0xFF000000),
      ).merge(style),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final recorder = ui.PictureRecorder();
  line.paint(Canvas(recorder), const Offset(10, 10));
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    line.width.ceil() + 20,
    line.height.ceil() + 20,
  );
  final dots = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  picture.dispose();
  line.dispose();
  return dots;
}

/// How much ink [dots] has in it.
int _ink(Uint8List dots) {
  var ink = 0;
  for (var at = 3; at < dots.length; at += 4) {
    ink += dots[at];
  }
  return ink;
}

/// The family that is [file] of [font] and nothing else: what a line
/// looks like when it is drawn from that file for certain.
String _only(ReaderFont font, String file) => 'only ${font.key}/$file';

/// The lightest and the heaviest a variable typeface file can be drawn:
/// its weight axis, read from the file's own table of them. Null: the
/// file is of one weight.
(int, int)? _weightsIn(File file) {
  final bytes = ByteData.sublistView(file.readAsBytesSync());
  final tables = bytes.getUint16(4);
  for (var at = 12; at < 12 + tables * 16; at += 16) {
    final tag = ascii.decode(bytes.buffer.asUint8List(at, 4));
    if (tag != 'fvar') continue;
    final table = bytes.getUint32(at + 8);
    final axes = table + bytes.getUint16(table + 4);
    final count = bytes.getUint16(table + 8);
    final size = bytes.getUint16(table + 10);
    for (var axis = 0; axis < count; axis++) {
      final start = axes + axis * size;
      if (ascii.decode(bytes.buffer.asUint8List(start, 4)) != 'wght') continue;
      double fixed(int offset) => bytes.getInt32(start + offset) / 65536;
      return (fixed(4).round(), fixed(12).round());
    }
  }
  return null;
}

void main() {
  final bundled = ReaderFont.values.where((font) => font.family != null);

  setUpAll(() async {
    await loadReaderFonts();
    // Each file again as a family of its own.
    for (final font in bundled) {
      for (final file in ReaderFonts.files[font]!) {
        final bytes = File(ReaderFonts.asset(font, file)).readAsBytesSync();
        await (FontLoader(
          _only(font, file),
        )..addFont(Future.syncValue(ByteData.sublistView(bytes)))).load();
      }
    }
  });

  test('every file is the one its maker published', () {
    final sums = {
      for (final line in File('$_folder/SHA256SUMS').readAsLinesSync())
        line.substring(66): line.substring(0, 64),
    };
    final there = Directory(_folder)
        .listSync(recursive: true)
        .whereType<File>()
        .map((file) => file.path.substring(_folder.length + 1))
        .where((path) => path.contains('/'))
        .toSet();

    expect(there, sums.keys.toSet(), reason: 'a file added or gone');
    for (final MapEntry(key: path, value: sum) in sums.entries) {
      expect(
        '${sha256.convert(File('$_folder/$path').readAsBytesSync())}',
        sum,
        reason: path,
      );
    }
  });

  test("every typeface offered has its files, its folder among the app's "
      'own, and nothing is there that is not offered', () {
    final declared = File('pubspec.yaml')
        .readAsLinesSync()
        .map((line) => line.trim())
        .where((line) => line.startsWith('- $_folder/'))
        .map((line) => line.substring('- $_folder/'.length, line.length - 1))
        .toSet();

    expect(declared, {for (final font in bundled) font.key});
    expect(
      Directory(_folder)
          .listSync()
          .whereType<Directory>()
          .map((folder) => folder.uri.pathSegments.reversed.skip(1).first),
      unorderedEquals(declared),
    );
    for (final font in bundled) {
      final files = ReaderFonts.files[font]!;
      expect(files, isNotEmpty, reason: font.key);
      expect(
        Directory('$_folder/${font.key}')
            .listSync()
            .map((file) => file.uri.pathSegments.last)
            .where((name) => name != 'OFL.txt'),
        unorderedEquals(files),
        reason: font.key,
      );
    }
    expect(ReaderFonts.files[ReaderFont.phone], isEmpty);
    expect(ReaderFonts.files.keys, unorderedEquals(ReaderFont.values));
  });

  test('every typeface comes with the open licence it is under', () {
    for (final font in bundled) {
      final licence = File(ReaderFonts.licence(font)).readAsStringSync();

      expect(licence, contains('SIL Open Font License'), reason: font.key);
      expect(licence, contains('Version 1.1'), reason: font.key);
      expect(licence, contains('Copyright'), reason: font.key);
    }
  });

  test(
    "the licences are among the app's own, under each typeface's name",
    () async {
      ReaderFonts.license();
      ReaderFonts.license();

      final licences = await LicenseRegistry.licenses
          .where(
            (entry) => entry.packages.any(
              (name) => bundled.any((font) => font.family == name),
            ),
          )
          .toList();

      expect(
        licences.expand((entry) => entry.packages),
        unorderedEquals([for (final font in bundled) font.family]),
      );
      for (final entry in licences) {
        expect(
          entry.paragraphs.map((paragraph) => paragraph.text).join('\n'),
          contains('SIL Open Font License'),
        );
      }
    },
  );

  test('every weight a typeface is offered in is one its files have', () {
    for (final font in bundled) {
      for (final name in ReaderFonts.files[font]!) {
        final range = _weightsIn(File(ReaderFonts.asset(font, name)));
        // (OpenDyslexic comes as a file for each weight; every other
        // typeface as one file drawn at any weight.)
        if (font == ReaderFont.openDyslexic) continue;
        expect(range, isNotNull, reason: '$name has no weights to choose');
        final (lightest, heaviest) = range!;

        expect(
          font.weights.every((w) => w >= lightest && w <= heaviest),
          isTrue,
          reason:
              '$name is drawn from $lightest to $heaviest, and is '
              'offered in ${font.weights}',
        );
        // Bold in the text is 700, or 900 over text that is bold already
        // where the face goes that far: never past what it has.
        expect(heaviest, greaterThanOrEqualTo(700), reason: name);
      }
    }
    // The one face that comes as a file for each weight has those two.
    expect(ReaderFont.openDyslexic.weights, [400, 700]);
  });

  test('each weight offered is drawn as itself: a heavier one has more ink '
      'in it', () async {
    for (final font in bundled) {
      final inks = [
        for (final weight in font.weights)
          _ink(
            await _drawn(
              font.family,
              TextStyle(fontWeight: FontWeight.values[weight ~/ 100 - 1]),
            ),
          ),
      ];

      for (var at = 1; at < inks.length; at++) {
        expect(
          inks[at],
          greaterThan(inks[at - 1] * 1.03),
          reason:
              '${font.family} at ${font.weights[at]} against '
              '${font.weights[at - 1]}: $inks',
        );
      }
    }
  });

  test('bold and italic are drawn from the files made for them, never by '
      'the phone thickening or leaning the plain letters', () async {
    const bold = TextStyle(fontWeight: FontWeight.w700);
    for (final font in bundled) {
      final files = ReaderFonts.files[font]!;
      String file({required bool bold, required bool italic}) =>
          files.singleWhere(
            (file) =>
                file.contains('Bold') == bold &&
                file.contains('Italic') == italic,
          );
      // A face in one file for all its weights is asked for the weight;
      // a face with a file for each is that file.
      final byWeight = files.length == 2;
      final upright = file(bold: false, italic: false);
      final leaning = file(bold: false, italic: true);
      const italic = TextStyle(fontStyle: FontStyle.italic);
      final asItalic = await _drawn(font.family, italic);

      expect(
        asItalic,
        await _drawn(_only(font, leaning), const TextStyle()),
        reason: '${font.family}: italic is not its italic file',
      );
      expect(
        asItalic,
        isNot(await _drawn(_only(font, upright), italic)),
        reason: '${font.family}: its italic is its upright leant over',
      );
      expect(
        await _drawn(font.family, bold),
        byWeight
            ? await _drawn(_only(font, upright), bold)
            : await _drawn(
                _only(font, file(bold: true, italic: false)),
                const TextStyle(),
              ),
        reason: '${font.family}: bold is not its own bold',
      );
      expect(
        await _drawn(font.family, bold.merge(italic)),
        byWeight
            ? await _drawn(_only(font, leaning), bold)
            : await _drawn(
                _only(font, file(bold: true, italic: true)),
                const TextStyle(),
              ),
        reason: '${font.family}: bold italic is not its own bold italic',
      );
      expect(
        await _drawn(font.family, bold),
        isNot(await _drawn(font.family, const TextStyle())),
        reason: '${font.family}: bold is no different',
      );
    }
  });

  test('each is its own face: no two set a line the same', () {
    final widths = {
      for (final font in bundled) font.family: _width(font, const TextStyle()),
    };

    expect(widths.values.toSet(), hasLength(widths.length), reason: '$widths');
  });

  test('the face code is set in gives every letter the same width', () {
    double of(String text) {
      final line = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontFamily: ReaderFonts.code.family, fontSize: 40),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      addTearDown(line.dispose);
      return line.width;
    }

    expect(of('iiiiiiii'), of('MMMMMMMM'));
  });

  group('the typefaces to choose from', () {
    test('have Atkinson Hyperlegible among them, and more than one of the '
        'faces of printed books', () {
      expect(
        ReaderFont.values.map((font) => font.family),
        contains('Atkinson Hyperlegible Next'),
      );
      expect(
        ReaderFont.values.where((font) => font.kind == FontKind.serif),
        hasLength(greaterThan(1)),
      );
    });

    test('are each of one kind, with every kind having one', () {
      expect(
        ReaderFont.values.map((font) => font.kind).toSet(),
        FontKind.values.toSet(),
      );
    });

    test('are kept under names that are never the same', () {
      expect(
        ReaderFont.values.map((font) => font.key).toSet(),
        hasLength(ReaderFont.values.length),
      );
    });
  });
}
