// What the Android app before this one kept, as this app takes it from its
// own Android code.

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
