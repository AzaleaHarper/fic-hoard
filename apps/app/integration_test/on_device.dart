// What the tests of the app on a device share: where the test environment
// is, waiting for what the app shows, and asking for what only something
// outside the app can do.
//
// Every step waits for what the app shows next, never for a length of
// time: `shows` gives up after a while only so that a failure is one.

import 'dart:convert';
import 'dart:io';

import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Where the test environment's server is, as the device reaches it.
const server = String.fromEnvironment('TEST_SERVER');

/// Where the device asks for what only something outside the app can do.
const hand = String.fromEnvironment('TEST_HAND');

/// The version of what shows a web page inside an app on the device
/// (0: the device did not say).
const webView = int.fromEnvironment('TEST_WEB_VIEW');

/// False on a device where that is too old to read a fic site's page
/// with: there the reader says what to update, and reads nothing.
const bool readsFics = !(webView > 0 && webView < WebViewPart.oldest);

/// The environment's one reader (tests/env/hoard.ts).
const username = 'reader';
const password = 'correct horse battery';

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
  // (While the screen is still moving, as when a keyboard comes up, what
  // is there may be under something else for a moment: it is pressed once
  // a press would reach it. If it never is, what a press reaches instead
  // is said.)
  final end = DateTime.now().add(const Duration(seconds: 60));
  while (what.hitTestable().evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      final at = tester.getCenter(what.first);
      final reached = HitTestResult();
      tester.binding.hitTestInView(reached, at, tester.view.viewId);
      fail(
        'On the screen, but under something else after 60 s: $what\n'
        'A press at $at reaches: '
        '${reached.path.take(12).map((entry) => entry.target).join(' < ')}\n'
        'The screen says: ${_said(tester)}',
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.tap(what.hitTestable().first);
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
/// app would: `share` words to the app, or `open` a link with it; or
/// has it say what is `kept` in a file of the app's settings
/// (tests/env/device.ts, through adb). The answer is what the phone said.
Future<String> fromOutside(String what, String said) async {
  final client = HttpClient();
  try {
    final request = await client.postUrl(Uri.parse('$hand/$what'));
    request.add(utf8.encode(said));
    final answer = await request.close();
    final text = await utf8.decodeStream(answer);
    if (answer.statusCode != 200) {
      fail('$what "$said": ${answer.statusCode} $text');
    }
    return text;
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
        Uri.parse('$server/v1$path'),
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
              body: {'username': username, 'password': password},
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

/// Lets [time] pass with the app running. By the clock, on purpose: only
/// for showing that something does NOT happen, which needs time for it not
/// to happen in.
Future<void> letPass(WidgetTester tester, Duration time) async {
  final end = DateTime.now().add(time);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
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

/// Words on the screen, wherever they are written. (As `styleOf`: the same
/// as `test/helpers/pump_reader.dart`'s.)
Finder says(String words) => find.textContaining(words, findRichText: true);

/// [label] in the row along the top of a site's page.
Finder onTop(String label) => find.descendant(
  of: find.byKey(const ValueKey('site row')),
  matching: find.text(label),
);

/// The button that leads to updating what shows a site's page on this
/// device: its Android System WebView or, where that is the browser (an
/// Android 7 to 9 with Chrome switched on), its Chrome.
final Finder toUpdate = find.textContaining(
  RegExp(r'^Update (Android System WebView|Chrome)$'),
);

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

/// How the words [words] are drawn, where the screen says them. (The same
/// as `test/helpers/pump_reader.dart`'s, kept here: the tests run on a
/// device are built without `test/`.)
TextStyle styleOf(WidgetTester tester, String words) {
  TextStyle? found;
  void look(InlineSpan span, TextStyle around) {
    if (span is! TextSpan) return;
    final style = around.merge(span.style);
    if (span.text?.contains(words) ?? false) found ??= style;
    for (final child in span.children ?? const <InlineSpan>[]) {
      look(child, style);
    }
  }

  for (final line in tester.widgetList<RichText>(find.byType(RichText))) {
    look(line.text, const TextStyle());
  }
  if (found == null) fail('Nothing on the screen says "$words".');
  return found!;
}

/// Fails unless the test was told where the test environment is.
void needsEnvironment() {
  if (server.isEmpty || hand.isEmpty) {
    fail('Start this with tool/device-test.sh: it says where the test is.');
  }
}
