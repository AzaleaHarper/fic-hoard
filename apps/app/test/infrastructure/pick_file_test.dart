// What a phone or a computer does: in a browser these ways do not exist.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:fic_hoard/application/files.dart';
import 'package:fic_hoard/infrastructure/pick_file.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// The device's file chooser, with a reader who chooses [file].
class _Chooser extends FileSelectorPlatform with MockPlatformInterfaceMixin {
  XFile? file;
  List<XTypeGroup>? offered;

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    offered = acceptedTypeGroups;
    return file;
  }
}

XFile _file(String path, List<int> bytes, {int? length}) => XFile.fromData(
  Uint8List.fromList(bytes),
  path: path,
  length: length ?? bytes.length,
);

void main() {
  late _Chooser chooser;

  setUp(() => FileSelectorPlatform.instance = chooser = _Chooser());

  test('the file chosen comes back with its name and its text', () async {
    chooser.file = _file(
      '/downloads/bookmarks.html',
      utf8.encode('<a href="https://archiveofourown.org/works/5">Ünïcode</a>'),
    );

    final picked = await pickListFile();

    expect(picked!.name, 'bookmarks.html');
    expect(
      picked.text,
      '<a href="https://archiveofourown.org/works/5">Ünïcode</a>',
    );
    // Text of any kind is offered: lists, tables, pages, backups.
    final offered = chooser.offered!.single;
    expect(offered.extensions, containsAll(['txt', 'csv', 'html', 'json']));
    expect(offered.mimeTypes, contains('text/*'));
  });

  test('choosing nothing is nothing', () async {
    expect(await pickListFile(), isNull);
  });

  test('a file in another encoding still gives up its links', () async {
    chooser.file = _file('/downloads/list.csv', [
      0xff,
      0xe9,
      ...ascii.encode(' https://archiveofourown.org/works/5 '),
      0xe9,
    ]);

    final picked = await pickListFile();

    expect(picked!.text, contains(' https://archiveofourown.org/works/5 '));
  });

  test('a file over the limit is refused before it is read', () async {
    chooser.file = _file('/downloads/huge.txt', [1], length: pickFileMost + 1);

    await expectLater(pickListFile(), throwsA(isA<FileTooLarge>()));

    chooser.file = _file('/downloads/large.txt', [65], length: pickFileMost);
    expect((await pickListFile())!.text, 'A');
  });
}
