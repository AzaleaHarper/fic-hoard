// The app itself on a device (an emulator, in CI), against the test
// environment: a real server with an invented hoard, and invented pages
// standing in for the fic sites (tool/device-test.sh starts both, and
// says here where they are). Nothing here asks a real site
// for anything, and nothing here is anybody's own account.
//
// What only a device can show is looked at here: the phone's own web view
// showing a site's page, the page script read in it, the chapter the app
// draws from that, the phone's Back, and what reaches the app from
// another app (something shared to it, a link opened with it).
//
// Every step waits for what the app shows next, never for a length of
// time: `shows` gives up after a while only so that a failure is one.

import 'package:fic_hoard/main.dart' as app;
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'on_device.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // A press that lands on something else is a failed test, not a warning.
  WidgetController.hitTestWarningShouldBeFatal = true;

  setUpAll(needsEnvironment);

  testWidgets('a first start: the server is chosen and the reader signs in '
      'to their hoard', (tester) async {
    await app.main();

    await shows(tester, find.text('Server address'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Server address'),
      server,
    );
    await press(tester, find.text('Connect'));

    await shows(tester, find.widgetWithText(TextField, 'Username'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Username'),
      username,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      password,
    );
    await press(tester, find.text('Sign in').last);

    await shows(tester, find.text('An Invented Title'));
    await shows(tester, find.text('Continue at chapter 3'));
  });

  testWidgets('"Continue at chapter 3" opens the fic on its site in the '
      "phone's web view, goes on from the chapter list to the chapter, "
      'and the app draws it; Back leaves the reader, not for the list', (
    tester,
  ) async {
    await app.main();

    await press(tester, find.text('Continue at chapter 3'));

    // Read out of the site's page by the page script, drawn by the app.
    await shows(tester, find.byType(ChapterView));
    await shows(tester, says('Invented paragraph 1 of a sample chapter'));
    final drawn = find.byType(ChapterView);
    for (final words in ['An Invented Title', 'by someone']) {
      expect(
        find.descendant(of: drawn, matching: find.text(words)),
        findsOneWidget,
        reason: words,
      );
    }
    expect((await held())?['lastChapter'], 2);

    // The chapter list it came by is not a page to go back to.
    await tester.binding.handlePopRoute();
    await shows(tester, find.text('Continue at chapter 3'));
    expect(find.byType(ChapterView), findsNothing);
  }, skip: !readsFics);

  testWidgets('on a phone whose web view is too old to read a fic site’s '
      'page with, a fic opened says what to update, and no page is left '
      'loading; Back leaves it', (tester) async {
    await app.main();

    await press(tester, find.text('Continue at chapter 3'));

    await shows(tester, find.text('Update Android System WebView'));
    await shows(tester, says('this phone has version $webView of it'));
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(WebViewWidget), findsNothing);
    expect(find.text('Loading…'), findsNothing);

    await tester.binding.handlePopRoute();
    await shows(tester, find.text('Continue at chapter 3'));
    expect(find.text('Update Android System WebView'), findsNothing);
  }, skip: readsFics);

  testWidgets('a chapter read to its end is marked read, on the server '
      'too; the site’s own page is a touch away, and the reader view '
      'comes back', (tester) async {
    await app.main();
    await press(tester, find.text('Continue at chapter 3'));
    await shows(tester, says('Invented paragraph 1 of a sample chapter'));

    await tester.drag(find.byType(ChapterView), const Offset(0, -100000));
    await shows(
      tester,
      find.text('End of chapter 3 of 3. That is the newest one.'),
    );
    await serverHolds(tester, 3);
    await touchPage(tester);
    await shows(tester, find.text('Chapter 3 of 3 marked read.'));

    await press(tester, find.text('View site page'));
    await shows(tester, find.byType(WebViewWidget));
    expect(find.byType(ChapterView), findsNothing);

    await press(tester, find.byTooltip('Open menu'));
    await press(tester, find.text('Use reader view'));
    await shows(tester, find.byType(ChapterView));
    await shows(tester, says('Invented paragraph'));

    await touchPage(tester);
    await press(tester, find.text('Close reader'));
    // Its card says so at once: nothing is left to carry on with.
    await shows(tester, find.text('An Invented Title'));
    await gone(tester, find.text('Continue at chapter 3'));
  }, skip: !readsFics);

  // (The app built again inside the same process: what it shows comes
  // from what it kept and from its server. A phone stopping the app and
  // starting it is for tool/device-test.sh to do, between two runs.)
  testWidgets('built again from what it kept, the app is where it was: '
      'signed in, the chapter read', (tester) async {
    await app.main();

    await atHome(tester);
    expect(find.text('Server address'), findsNothing);
    expect(find.widgetWithText(TextField, 'Username'), findsNothing);
    // Nothing is left to carry on with; the fic is in the hoard, read.
    expect(
      find.text('You are caught up on everything you are reading.'),
      findsOneWidget,
    );
    await goTo(tester, 'Hoard');
    await shows(tester, find.text('An Invented Title'));
    expect(find.text('Continue at chapter 3'), findsNothing);
    expect((await held())?['lastChapter'], 3);
  }, skip: !readsFics);
  testWidgets('a fic shared to the app from another app is hoarded, and '
      'the reader is told; shared again, nothing is changed', (tester) async {
    await app.main();
    await atHome(tester);
    expect(await held('7654321'), isNull);

    // (What a browser's Share sends: the page's title, then its address.)
    const shared =
        'Another Invented Title - Chapter 1 - someone '
        'https://archiveofourown.org/works/7654321/chapters/1';
    await fromOutside('share', shared);

    await shows(tester, find.text('Hoarded: To read.'));
    expect((await held('7654321'))?['status'], 'to_read');

    await fromOutside('share', shared);

    await shows(
      tester,
      find.text('Already in your hoard, on To read. Nothing was changed.'),
    );
  });

  // (Last: closing a reader opened this way puts the app behind the one
  // the link was pressed in, and a test has nothing to look at there.)
  testWidgets('a link to a fic opened with the app from another app is '
      'read in it', (tester) async {
    await app.main();
    await atHome(tester);
    expect(find.byType(ChapterView), findsNothing);

    await fromOutside(
      'open',
      'https://archiveofourown.org/works/1234567/chapters/333',
    );

    await shows(tester, find.byType(ChapterView));
    await shows(tester, says('Invented paragraph 1 of a sample chapter'));
  }, skip: !readsFics);
}
