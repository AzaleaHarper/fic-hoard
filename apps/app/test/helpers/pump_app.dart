import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/core/app_store.dart';
import 'package:fic_hoard/core/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_hoard.dart';

/// The sizes the app is tested at: a phone, and a wide window (a browser,
/// a tablet on its side).
const devices = {'phone': Size(412, 914), 'wide': Size(1280, 800)};

/// Makes the test's screen the size of [device]. Called before the app is
/// started; without it a test has Flutter's own 800 by 600.
void useDevice(String device, {double pixelRatio = 1}) {
  final view =
      TestWidgetsFlutterBinding.ensureInitialized()
            .platformDispatcher
            .implicitView!
        ..devicePixelRatio = pixelRatio
        ..physicalSize = devices[device]! * pixelRatio;
  addTearDown(view.reset);
}

/// The bar the four places are in: along the bottom of a phone, along the
/// top of a wide window.
final Finder placesBar = find.byKey(const Key('places'));

/// The names on the four places, in their order.
const placeNames = ['Home', 'Discover', 'Hoard', 'Account'];

/// The place called [name], in the bar.
Finder placeCalled(String name) =>
    find.descendant(of: placesBar, matching: find.text(name));

/// Expects [name] to be the place that is open, and said to be: marked as
/// the selected one for a screen reader, and no other.
void expectOpenPlace(WidgetTester tester, String name) {
  for (final place in placeNames) {
    expect(
      tester.getSemantics(placeCalled(place)),
      isSemantics(isSelected: place == name),
      reason: '$place is ${place == name ? '' : 'not '}the open place',
    );
  }
}

/// The address the tests' phone has for its server.
const phoneServer = 'https://hoard.example';

/// What a phone that has been signed in as [username] has kept.
MemoryStore signedInPhone(FakeHoard hoard, {String username = 'reader'}) =>
    MemoryStore({
      StoreKey.server: phoneServer,
      StoreKey.token: hoard.join(username),
    });

/// What a phone that has chosen its server, and no more, has kept.
MemoryStore phoneWithServer() => MemoryStore({StoreKey.server: phoneServer});

/// Starts the whole app as a reader's device would, against [hoard].
///
/// [store] is what the device kept from before (nothing: a first start).
/// [inBrowser] is the app as a page of its server. With [started] false
/// the app is shown before it has heard from its server.
///
/// The stand-in server answers without a clock and without a network, so
/// when this completes, and after every `pumpAndSettle` that follows a
/// press, everything the app asked has been answered and drawn.
Future<Session> pumpApp(
  WidgetTester tester, {
  FakeHoard? hoard,
  AppStore? store,
  String location = '/',
  bool inBrowser = false,
  bool started = true,
}) async {
  final server = hoard ?? FakeHoard();
  final session = Session(
    store: store ?? MemoryStore(),
    connect: (address) => server.client(server: address),
    home: inBrowser ? Uri.parse(phoneServer) : null,
  );
  if (started) await session.start();
  await tester.pumpWidget(
    FicHoardApp(session: session, initialLocation: location),
  );
  await tester.pumpAndSettle();
  return session;
}

/// Types [text] into the box labelled [label].
Future<void> typeInto(WidgetTester tester, String label, String text) =>
    tester.enterText(find.bySemanticsLabel(label), text);

/// Presses the thing that says [text], and waits for all that follows.
Future<void> press(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}
