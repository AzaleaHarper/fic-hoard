// What the Android app before this one kept, as this app takes it from its
// own Android code.

import 'dart:convert';

import 'package:fic_hoard/infrastructure/device_old_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.fichoard/before');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('what the phone holds of it is taken as it is, and removed when '
      'told', () async {
    final asked = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add(call.method);
      return call.method == 'take'
          ? {'server': 'https://hoard.example', 'reader.size': 20}
          : null;
    });

    expect(await const DeviceOldApp().take(), {
      'server': 'https://hoard.example',
      'reader.size': 20,
    });
    await const DeviceOldApp().forget();

    expect(asked, ['take', 'forget']);
  });

  group('what its pages kept for the server', () {
    test('is read in a page of that server by the names the web app '
        'used, and removed there with the copy of the sign-in', () async {
      final ran = <(Uri, String)>[];
      final old = DeviceOldApp(
        run: (origin, script) async {
          ran.add((origin, script));
          // As a web view gives it: the script's text, written out again.
          return jsonEncode(
            jsonEncode(['{"shelf":"reading"}', null, 'reader_on_ao3']),
          );
        },
      );

      final pages = await old.takePages(
        Uri.parse('https://hoard.example:8443/some/page'),
      );

      expect(pages, {
        'fichoard.prefs': '{"shelf":"reading"}',
        'fichoard.asked': null,
        'fichoard.ao3name': 'reader_on_ao3',
      });
      final (origin, script) = ran.single;
      expect(origin, Uri.parse('https://hoard.example:8443'));
      expect(
        script,
        contains('["fichoard.prefs","fichoard.asked","fichoard.ao3name"]'),
      );
      expect(
        script,
        contains(
          '["fichoard.token","fichoard.prefs","fichoard.asked",'
          '"fichoard.ao3name"]',
        ),
      );
      expect(script, contains('localStorage.removeItem'));
    });

    test('an answer written out once only is read too', () async {
      final old = DeviceOldApp(
        run: (_, _) async => jsonEncode(['a', 'b', 'c']),
      );

      expect(await old.takePages(Uri.parse('https://hoard.example')), {
        'fichoard.prefs': 'a',
        'fichoard.asked': 'b',
        'fichoard.ao3name': 'c',
      });
    });

    test('anything else that comes back is nothing kept', () async {
      for (final given in <Object?>[null, 7, '"null"', '[1]', true]) {
        final old = DeviceOldApp(run: (_, _) async => given);

        expect(
          await old.takePages(Uri.parse('https://hoard.example')),
          isEmpty,
          reason: '$given',
        );
      }
    });

    test('what is not text is not taken for text', () async {
      final old = DeviceOldApp(run: (_, _) async => '[1,{"a":2},"name"]');

      expect(await old.takePages(Uri.parse('https://hoard.example')), {
        'fichoard.prefs': null,
        'fichoard.asked': null,
        'fichoard.ao3name': 'name',
      });
    });
  });

  test('a phone that holds nothing of it: nothing', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => null);

    expect(await const DeviceOldApp().take(), isEmpty);
  });

  test('only an Android phone can have had it', () {
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        oldAppHere(),
        platform == TargetPlatform.android ? isA<DeviceOldApp>() : isNull,
        reason: platform.name,
      );
    }
  }, skip: kIsWeb ? 'the app is a page in a browser' : null);
}
