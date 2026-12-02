import 'dart:convert';

import 'package:fic_hoard/application/files.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';

/// The way to save a file on this kind of device. Null where the app has
/// none: a phone's files are not the app's to write among.
SaveFile? saveFileHere() {
  if (kIsWeb) return downloadFile;
  return switch (defaultTargetPlatform) {
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => saveFileAs,
    _ => null,
  };
}

XFile _file(String name, String text) =>
    XFile.fromData(utf8.encode(text), name: name, mimeType: 'application/json');

/// In a browser: the file is downloaded, as any download is.
Future<bool> downloadFile({required String name, required String text}) async {
  await _file(name, text).saveTo(name);
  return true;
}

/// On a computer: the reader is asked where to keep it.
Future<bool> saveFileAs({required String name, required String text}) async {
  final where = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: const [
      XTypeGroup(label: 'JSON', extensions: ['json']),
    ],
  );
  if (where == null) return false;
  await _file(name, text).saveTo(where.path);
  return true;
}
