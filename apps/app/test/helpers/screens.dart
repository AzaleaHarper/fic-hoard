import 'package:fic_hoard/core/api/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_hoard.dart';
import 'pump_app.dart';

/// Every screen, and how the app comes to show it.
final screens = <String, Future<void> Function(WidgetTester tester)>{
  'the first screen': (tester) => pumpApp(tester, started: false),
  'choosing a server': pumpApp,
  'choosing a server, refused': (tester) async {
    await pumpApp(tester);
    await press(tester, 'Connect');
  },
  'signing in': (tester) => pumpApp(tester, store: phoneWithServer()),
  'signing in, refused': (tester) async {
    await pumpApp(tester, store: phoneWithServer());
    await press(tester, 'Sign in');
  },
  'signing in, in a browser': (tester) => pumpApp(tester, inBrowser: true),
  'creating an account by invite': (tester) async {
    await pumpApp(
      tester,
      hoard: FakeHoard(signup: Signup.invite),
      store: phoneWithServer(),
    );
    await press(tester, 'New here? Create an account');
  },
  'signing in to a closed server': (tester) => pumpApp(
    tester,
    hoard: FakeHoard(signup: Signup.closed),
    store: phoneWithServer(),
  ),
  'a server that does not answer': (tester) async {
    final hoard = FakeHoard();
    final store = signedInPhone(hoard);
    hoard.unreachable = true;
    await pumpApp(tester, hoard: hoard, store: store);
  },
  for (final place in ['/', '/discover', '/hoard', '/account'])
    'the place at $place': (tester) async {
      final hoard = FakeHoard();
      await pumpApp(
        tester,
        hoard: hoard,
        store: signedInPhone(hoard),
        location: place,
      );
    },
};
