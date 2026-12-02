// This app as a page inside the Android app before this one: what that
// app showed its reader about itself is still shown, and what its window
// cannot do (open a file, save one) is said and not offered.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fake_shell.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;
  late FakeShell shell;

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
    shell = FakeShell();
  });

  Future<void> open(WidgetTester tester, String location) => pumpApp(
    tester,
    hoard: hoard,
    store: phone,
    location: location,
    inBrowser: true,
    oldShell: shell,
  );

  testWidgets('Account says which app this is and which server it shows, '
      'and what its reader does', (tester) async {
    await open(tester, '/account');

    await expectShown(tester, 'This app');
    await expectShown(
      tester,
      'Fic Hoard for Android 0.13.0, connected to https://hoard.example.',
    );
    expect(
      find.textContaining('Fics open inside the app as their text alone'),
      findsOneWidget,
    );
  });

  testWidgets('one without a reader does not say it has one', (tester) async {
    shell = FakeShell(reads: false);
    await open(tester, '/account');

    await expectShown(
      tester,
      'Fic Hoard for Android 0.13.0, connected to https://hoard.example.',
    );
    expect(
      find.textContaining('Fics open inside the app as their text alone'),
      findsNothing,
    );
  });

  testWidgets('"Use another server" asks first, then has that app choose', (
    tester,
  ) async {
    await open(tester, '/account');

    await press(tester, 'Use another server');
    await press(tester, 'Cancel');
    expect(shell.changed, 0);

    await press(tester, 'Use another server');
    await press(tester, 'Disconnect');

    expect(shell.changed, 1);
    // The sign-in kept for this server stays with it.
    expect(await phone.read(StoreKey.token), isNotNull);
  });

  testWidgets('"Download my data" is not offered: where to get it is said', (
    tester,
  ) async {
    await open(tester, '/account');

    await expectShown(
      tester,
      'Everything this server holds about you, as one file. To download '
      'it, open your server in a browser: this app cannot save files.',
    );
    expect(find.text('Download my data'), findsNothing);
  });

  testWidgets('Import offers no file to choose: where to do that is said, '
      'and a list can still be pasted', (tester) async {
    await open(tester, '/import');

    expect(
      find.text(
        'To import from a file, open your server in a browser: this app '
        'cannot open files.',
      ),
      findsOneWidget,
    );
    expect(find.text('Choose a file'), findsNothing);
    expect(find.text('Links to fics'), findsOneWidget);
  });

  testWidgets('an empty hoard says how to share a fic to the app', (
    tester,
  ) async {
    final empty = FakeHoard();
    await pumpApp(
      tester,
      hoard: empty,
      store: signedInPhone(empty),
      inBrowser: true,
      oldShell: shell,
    );

    expect(
      find.text(
        'From a browser or another app: use Share on any fic page, and '
        'choose "Add to Fic Hoard".',
      ),
      findsOneWidget,
    );
  });
}
