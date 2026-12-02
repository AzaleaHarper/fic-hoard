// What shows a web page inside an app on an Android phone, as the app's
// own Android code says it. (Nothing of this is asked in a browser, where
// the app has no reader: these run where a phone's code would answer.)
@TestOn('vm')
library;

import 'package:fic_hoard/infrastructure/reader/web_view_part_here.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('what the phone says shows a web page inside an app', () {
    test('is the part its store knows, at the version that leads', () {
      final part = webViewPartFrom({
        'package': 'com.google.android.webview',
        'version': '124.0.6367.123',
      })!;

      expect(part.package, 'com.google.android.webview');
      expect(part.version, 124);
      expect(part.tooOld, isFalse);
    });

    test('may be the browser, on a phone where that does it', () {
      final part = webViewPartFrom({
        'package': 'com.android.chrome',
        'version': '69.0.3497.100',
      })!;

      expect(part.package, 'com.android.chrome');
      expect(part.version, 69);
      expect(part.tooOld, isTrue);
    });

    test('with no version that can be read is tried: it is not called '
        'old', () {
      for (final version in [null, '', 'beta', 7, '-3.1', 'v124']) {
        final part = webViewPartFrom({
          'package': 'com.google.android.webview',
          'version': version,
        })!;

        expect(part.version, 0, reason: '$version');
        expect(part.tooOld, isFalse, reason: '$version');
      }
    });

    test('with a name no store would know is Android’s own: the name '
        'goes into a link', () {
      for (final package in [
        null,
        '',
        7,
        'webview',
        'com.example/../x',
        'com.example&referrer=x',
        'com.example webview',
      ]) {
        expect(
          webViewPartFrom({'package': package, 'version': '90.0'})!.package,
          'com.google.android.webview',
          reason: '$package',
        );
      }
    });

    test('is nothing when the phone names none', () {
      expect(webViewPartFrom(null), isNull);
      expect(webViewPartFrom('com.google.android.webview'), isNull);
    });
  });

  group('asked of the app’s own Android code', () {
    const channel = MethodChannel('app.fichoard/site');
    final asked = <String>[];

    void answers(Future<Object?> Function() answer) {
      TestWidgetsFlutterBinding.ensureInitialized();
      asked.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) {
            asked.add(call.method);
            return answer();
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
    }

    test('it is what the phone has now', () async {
      answers(
        () async => {'package': 'com.android.chrome', 'version': '69.0.1'},
      );

      final part = await webViewPartHere();

      expect(asked, ['webView']);
      expect(part?.version, 69);
      expect(part?.package, 'com.android.chrome');
    });

    test('where nothing answers (this is not Android) there is no such '
        'part', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      expect(await webViewPartHere(), isNull);
    });

    test('where the phone will not say, there is none to call old', () async {
      answers(() async => throw PlatformException(code: 'no'));

      expect(await webViewPartHere(), isNull);
    });
  });
}
