// What a phone or a computer does: in a browser these ways do not exist.
@TestOn('vm')
library;

// Saving a file of the reader's: where the app can, and where it cannot.

import 'dart:io';

import 'package:fic_hoard/application/files.dart';
import 'package:fic_hoard/infrastructure/save_file.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// The computer's "save as" box, with a reader who chooses [path].
class _SaveBox extends FileSelectorPlatform with MockPlatformInterfaceMixin {
  String? path;
  String? suggested;
  List<XTypeGroup>? offered;

  @override
  Future<FileSaveLocation?> getSaveLocation({
    List<XTypeGroup>? acceptedTypeGroups,
    SaveDialogOptions options = const SaveDialogOptions(),
  }) async {
    offered = acceptedTypeGroups;
    suggested = options.suggestedName;
    return path == null ? null : FileSaveLocation(path!);
  }
}

void main() {
  late _SaveBox box;
  late Directory folder;

  setUp(() {
    FileSelectorPlatform.instance = box = _SaveBox();
    folder = Directory.systemTemp.createTempSync('fic-hoard-save');
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  group('on a computer', () {
    test('the reader is asked where, and the file is put there', () async {
      box.path = '${folder.path}/kept.json';

      final saved = await saveFileAs(
        name: 'fic-hoard-export.json',
        text: '{"user": "Ünïcode"}',
      );

      expect(saved, isTrue);
      expect(box.suggested, 'fic-hoard-export.json');
      expect(box.offered!.single.extensions, ['json']);
      expect(File(box.path!).readAsStringSync(), '{"user": "Ünïcode"}');
    });

    test('a reader who chooses nowhere has nothing saved', () async {
      final saved = await saveFileAs(name: 'fic-hoard-export.json', text: '{}');

      expect(saved, isFalse);
      expect(folder.listSync(), isEmpty);
    });
  });

  group('the way to save', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    for (final platform in [
      TargetPlatform.linux,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    ]) {
      test('on ${platform.name} is the "save as" box', () {
        debugDefaultTargetPlatformOverride = platform;

        expect(saveFileHere(), saveFileAs);
      });
    }

    test('on android is the phone\'s own "save to" screen', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      expect(saveFileHere(), saveWithDevice);
    });

    test('on iOS there is none yet', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      expect(saveFileHere(), isNull);
    });
  });

  group('the phone\'s own "save to" screen', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('app.fichoard/files');
    late List<MethodCall> asked;

    /// The phone, with a reader who does [what] on the screen.
    void phone(Future<Object?> Function() what) {
      asked = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) {
            asked.add(call);
            return what();
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
    }

    test(
      'is given the name and what to write, and says it was saved',
      () async {
        phone(() async => true);

        expect(
          await saveWithDevice(name: 'mine.json', text: '{"a":1}'),
          isTrue,
        );
        expect(asked.single.method, 'save');
        expect(asked.single.arguments, {
          'name': 'mine.json',
          'text': '{"a":1}',
        });
      },
    );

    test('closed without choosing a place: not saved, and no error', () async {
      phone(() async => false);

      expect(await saveWithDevice(name: 'mine.json', text: '{}'), isFalse);
    });

    test('a place that could not be written to is a file not saved', () async {
      phone(() async => throw PlatformException(code: 'not_saved'));

      await expectLater(
        saveWithDevice(name: 'mine.json', text: '{}'),
        throwsA(isA<FileNotSaved>()),
      );
    });
  });
}
