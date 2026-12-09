// The fic sites are listed twice: by the server's side (packages/core, an
// adapter for each) and by the app (which opens them, and names them to
// the reader). The app's list is held to the other here: a site added
// there and not here, or called something else, is caught on this
// computer and not by a reader told that their link is no fic's.
//
// Needs `node` (see test/contract/api_client_contract_test.dart).

import 'dart:convert';
import 'dart:io';

import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/generated/app_localizations_en.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the app knows every site there is an adapter for, by the same '
      'short name and the same name in words, in the same order', () {
    const asking =
        "import { adapters } from './packages/core/src/index.ts'; "
        'console.log(JSON.stringify(adapters.map((a) => [a.site, a.name])));';
    final asked = Process.runSync('node', [
      '--input-type=module',
      '-e',
      asking,
    ], workingDirectory: Directory.current.parent.parent.path);
    expect(asked.exitCode, 0, reason: '${asked.stderr}');
    final words = AppLocalizationsEn();

    expect(jsonDecode(asked.stdout as String), [
      for (final site in storySites) [site.id, siteName(words, site.id)],
    ]);
  });

  test('a sentence that lists the sites lists all of them', () {
    final words = AppLocalizationsEn();

    expect(
      sitesSaid(words),
      'Archive of Our Own, FanFiction.Net, SpaceBattles or Sufficient '
      'Velocity',
    );
    expect(
      sitesSaid(words, all: true),
      'Archive of Our Own, FanFiction.Net, SpaceBattles and Sufficient '
      'Velocity',
    );
    for (final site in storySites) {
      expect(sitesSaid(words), contains(siteName(words, site.id)));
    }
  });
}
