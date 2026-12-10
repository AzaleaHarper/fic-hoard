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

import 'asked.dart';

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
String _said(WidgetTester tester) => _told(() {
  final said = <String>{
    for (final text in tester.widgetList<Text>(find.byType(Text))) ?text.data,
    for (final text in tester.widgetList<RichText>(find.byType(RichText)))
      text.text.toPlainText(),
  }.join(' | ');
  return said.length > 1500 ? '${said.substring(0, 1500)}…' : said;
});

/// [what] by its name, for a failure to say what was looked for. (Not by
/// looking for it once more, as writing a finder out does: looking can
/// itself fail while the screen is changing, and then the failure that
/// was to be told is lost for that one.)
String _named(Finder what) => what.describeMatch(Plurality.many);

/// What [tell] has to say, or that it could not be said: no part of a
/// failure's message is what fails.
String _told(String Function() tell) {
  try {
    return tell();
  } on Object catch (error) {
    return '(could not be told: $error)';
  }
}

/// What the app itself threw while it drew, if anything, for a failure to
/// say: a screen that stopped part-way through being drawn shows as
/// things missing, or as things that cannot be pressed.
String _thrown(WidgetTester tester) =>
    _told(() => 'The app threw: ${tester.takeException() ?? 'nothing'}');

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
        'Not on the screen after ${within.inSeconds} s: ${_named(what)}\n'
        'The screen says: ${_said(tester)}\n'
        '${_thrown(tester)}',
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
      fail(
        'Still on the screen after 60 s: ${_named(what)}\n'
        'The screen says: ${_said(tester)}\n'
        '${_thrown(tester)}',
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Waits until [what] is on the screen, and presses it.
Future<void> press(
  WidgetTester tester,
  Finder what, {
  Duration within = const Duration(seconds: 60),
}) async {
  await shows(tester, what);
  // (While the screen is still moving, what is there may be under
  // something else for a moment; and a keyboard that comes up after
  // something was typed leaves what is below it out of sight for good,
  // whenever it comes: before this looks, or after. So it is scrolled
  // to each time round, as a reader would, and pressed once a press
  // would reach it. If it never is, what a press reaches instead is
  // said, and how much of the screen a keyboard takes.)
  final end = DateTime.now().add(within);
  while (true) {
    if (what.evaluate().isNotEmpty) {
      await tester.ensureVisible(what.first);
      await tester.pump();
      if (what.hitTestable().evaluate().isNotEmpty) break;
    }
    if (DateTime.now().isAfter(end)) {
      final taken = _told(() {
        final view = tester.view;
        final by = view.devicePixelRatio;
        return 'Of a screen ${view.physicalSize / by}, a keyboard or the '
            'like takes ${view.viewInsets.bottom / by} at the bottom.';
      });
      // (A list no longer keeps what has gone far enough out of sight.)
      if (what.evaluate().isEmpty) {
        fail(
          'On the screen at first, and no more after '
          '${within.inSeconds} s: ${_named(what)}\n'
          '$taken\n'
          'The screen says: ${_said(tester)}\n'
          '${_thrown(tester)}',
        );
      }
      final reaches = _told(() {
        final at = tester.getCenter(what.first);
        final reached = HitTestResult();
        tester.binding.hitTestInView(reached, at, tester.view.viewId);
        final path = reached.path.take(12).map((entry) => entry.target);
        return 'A press at $at reaches: ${path.join(' < ')}';
      });
      fail(
        'On the screen, but under something else after '
        '${within.inSeconds} s: ${_named(what)}\n'
        '$reaches\n'
        '$taken\n'
        'The screen says: ${_said(tester)}\n'
        '${_thrown(tester)}',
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

/// The environment's reader, asking the server from outside the app.
const _outside = Outside(
  server: server,
  username: username,
  password: password,
);

/// What the server holds of the fic AO3 numbers [fic] in the reader's
/// hoard (the fic the invented pages are of, unless another is named).
/// Null: it is not in the hoard.
Future<Map<String, dynamic>?> held([String fic = '1234567']) =>
    _outside.held(fic);

/// The shelf the server holds each of [fics] on (as AO3 numbers them), in
/// their order. Null: not in the hoard.
Future<List<String?>> shelves(List<String> fics) => _outside.shelves(fics);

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
Future<void> serverHolds(WidgetTester tester, int chapter) => _outside.holds(
  '1234567',
  chapter,
  wait: () => tester.pump(const Duration(milliseconds: 500)),
);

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

/// Moves the screen down until [what] is on it: the screens build only
/// what is near the part showing.
Future<void> downTo(WidgetTester tester, Finder what) async {
  final screen = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );
  await shows(tester, screen);
  if (what.evaluate().isNotEmpty) return;
  await tester.scrollUntilVisible(what, 300, scrollable: screen.first);
}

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
