import 'dart:convert';

import 'package:fic_hoard/application/files.dart';
import 'package:file_selector/file_selector.dart';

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
