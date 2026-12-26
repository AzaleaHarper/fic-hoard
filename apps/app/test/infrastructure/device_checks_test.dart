// The checks the app has Android make, as they are asked for and as the
// phone asks for them. (The Android side of it is tried on a phone by the
// device tests.)
import 'package:fic_hoard/application/updates/fic_check.dart';
import 'package:fic_hoard/application/updates/fic_reader.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/device_checks.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_checks.dart';
import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/fics.dart';

class _Reader implements FicReader {
  void Function() meanwhile = () {};

  @override
  Future<WebViewPart?> tooOld() async => null;

  @override
  Future<SitePage?> read(WorkId fic, {required bool Function() still}) async {
    meanwhile();
    return storyPage(longWay, here: 1);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.fichoard/checks');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<List<Object?>> asked;
  Object? answer;

  setUp(() {
    asked = [];
    answer = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add([call.method, call.arguments]);
      return answer;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    channel.setMethodCallHandler(null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('what the app asks of the phone, by its names', () async {
    final device = DeviceChecks();
    await device.keep(mobile: true);
    await device.stop();
    await device.openNotifySettings();
    await device.remember('new', after: 'old');
    await device.tell(
      title: 'title',
      lines: const ['line'],
      fics: const ['ao3:1'],
      told: 'told',
    );
    await DeviceChecks.ended(CheckEnd.more);
    await DeviceChecks.ended(null);
    expect(asked, [
      [
        'keep',
        {'mobile': true},
      ],
      ['stop', null],
      ['settings', null],
      [
        'remember',
        {'told': 'new', 'after': 'old'},
      ],
      [
        'tell',
        {
          'title': 'title',
          'lines': ['line'],
          'fics': ['ao3:1'],
          'told': 'told',
        },
      ],
      ['ended', 'more'],
      ['ended', null],
    ]);
  });

  test('what the phone answers', () async {
    final device = DeviceChecks();
    expect(await device.mayNotify(), isFalse);
    expect(await device.told(), isNull);
    expect(await device.takeTapped(), isNull);
    answer = true;
    expect(await device.mayNotify(), isTrue);
    expect(await device.askToNotify(), isTrue);
    answer = 'told';
    expect(await device.told(), 'told');
    answer = ['ao3:1', 'ffn:2'];
    expect(await device.takeTapped(), ['ao3:1', 'ffn:2']);
  });

  group('asked by the phone while the app is open', () {
    late FakeHoard hoard;
    late _Reader reader;
    late DeviceChecks device;
    var signedIn = true;
    var checked = 0;

    /// The phone calls [method]; what it is answered. Null: that there is
    /// nobody to do it.
    Future<Object?> phoneAsks(String method) async {
      Object? said;
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method)),
        (answer) =>
            said = answer == null ? null : channel.codec.decodeEnvelope(answer),
      );
      return said;
    }

    setUp(() async {
      hoard = FakeHoard();
      reader = _Reader();
      signedIn = true;
      checked = 0;
      final api = hoard.client(token: hoard.join('reader'));
      await api.observe([longWay]);
      await api.hoard(idOf(longWay));
      hoard.now = hoard.now.add(const Duration(days: 1));
      device = DeviceChecks()
        ..listen(onTapped: () {}, onChecked: () => checked++)
        ..checkWith(
          () => signedIn
              ? FicCheck(
                  fics: api,
                  catalogue: api,
                  store: MemoryStore(),
                  device: FakeChecks(),
                  reader: reader,
                  online: () async => true,
                  words: (_) => (title: '', lines: const []),
                  now: () => hoard.now,
                )
              : null,
        );
    });

    test('the app makes the check, says how it ended, and shows what it '
        'found', () async {
      expect(await phoneAsks('check'), 'done');
      expect(checked, 1);
    });

    test('the phone takes the time back: it is cut off', () async {
      reader.meanwhile = () => phoneAsks('cut');
      expect(await phoneAsks('check'), 'cut');
      reader.meanwhile = () {};
      expect(await phoneAsks('check'), 'done', reason: 'the next one is not');
    });

    test('nobody signed in: there is nobody to make it', () async {
      signedIn = false;
      expect(await phoneAsks('check'), isNull);
      expect(checked, 0);
    });

    test('a pressed notification is passed on', () async {
      var tapped = 0;
      device.listen(onTapped: () => tapped++, onChecked: () {});
      await phoneAsks('tapped');
      expect(tapped, 1);
    });
  });

  test('only an Android phone checks fics for a closed app', () {
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        checksHere(),
        platform == TargetPlatform.android ? isNotNull : isNull,
      );
    }
  }, skip: kIsWeb ? 'the app is a page in a browser' : null);
}
