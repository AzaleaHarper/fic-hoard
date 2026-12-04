// The app arriving on a phone as the update of the app before it (the same
// app to Android, written differently): tool/device-test.sh installs that
// one, with what it keeps once someone has chosen their server, signed in
// and set the reader view to their liking, and then this one over it.
//
// Nobody is asked anything again: that is the whole of this test. Not by
// the app, and not by a fic site they had signed in on.

import 'dart:convert';

import 'package:fic_hoard/main.dart' as app;
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'on_device.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;

  setUpAll(needsEnvironment);

  testWidgets('installed over the app before it, the app is where that one '
      'was: on its server, its reader signed in, the reader view as they '
      'had it set', (tester) async {
    await app.main();

    // Their hoard, with no server asked for and nobody asked to sign in.
    await atHome(tester);
    expect(find.text('Server address'), findsNothing);
    expect(find.widgetWithText(TextField, 'Username'), findsNothing);

    await press(tester, find.text('Continue at chapter 3'));
    if (!readsFics) {
      // (A device whose web view is too old to read with: said, and
      // how the reader view was set is not to be seen here.)
      await shows(tester, toUpdate);
      return;
    }
    await shows(tester, find.byType(ChapterView));
    await shows(tester, says('Invented paragraph 1 of a sample chapter'));

    // The size of text they had chosen there (the app's own is 18).
    expect(styleOf(tester, 'Invented paragraph 1').fontSize, 24);
    // The fic site knows them still: where they had signed in on it in
    // the app before this one, they are signed in here (the page just
    // read was asked for with what the site gave them then).
    final known = jsonDecode(
      await fromOutside('signed-in', 'archiveofourown.org'),
    );
    expect(known, contains(startsWith('/works/1234567')));
    // And the sign-in is one the server takes: the fic is theirs.
    await touchPage(tester);
    await shows(tester, find.text('Hoarded: Reading · chapter 2 of 3'));
  });

  testWidgets('what the app before it kept is taken once, and is then '
      'gone: someone who signs out is not signed in again from it', (
    tester,
  ) async {
    await app.main();
    await atHome(tester);

    // (The settings file of the app before this one, as the phone has
    // it now. Android writes it a moment after it is told to.)
    final end = DateTime.now().add(const Duration(seconds: 60));
    var kept = await fromOutside('kept', 'fichoard');
    while (kept.contains('name="')) {
      if (DateTime.now().isAfter(end)) {
        fail('The app before this one still keeps: $kept');
      }
      await tester.pump(const Duration(milliseconds: 500));
      kept = await fromOutside('kept', 'fichoard');
    }

    await goTo(tester, 'Account');
    await press(tester, find.text('Sign out'));
    await shows(tester, find.widgetWithText(TextField, 'Username'));
  });

  testWidgets('signed out, and the app started again: still signed out, '
      'nothing taken again from the app before it', (tester) async {
    await app.main();

    await shows(tester, find.widgetWithText(TextField, 'Username'));
    expect(find.text('Continue reading'), findsNothing);
  });
}
