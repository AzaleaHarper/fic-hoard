import 'dart:convert';

import 'package:file_selector/file_selector.dart';

/// A file the reader chose: its name, and what is in it as text.
typedef PickedFile = ({String name, String text});

/// Lets the reader choose a file of theirs. Null: they chose none. Throws
/// [FileTooLarge] for one too large to look through on the device.
typedef PickFile = Future<PickedFile?> Function();

/// The largest file looked through, in bytes.
const pickFileMost = 30000000;

/// The file chosen is over [pickFileMost].
class FileTooLarge implements Exception {
  const new();
}

/// Asks the device for a file that may list fics: text of any kind.
Future<PickedFile?> pickListFile() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Lists',
        extensions: ['txt', 'csv', 'tsv', 'html', 'htm', 'json', 'md'],
        mimeTypes: ['text/*', 'application/json'],
        uniformTypeIdentifiers: ['public.text', 'public.json'],
        webWildCards: ['text/*'],
      ),
    ],
  );
  if (file == null) return null;
  if (await file.length() > pickFileMost) throw const FileTooLarge();
  // Whatever it is: links are plain letters in any encoding, and a letter
  // that cannot be read is not part of one.
  return (
    name: file.name,
    text: utf8.decode(await file.readAsBytes(), allowMalformed: true),
  );
}
