// A picture of every screen, as the app really draws it: light and dark, on
// a phone and in a wide window. Written to build/screens/ for a person to
// look at; nothing is compared.
//
// And, since here each screen is in the letters a reader sees it in, what
// would look wrong to them is looked for (`helpers/screen_checks.dart`):
// words that do not fit, stray words, a picture nothing describes.
//
// Run with:  flutter test test/pictures_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fonts.dart';
import 'helpers/pump_app.dart';
import 'helpers/screen_checks.dart';
import 'helpers/screens.dart';

void main() {
  // Tests draw every letter as a box unless given the fonts a device has.
  setUpAll(useDeviceFonts);

  for (final MapEntry(key: name, value: show) in screens.entries) {
    for (final brightness in Brightness.values) {
      for (final device in devices.keys) {
        testWidgets('$name (${brightness.name}, $device)', (tester) async {
          useDevice(device, pixelRatio: 1.5);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );

          await show(tester);
          // The pictures in the app are read from disk, which no frame
          // waits for: wait for each, then draw once more.
          await tester.runAsync(() async {
            for (final element in find.byType(Image).evaluate()) {
              await precacheImage((element.widget as Image).image, element);
            }
          });
          await tester.pumpAndSettle();
          expect(
            find.text(screenSays[name]!, findRichText: true),
            findsWidgets,
            reason: 'not the screen named "$name"',
          );
          expect(wrongOnScreen(tester), isEmpty);

          final view = tester.binding.renderViews.single;
          final layer = view.debugLayer! as OffsetLayer;
          final png = await tester.runAsync(() async {
            final image = await layer.toImage(view.paintBounds);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            image.dispose();
            return data!.buffer.asUint8List();
          });
          final file = name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-');
          File('build/screens/$device-${brightness.name}/$file.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!);
        });
      }
    }
  }
}
