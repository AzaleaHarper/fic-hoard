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

import 'dart:convert';
import 'dart:io';

import 'package:fic_hoard/main.dart' as app;
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Where the test environment's server is, as the device reaches it.
const _server = String.fromEnvironment('TEST_SERVER');

/// Where the device asks for what only something outside the app can do.
const _hand = String.fromEnvironment('TEST_HAND');

/// The environment's one reader (tests/env/hoard.ts).
const _username = 'reader';
const _password = 'correct horse battery';

/// What the screen says, for a failure to say what was there instead.
String _said(WidgetTester tester) {
  final said = <String>{
    for (final text in tester.widgetList<Text>(find.byType(Text))) ?text.data,
    for (final text in tester.widgetList<RichText>(find.byType(RichText)))
      text.text.toPlainText(),
  }.join(' | ');
  return said.length > 1500 ? '${said.substring(0, 1500)}…' : said;
}

/// Waits until [what] is on the screen.
Future<void> shows(
  WidgetTester tester,
  Finder what, {
  Duration within = const Duration(seconds: 60),
}) async {
  final end = DateTime.now().add(within);
  while (what.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      fail(
        'Not on the screen after ${within.inSeconds} s: $what\n'
        'The screen says: ${_said(tester)}',
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Waits until [what] is on the screen no more.
Future<void> gone(WidgetTester tester, Finder what) async {
  final end = DateTime.now().add(const Duration(seconds: 60));
  while (what.evaluate().isNotEmpty) {
    if (DateTime.now().isAfter(end)) {
      fail('Still on the screen after 60 s: $what');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Waits until [what] is on the screen, and presses it.
Future<void> press(WidgetTester tester, Finder what) async {
  await shows(tester, what);
  await tester.ensureVisible(what.first);
  await tester.pump();
  await tester.tap(what.first);
  await tester.pump();
}

/// Touches the chapter where nothing on it is to be pressed: the menu
/// comes, with what there is to say.
Future<void> touchPage(WidgetTester tester) async {
  final page = tester.getRect(find.byType(ChapterView));
  await tester.tapAt(page.topCenter + const Offset(0, 120));
  await tester.pump();
}

/// Has the phone do [what] with [said], from outside the app, as another
/// app would: `share` words to the app, or `open` a link with it
/// (tests/env/device.ts, through adb).
Future<void> fromOutside(String what, String said) async {
  final client = HttpClient();
  try {
    final request = await client.postUrl(Uri.parse('$_hand/$what'));
    request.add(utf8.encode(said));
    final answer = await request.close();
    final text = await utf8.decodeStream(answer);
    if (answer.statusCode != 200) {
      fail('$what "$said": ${answer.statusCode} $text');
    }
  } finally {
    client.close(force: true);
  }
}

/// What the server holds of the fic AO3 numbers [fic] in the reader's
/// hoard (the fic the invented pages are of, unless another is named).
/// Null: it is not in the hoard.
Future<Map<String, dynamic>?> held([String fic = '1234567']) async {
  final client = HttpClient();
  try {
    Future<Object?> ask(
      String method,
      String path, {
      Object? body,
      String? token,
    }) async {
      final request = await client.openUrl(
        method,
        Uri.parse('$_server/v1$path'),
      );
      request.headers.contentType = ContentType.json;
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) request.write(jsonEncode(body));
      final answer = await request.close();
      final text = await utf8.decodeStream(answer);
      if (answer.statusCode >= 400) {
        fail('$method $path: ${answer.statusCode} $text');
      }
      return text.isEmpty ? null : jsonDecode(text);
    }

    final session =
        (await ask(
              'POST',
              '/sessions',
              body: {'username': _username, 'password': _password},
            ))!
            as Map<String, dynamic>;
    final token = session['token'] as String;
    final library =
        (await ask('GET', '/library', token: token))! as Map<String, dynamic>;
    await ask('DELETE', '/sessions/current', token: token);
    return (library['entries'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .where(
          (entry) =>
              (entry['work'] as Map<String, dynamic>)['siteWorkId'] == fic,
        )
        .singleOrNull;
  } finally {
    client.close(force: true);
  }
}

/// Waits until the server holds chapter [chapter] as the last one read.
Future<void> serverHolds(WidgetTester tester, int chapter) async {
  final end = DateTime.now().add(const Duration(seconds: 60));
  while (true) {
    final last = (await held())?['lastChapter'];
    if (last == chapter) return;
    if (DateTime.now().isAfter(end)) {
      fail('The server holds chapter $last as the last read, not $chapter.');
    }
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Finder says(String words) => find.textContaining(words, findRichText: true);

/// Waits until the app is open, on Home, with the reader signed in.
Future<void> atHome(WidgetTester tester) =>
    shows(tester, find.text('Continue reading'));

/// Goes to the place named [place] in the row of places.
Future<void> goTo(WidgetTester tester, String place) => press(
  tester,
  find.descendant(
    of: find.byKey(const Key('places')),
    matching: find.text(place),
  ),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // A press that lands on something else is a failed test, not a warning.
  WidgetController.hitTestWarningShouldBeFatal = true;

  setUpAll(() {
    if (_server.isEmpty || _hand.isEmpty) {
      fail('Start this with tool/device-test.sh: it says where the test is.');
    }
  });

  testWidgets('a first start: the server is chosen and the reader signs in '
      'to their hoard', (tester) async {
    await app.main();

    await shows(tester, find.text('Server address'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Server address'),
      _server,
    );
    await press(tester, find.text('Connect'));

    await shows(tester, find.widgetWithText(TextField, 'Username'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Username'),
      _username,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      _password,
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
  });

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
  });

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
  });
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
  });
}
