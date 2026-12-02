// The link the app was opened with, as the app takes it from its Android
// code; and the phone's browser, asked for through the same.

import 'package:fic_hoard/infrastructure/device_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.fichoard/open');
  const link = 'https://archiveofourown.org/works/1234567/chapters/40';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('the link the phone holds is taken as it is, and asked for by '
      'name', () async {
    final asked = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add(call.method);
      return link;
    });

    expect(await const DeviceLinks().take(), link);
    expect(asked, ['take']);
  });

  test('a phone that holds no link: nothing', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => null);

    expect(await const DeviceLinks().take(), isNull);
  });

  test('the phone saying a link was opened is passed on, and nothing else '
      'it says is', () async {
    var told = 0;
    const DeviceLinks().listen(() => told++);
    Future<void> phoneSays(String method) => messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method)),
      (_) {},
    );

    await phoneSays('opened');
    expect(told, 1);

    await phoneSays('something else');
    expect(told, 1);
  });

  test(
    'going back to the app a link came from is asked of the phone',
    () async {
      final asked = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        asked.add(call.method);
        return true;
      });

      await const DeviceLinks().goBack();

      expect(asked, ['away']);
    },
  );

  test('the phone’s browser is asked for the page, by its address', () async {
    final asked = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add(call);
      return true;
    });

    await const DeviceLinks().openInBrowser(Uri.parse(link));

    expect(asked.single.method, 'browser');
    expect(asked.single.arguments, {'url': link});
  });

  test('a phone with no browser to take the page is a failure, said', () async {
    for (final answer in [false, null]) {
      messenger.setMockMethodCallHandler(channel, (call) async => answer);

      await expectLater(
        const DeviceLinks().openInBrowser(Uri.parse(link)),
        throwsA(isA<PlatformException>()),
        reason: '$answer',
      );
    }
  });

  test('only an Android phone hands links over this way', () {
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        openedLinksHere(),
        platform == TargetPlatform.android ? isA<DeviceLinks>() : isNull,
        reason: platform.name,
      );
    }
  }, skip: kIsWeb ? 'the app is a page in a browser' : null);
}
