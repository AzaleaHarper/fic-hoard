import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_hoard.dart';

/// Run by `flutter test` around every test file under `test/`.
///
/// After each test: no made-up page was older than what its made-up hoard
/// held, unless the test said it meant one ([FakeHoard.oldCopies]).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  tearDown(FakeHoard.noOldCopiesUnmeant);
  await testMain();
}
