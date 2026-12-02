// The script the reader runs in a fic site's page is built from
// packages/content and carried by the app as a file. The file is held to
// what the source builds now: a change there that is not built again is
// caught here, not on a phone.
//
// Needs `node` (see test/contract/api_client_contract_test.dart).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the page script the app carries is what packages/content builds', () {
    final checked = Process.runSync('node', [
      'packages/content/build.mjs',
      '--check',
    ], workingDirectory: Directory.current.parent.parent.path);

    expect(checked.exitCode, 0, reason: '${checked.stderr}');
  });
}
