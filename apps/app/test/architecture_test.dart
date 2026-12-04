// How the code is laid out, and held to it.
//
//   domain          what the app is about: fics, a hoard, the catalogue, an
//                   account. Plain Dart; knows nothing of screens, storage
//                   or the network. Also says what it needs of a server
//                   (the repositories), without saying how.
//   application     what a reader can do, and what is so right now (the
//                   session, the hoard, discover, the account). Built on
//                   the domain alone.
//   infrastructure  how: the server over HTTP, the device's storage, its
//                   files, the browser. Fulfils what the two above ask for.
//   presentation    the screens. Shows the application and the domain;
//                   never reaches for the infrastructure.
//
// main.dart and app.dart put the four together.
@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _layers = ['domain', 'application', 'infrastructure', 'presentation'];

/// What each part of the domain may know of the others. A hoard is of
/// works; the catalogue knows which shelf a fic of it is on.
const _domain = {
  'work': <String>{},
  'account': <String>{},
  'hoard': {'work'},
  'discover': {'work', 'hoard'},
  'reader': {'work', 'hoard'},
  'offline': {'work'},
};

/// The files of `lib` that are ours to lay out, and what each imports.
Map<String, List<String>> _imports() => {
  for (final file in Directory('lib').listSync(recursive: true))
    if (file is File &&
        file.path.endsWith('.dart') &&
        !file.path.endsWith('.g.dart') &&
        !file.path.endsWith('.freezed.dart') &&
        !file.path.startsWith('lib/generated/'))
      file.path.substring('lib/'.length): [
        for (final line in file.readAsLinesSync())
          ...RegExp(
            r'''^\s*(?:import|export|if \(dart\.library\.[a-z_.]+\))\s+['"]([^'"]+)['"]''',
          ).allMatches(line).map((found) => found.group(1)!),
      ],
};

const _ours = 'package:fic_hoard/';

void main() {
  final imports = _imports();

  String? layerOf(String path) =>
      _layers.where((layer) => path.startsWith('$layer/')).firstOrNull;

  /// Every import in [layer] that [allowed] does not let through.
  List<String> strays(String layer, bool Function(String import) allowed) => [
    for (final MapEntry(key: file, value: found) in imports.entries)
      if (layerOf(file) == layer)
        for (final import in found)
          if (!allowed(import)) '$file imports $import',
  ];

  test('there is something in every layer to hold to', () {
    for (final layer in _layers) {
      expect(imports.keys.where((file) => layerOf(file) == layer), isNotEmpty);
    }
  });

  test('every file is in a layer, or puts the layers together', () {
    expect(imports.keys.where((file) => layerOf(file) == null).toSet(), {
      'main.dart',
      'app.dart',
    });
  });

  test('no file reaches another by a path of its own', () {
    expect([
      for (final MapEntry(key: file, value: found) in imports.entries)
        for (final import in found)
          if (!import.contains(':')) '$file imports $import',
    ], isEmpty);
  });

  test('the domain is plain Dart, and knows only itself', () {
    const plain = [
      'dart:',
      '${_ours}domain/',
      'package:freezed_annotation/',
      'package:diacritic/',
      'package:unorm_dart/',
    ];
    expect(strays('domain', (import) => plain.any(import.startsWith)), isEmpty);
  });

  test('each part of the domain knows only the parts it is built on', () {
    expect([
      for (final MapEntry(key: file, value: found) in imports.entries)
        if (layerOf(file) == 'domain' && file.split('/').length > 2)
          for (final import in found)
            if (import.startsWith('${_ours}domain/') &&
                import.split('/').length > 3)
              if (import.split('/')[2] != file.split('/')[1] &&
                  !_domain[file.split('/')[1]]!.contains(import.split('/')[2]))
                '$file imports $import',
    ], isEmpty);
    expect(
      imports.keys
          .where((file) => layerOf(file) == 'domain')
          .where((file) => file.split('/').length > 2)
          .map((file) => file.split('/')[1])
          .toSet(),
      _domain.keys.toSet(),
    );
  });

  test('the application is built on the domain alone: no screens, no '
      'network, no storage', () {
    const known = [
      'dart:',
      '${_ours}domain/',
      '${_ours}application/',
      // For telling whoever listens that something changed.
      'package:flutter/foundation.dart',
    ];
    expect(
      strays('application', (import) => known.any(import.startsWith)),
      isEmpty,
    );
  });

  test('the infrastructure knows nothing of the screens', () {
    expect(
      strays(
        'infrastructure',
        (import) => !import.startsWith('${_ours}presentation/'),
      ),
      isEmpty,
    );
  });

  test('the screens never reach for the infrastructure: no network, no '
      'storage, no files of their own', () {
    const beneath = [
      '${_ours}infrastructure/',
      'package:http/',
      'package:shared_preferences/',
      'package:flutter_secure_storage/',
      'package:file_selector/',
      'package:web/',
      'dart:io',
      'dart:js_interop',
    ];
    expect(
      strays('presentation', (import) => !beneath.any(import.startsWith)),
      isEmpty,
    );
  });
}
