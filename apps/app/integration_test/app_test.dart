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

import 'package:fic_hoard/application/reader/reader.dart';
import 'package:fic_hoard/domain/reader/reading.dart';
import 'package:fic_hoard/main.dart' as app;
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'on_device.dart';

/// Browse's one line about a search of the sites (how many fics came, how
/// many sites had trouble): pressed, it shows what each place said.
final Finder _sitesLine = find.ancestor(
  of: find.textContaining(
    RegExp(r'^(Nothing shown yet|[\d,]+ fics?)( · .*)?$'),
  ),
  matching: find.byType(TextButton),
);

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
    // Opened, and left at its top for three times as long as a chapter's
    // end has to rest on screen to be read (by the clock, on purpose):
    // opening a chapter reads nothing.
    await letPass(tester, EndWatch.dwell * 3);
    expect((await held())?['lastChapter'], 2);

    // The chapter list it came by is not a page to go back to.
    await tester.binding.handlePopRoute();
    await shows(tester, find.text('Continue at chapter 3'));
    expect(find.byType(ChapterView), findsNothing);
  }, skip: !readsFics);

  testWidgets('on the site’s own page: what the page asks is asked by the '
      'app, and the answer reaches the page; the page can keep what a site '
      'keeps in a browser; a page made for a wide screen is laid out wide; '
      'a link that asks for a window of its own opens in this one', (
    tester,
  ) async {
    await app.main();
    await press(tester, find.text('Continue at chapter 3'));
    await shows(tester, says('Invented paragraph 1 of a sample chapter'));
    await touchPage(tester);
    await press(tester, find.text('View site page'));
    await shows(tester, find.byType(WebViewWidget));
    final page = tester
        .widget<WebViewWidget>(find.byType(WebViewWidget))
        .platform
        .params
        .controller;

    /// Waits until [expression] comes to something [right] in the page.
    Future<void> pageSays(
      String expression,
      bool Function(String) right,
    ) async {
      final end = DateTime.now().add(const Duration(seconds: 60));
      var said = '';
      while (true) {
        try {
          said = '${await page.runJavaScriptReturningResult(expression)}';
        } on Object catch (error) {
          // (Between two pages there is nothing to ask.)
          said = '$error';
        }
        if (right(said)) return;
        if (DateTime.now().isAfter(end)) {
          fail('The page did not come to say it: $expression gave $said');
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    /// Has the page do [doing] by itself, a moment from now: what stops
    /// a page until it is answered must not stop the asking of it here.
    Future<void> pageDoes(String doing) =>
        page.runJavaScript('setTimeout(function(){$doing},0)');
    const answer = "document.documentElement.getAttribute('data-answer')";

    // A question ("Are you sure?"): a web view answers no by itself.
    await pageDoes(
      "document.documentElement.setAttribute('data-answer',"
      "confirm('Leave this invented page?')?'yes':'no')",
    );
    await shows(tester, find.text('Leave this invented page?'));
    await press(tester, find.text('Yes, go ahead'));
    await pageSays(answer, (said) => said.contains('yes'));
    await gone(tester, find.text('Leave this invented page?'));

    await pageDoes(
      "document.documentElement.setAttribute('data-answer',"
      "confirm('And this one?')?'yes':'no')",
    );
    await shows(tester, find.text('And this one?'));
    await press(tester, find.text('Cancel'));
    await pageSays(answer, (said) => said.contains('no'));

    // Something the page only says: it waits until that has been read.
    await pageDoes(
      "alert('An invented notice.'); "
      "document.documentElement.setAttribute('data-answer','read')",
    );
    await shows(tester, find.text('An invented notice.'));
    await press(tester, find.text('OK'));
    await pageSays(answer, (said) => said.contains('read'));

    // Archive of Our Own keeps there that its terms were agreed to.
    await pageSays(
      "(function(){localStorage.setItem('invented','kept');"
      "return localStorage.getItem('invented')})()",
      (said) => said.contains('kept'),
    );

    // A page that does not say how wide a phone should lay it out is
    // laid out wider than the screen, as a browser lays it out.
    final screen =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    await page.runJavaScript("location.href='/made-for-a-wide-screen'");
    await pageSays('document.title', (said) => said.contains('wide screen'));
    await pageSays(
      'String(window.innerWidth)',
      (said) =>
          (int.tryParse(said.replaceAll(RegExp('[^0-9]'), '')) ?? 0) >=
          screen + 100,
    );

    // A link that asks for a window of its own (a site's "next chapter"
    // sometimes does) is opened in this one: there is no other. It is
    // the way back to the chapter here.
    const pressed = [
      "var a = document.createElement('a')",
      "a.target = '_blank'",
      "a.href = '/works/1234567/chapters/333'",
      "a.textContent = 'next'",
      'document.body.appendChild(a)',
      'a.click()',
    ];
    await pageDoes(pressed.join(';'));
    await pageSays('location.pathname', (said) => said.contains('/333'));

    // And to the reader view: the reader is left as it was found, for
    // whoever opens a fic next.
    await press(tester, onTop('Use reader view'));
    await shows(tester, find.byType(ChapterView));
    await shows(tester, says('Invented paragraph 1 of a sample chapter'));
    await touchPage(tester);
    await press(tester, find.text('Close reader'));
    await shows(tester, find.text('Continue at chapter 3'));
  }, skip: !readsFics);

  testWidgets('Browse searches the sites with the catalogue, out of sight: '
      'one list, each place saying how far it got; nothing of the sites '
      'is shown but what they list', (tester) async {
    await app.main();
    await goTo(tester, 'Discover');
    await press(tester, find.text('Browse'));

    // (Whether this phone can read the sites is asked as Browse opens: the
    // box says it searches them once the answer is in.)
    final box = find.widgetWithText(
      TextField,
      'Search your server and the sites',
    );
    await shows(tester, box);
    await tester.enterText(box, 'listed');
    await tester.testTextInput.receiveAction(TextInputAction.search);

    // (The invented search pages list two fics each; Archive of Our Own's
    // says it has another page. What each place said is under the one
    // line that counts the fics.)
    await press(tester, _sitesLine);
    await shows(tester, find.text('Archive of Our Own: 2 fics so far'));
    await shows(tester, find.text('FanFiction.Net: 2 fics, all it has'));
    await shows(tester, find.text('First Listed'));

    // FanFiction.Net's fics are older than the last Archive of Our Own
    // listed, which may have newer ones still to give: they wait for
    // "Show more" at the end of the list. (Scrolled to: the screen builds
    // only what is near it. The page's own scroller, found again at every
    // step.)
    final page = find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Show more'),
      300,
      scrollable: page,
    );
    expect(find.text('A Favourite'), findsNothing);
    await press(tester, find.text('Show more'));

    // Its next page lists nothing: it has given all it has, and what waited
    // is shown.
    await tester.scrollUntilVisible(
      find.text('A Favourite'),
      300,
      scrollable: page,
    );
    await tester.scrollUntilVisible(
      find.text('Archive of Our Own: 2 fics, all it has'),
      -300,
      scrollable: page,
    );
    expect(find.byType(WebViewWidget), findsNothing);
  }, skip: !readsFics);

  testWidgets('a site that answers "429 Too Many Requests", as Archive of '
      'Our Own does when it is asked too often, is told from a page of '
      'its own by the phone’s web view: Browse says so of that site, and '
      'shows what the other lists all the same', (tester) async {
    await app.main();
    await goTo(tester, 'Discover');
    await press(tester, find.text('Browse'));
    final box = find.widgetWithText(
      TextField,
      'Search your server and the sites',
    );
    await shows(tester, box);

    // (The invented Archive of Our Own refuses a search for these words
    // as the site itself would; the invented FanFiction.Net lists two
    // fics for any words.)
    await tester.enterText(box, 'asked too often');
    await tester.testTextInput.receiveAction(TextInputAction.search);

    // One line says that a site had trouble; which, and what it said, is
    // under it.
    await shows(tester, find.textContaining('1 site had trouble'));
    await press(tester, _sitesLine);
    await shows(
      tester,
      find.text(
        'Archive of Our Own says it is being asked too often. Try again in '
        'a few minutes.',
      ),
    );
    await shows(tester, find.text('FanFiction.Net: 2 fics, all it has'));
    expect(find.byType(WebViewWidget), findsNothing);
  }, skip: !readsFics);

  testWidgets('on a phone whose web view is too old to read a fic site’s '
      'page with, a fic opened says what to update, and no page is left '
      'loading; Back leaves it', (tester) async {
    await app.main();

    await press(tester, find.text('Continue at chapter 3'));

    await shows(tester, toUpdate);
    await shows(tester, says('this phone has version $webView of it'));
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(WebViewWidget), findsNothing);
    expect(find.text('Loading…'), findsNothing);

    await tester.binding.handlePopRoute();
    await shows(tester, find.text('Continue at chapter 3'));
    expect(toUpdate, findsNothing);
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

    await press(tester, onTop('Use reader view'));
    await shows(tester, find.byType(ChapterView));
    await shows(tester, says('Invented paragraph'));

    await touchPage(tester);
    await press(tester, find.text('Close reader'));
    // Home says so at once: nothing is left to carry on with. (Not the
    // fic's title: that is on the reader's own page too, as it closes.)
    await gone(tester, find.byType(ChapterView));
    await shows(
      tester,
      find.text('You are caught up on everything you are reading.'),
    );
    expect(find.text('Continue at chapter 3'), findsNothing);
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
  testWidgets("a story forum's fic is read a chapter at a time from the "
      "forum's reader pages: on to the next page, and on inside a page", (
    tester,
  ) async {
    await app.main();
    await atHome(tester);

    await fromOutside(
      'open',
      'https://forums.spacebattles.com/threads/'
          'the-lantern-keeper-original-fantasy.4242/reader/#chapter-10',
    );
    await shows(tester, find.byType(ChapterView));
    await shows(tester, says('Invented text of chapter 10.'));
    expect(says('Invented text of chapter 9.'), findsNothing);

    // (The buttons are at the chapter's end, well below the first screen.)
    Future<void> atTheEnd(String button) async {
      await tester.drag(find.byType(ChapterView), const Offset(0, -100000));
      await press(tester, find.text(button));
    }

    // Chapter 11 is on the next reader page: loaded.
    await atTheEnd('Go to next chapter');
    await shows(tester, says('Invented text of chapter 11.'));
    // Chapter 12 is on that same page: only the "#" changes, nothing loads.
    await atTheEnd('Go to next chapter');
    await shows(tester, says('Invented text of chapter 12.'));
    expect(says('Invented text of chapter 11.'), findsNothing);

    await atTheEnd('Go to previous chapter');
    await shows(tester, says('Invented text of chapter 11.'));
  }, skip: !readsFics);

  testWidgets(
    'a fic downloaded from under More is read from its site a page at '
    "a time, out of sight, kept in the app's own folder, and read from "
    'there',
    (tester) async {
      await app.main();
      await atHome(tester);

      // Into the hoard by a share: the forum thread of 14 chapters. (Not by
      // opening it from outside: closing that reader puts the app behind the
      // one the link came from, and the tests after this one have nothing to
      // look at there.)
      await fromOutside(
        'share',
        'The Lantern Keeper (Original/Fantasy) '
            'https://forums.spacebattles.com/threads/'
            'the-lantern-keeper-original-fantasy.4242/',
      );
      await shows(tester, find.text('Hoarded: To read.'));

      await goTo(tester, 'Hoard');
      await shows(tester, find.widgetWithText(TextField, 'Search your hoard'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Search your hoard'),
        'Lantern',
      );
      await press(tester, find.text('More'));
      await press(tester, find.text('Download for offline reading'));
      // (Two reader pages of the forum, read in a window of their own, with
      // a pause between chapters.)
      await shows(
        tester,
        find.textContaining('Downloaded: 14 chapters'),
        within: const Duration(minutes: 4),
      );

      await press(tester, find.text('Read the downloaded copy'));
      await shows(tester, find.byType(ChapterView));
      await shows(tester, says('Invented text of chapter 1.'));
      Future<void> atTheEnd(String button) async {
        await tester.drag(find.byType(ChapterView), const Offset(0, -100000));
        await press(tester, find.text(button));
      }

      // On from the phone: chapter 2 is kept, as each one is.
      await atTheEnd('Go to next chapter');
      await shows(tester, says('Invented text of chapter 2.'));
      // There is no site's page here to switch to.
      await touchPage(tester);
      await shows(tester, find.text('Close reader'));
      expect(find.text('View site page'), findsNothing);
    },
    skip: !readsFics,
  );

  testWidgets(
    'a list its reader keeps on the site, opened from Import, is gone '
    'through by itself in the phone’s web view: each page after a while, '
    'its fics onto the shelf chosen, to the last page; and a list that '
    'runs into "asked too often" stops there and says how far it came',
    (tester) async {
      await app.main();
      await goTo(tester, 'Account');
      await downTo(tester, find.text('Import fics'));
      await press(tester, find.text('Import fics'));

      /// Opens the History of the reader the invented site knows as [name].
      Future<void> openHistory(String name) async {
        final box = find.widgetWithText(
          TextField,
          'Your name on Archive of Our Own',
        );
        await downTo(tester, box);
        await tester.enterText(box, name);
        await tester.pump();
        await downTo(tester, find.text('Open your History'));
        await press(tester, find.text('Open your History'));
        // The site's own page, with what the app says of it over it.
        await shows(tester, find.byType(WebViewWidget));
        await shows(
          tester,
          find.text('0 of the 3 fics on this page are hoarded.'),
        );
      }

      Future<void> hoardEveryPage(String shelf) async {
        await press(tester, find.text('Hoard all 3'));
        await shows(tester, find.text('Put these 3 fics on which shelf?'));
        await press(tester, find.text('Every page after this one too'));
        await press(tester, find.text(shelf));
      }

      await openHistory('wren');
      final asked = DateTime.now();
      await hoardEveryPage('Put on To read');

      // This page first, with the way to stop it; the next one only after
      // a while, and so on to the last, which says all are hoarded.
      await shows(
        tester,
        find.text('Hoarding every page: 3 new fics from 1 page so far.'),
      );
      expect(find.text('Stop'), findsOneWidget);
      await shows(
        tester,
        find.text('Hoarding every page: 6 new fics from 2 pages so far.'),
      );
      expect(
        DateTime.now().difference(asked),
        greaterThanOrEqualTo(Reader.turnGap),
      );
      await shows(
        tester,
        find.text('Every page is hoarded: 9 new fics from 3 pages.'),
        within: const Duration(minutes: 2),
      );
      expect(find.text('Stop'), findsNothing);

      // Another reader's list, of other fics: from its second page the
      // site answers "429 Too Many Requests" in place of the third.
      await press(tester, find.byTooltip('Open menu'));
      await press(tester, find.text('Close reader'));
      await openHistory('halted');
      await hoardEveryPage('Put on Reading');
      await shows(
        tester,
        find.text(
          'Stopped after 2 pages: 6 new fics. The site says it is being '
          'asked too often: go on from the next page in a few minutes.',
        ),
        within: const Duration(minutes: 2),
      );
      expect(find.text('Stop'), findsNothing);
      // On the server: the last fic of the first list's last page and of
      // the second list's second page (as the invented site numbers
      // them) are on the shelves chosen, and nothing of the page that was
      // refused is in the hoard.
      expect(await shelves(['3303', '4203', '4301']), [
        'to_read',
        'reading',
        null,
      ]);

      // The reader is left as it was found, for whoever opens a fic next.
      await press(tester, find.byTooltip('Open menu'));
      await press(tester, find.text('Close reader'));
      await shows(tester, find.text('Open your History'));
    },
    skip: !readsFics,
  );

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
