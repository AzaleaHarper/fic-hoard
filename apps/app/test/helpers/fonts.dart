import 'dart:io';

import 'package:flutter/services.dart';

/// Gives the tests of a file the letters a device has. Without them a
/// test draws every letter as a box as wide as it is tall: nothing is as
/// wide as a reader sees it, and what fits on a phone does not fit there.
///
/// For a file whose tests are about how things look or where they sit.
/// Called in `setUpAll`: the letters are there for every test of the file.
Future<void> useDeviceFonts() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  Future<ByteData> font(String file) async =>
      ByteData.sublistView(await File('$fonts/$file').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(font('Roboto-$weight.ttf'));
  }
  await roboto.load();
  // A code shown once is set in the device's fixed-width letters, which
  // a test has none of: here it is drawn in the letters there are, so
  // that a picture shows where it sits and how it wraps.
  await (FontLoader('monospace')..addFont(font('Roboto-Regular.ttf'))).load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(font('MaterialIcons-Regular.otf'))).load();
}
