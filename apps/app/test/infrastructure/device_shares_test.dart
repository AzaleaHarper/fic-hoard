// What the app's Android code keeps of a share, as the app takes it.

import 'package:fic_hoard/infrastructure/device_shares.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.fichoard/share');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'what the phone holds is taken as it is, and asked for by name',
    () async {
      final asked = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        asked.add(call.method);
        return 'A Study in Rain https://archiveofourown.org/works/2';
      });

      expect(
        await const DeviceShares().take(),
        'A Study in Rain https://archiveofourown.org/works/2',
      );
      expect(asked, ['take']);
    },
  );

  test('a phone that holds nothing: nothing', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => null);

    expect(await const DeviceShares().take(), isNull);
  });

  test('the phone saying something was shared is passed on, and nothing '
      'else it says is', () async {
    var told = 0;
    const DeviceShares().listen(() => told++);
    Future<void> phoneSays(String method) => messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method)),
      (_) {},
    );

    await phoneSays('shared');
    expect(told, 1);

    await phoneSays('something else');
    expect(told, 1);
  });

  test('only an Android phone delivers shares this way', () {
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        sharedLinksHere(),
        platform == TargetPlatform.android ? isA<DeviceShares>() : isNull,
        reason: platform.name,
      );
    }
  }, skip: kIsWeb ? 'a browser is given a shared link as an address' : null);
}
