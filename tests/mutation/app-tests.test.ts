import assert from 'node:assert/strict';
import { test } from 'node:test';
import { importsOf, nearestTests } from './app-tests.ts';

test("a file's imports of the app's own files: by the package's name, relative, and each a conditional import names", () => {
  const text = [
    "import 'dart:async';",
    "import 'package:flutter/material.dart';",
    "import 'package:fic_hoard/domain/work/work.dart';",
    "import '../../helpers/fake_hoard.dart' as fake;",
    "import 'kept_stub.dart'",
    "    if (dart.library.js_interop) 'kept_web.dart';",
    "export 'package:fic_hoard/domain/api_failure.dart' show ApiFailure;",
    "// import 'package:fic_hoard/not/this.dart';",
  ].join('\n');
  assert.deepEqual(importsOf('test/application/hoard/a_test.dart', text), [
    'lib/domain/work/work.dart',
    'test/helpers/fake_hoard.dart',
    'test/application/hoard/kept_stub.dart',
    'test/application/hoard/kept_web.dart',
    'lib/domain/api_failure.dart',
  ]);
});

test('the nearest test files: those that import the file; else those that import what imports it, and so on', () => {
  const texts = new Map([
    ['lib/a.dart', "import 'package:fic_hoard/b.dart';"],
    ['lib/b.dart', ''],
    ['lib/page.dart', "import 'package:fic_hoard/part.dart';"],
    ['lib/part.dart', "import 'package:fic_hoard/b.dart';"],
    ['test/helpers/screens.dart', "import 'package:fic_hoard/page.dart';"],
    ['test/a_test.dart', "import 'package:fic_hoard/a.dart';"],
    ['test/b_test.dart', "import 'package:fic_hoard/b.dart';"],
    ['test/screen_test.dart', "import '../test/helpers/screens.dart';".replace('../test/', '')],
    ['lib/main.dart', "import 'package:fic_hoard/a.dart';"],
  ]);
  assert.deepEqual(nearestTests('lib/b.dart', texts), ['test/b_test.dart'], 'its own test, not the ones further off');
  assert.deepEqual(nearestTests('lib/a.dart', texts), ['test/a_test.dart']);
  assert.deepEqual(nearestTests('lib/part.dart', texts), ['test/screen_test.dart'], 'through the page and the helper that shows it');
  assert.deepEqual(nearestTests('lib/main.dart', texts), [], 'nothing imports it');
});
