import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/domain/updates/check_record.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_checks.dart';
import 'fake_hoard.dart';
import 'fake_offline.dart';
import 'fake_site.dart';
import 'fics.dart';
import 'pump_app.dart';
import 'reader_screens.dart';

/// What the shelf question of a list its reader keeps on the site offers
/// besides the shelves.
const _everyPage = 'Every page after this one too';

/// The app on a phone that can check its reader's fics while it is closed,
/// at [location]: turned on, a check made this morning, and (with [asks])
/// a site that would not be read without its reader.
Future<FakeChecks> showChecks(
  WidgetTester tester, {
  String location = '/account',
  bool on = true,
  bool allowed = true,
  bool asks = true,
  OldWebView? oldWebView,
}) async {
  final hoard = FakeHoard();
  final store = await stockedPhone(hoard);
  // (One chapter more of a fic than the reader has seen.)
  await hoard.client(token: await store.read(StoreKey.token)).observe([
    {...paperBoats, 'chaptersPosted': 11, 'updatedAt': '2026-06-14'},
  ]);
  if (on) {
    await store.write(StoreKey.checkFics, 'on');
    await store.write(
      StoreKey.lastCheck,
      CheckRecord(
        at: DateTime(2026, 6, 15, 7, 40),
        read: oldWebView == null ? 12 : 0,
        news: 2,
        unread: asks ? 1 : 0,
        oldWebView: oldWebView,
        asks: {
          if (asks)
            'ffn': (fics: 3, url: 'https://www.fanfiction.net/s/555/1/'),
        },
      ).toJson(),
    );
  }
  final checks = FakeChecks()..allowed = allowed;
  await pumpApp(
    tester,
    hoard: hoard,
    store: store,
    location: location,
    reader:
        (FakePhone()
              ..keeping = FakeKeeping()
              ..checks = checks)
            .reader,
    // (As on a phone: a phone that keeps downloads also saves files.)
    saveFile: ({required name, required text}) async => true,
  );
  return checks;
}

/// Every screen, and how the app comes to show it.
final screens = <String, Future<void> Function(WidgetTester tester)>{
  'the reader view': showReaderView,
  'the reader view, the end of a chapter': (tester) =>
      showReaderView(tester, through: 1),
  'the reader view, sepia and Literata': (tester) => showReaderView(
    tester,
    look: const TextLook(
      paper: Paper.sepia,
      font: ReaderFont.literata,
      size: 20,
    ),
  ),
  'the reader view, black and OpenDyslexic, justified': (tester) =>
      showReaderView(
        tester,
        look: const TextLook(
          paper: Paper.black,
          font: ReaderFont.openDyslexic,
          justified: true,
        ),
      ),
  'the reader view, a table and the rarer things': (tester) =>
      showReaderView(tester, chapter: writtenChapter()),
  'the reader view, the rarer things further down': (tester) =>
      showReaderView(tester, chapter: writtenChapter(), through: 1),
  'the reader view, how the text looks': (tester) =>
      showReaderView(tester, panel: true),
  'the reader view, choosing a typeface': (tester) =>
      showReaderView(tester, panel: true, faces: true),
  'the reader view, the keyboard on a link in the text': (tester) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await showReaderView(tester, chapter: linkedChapter());
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  },
  'the reader, a chapter of a fic in the hoard': showReader,
  'the reader, the first chapter read on a phone': (tester) =>
      showReader(tester, firstTime: true),
  'the reader, the menu over a chapter': (tester) =>
      showReader(tester, reading: true, touched: true),
  'the reader, the end of a whole fic': (tester) async {
    final hoard = FakeHoard();
    final phone = FakePhone();
    final last = ao3Chapter(threeRooms, 3);
    phone.site.put(
      last,
      storyPage(threeRooms, here: 3),
      chapter: chapterOf(threeRooms, 3, paragraphs: 5),
    );
    final store = await stockedPhone(hoard);
    await store.write(StoreKey.menuHint, 'shown');
    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: readAddress(last),
      reader: phone.reader,
    );
    await passSeconds(tester, hoard, 1);
  },
  'the reader, a chapter marked read': (tester) =>
      showReader(tester, paragraphs: 2, seconds: 6, touched: true),
  'the reader, a chapter slow to come': (tester) =>
      showReader(tester, slow: true, seconds: 9),
  'the reader, on a phone whose web view is too old': (tester) =>
      showReader(tester, webView: 69),
  'the reader, a fic not in the hoard': (tester) =>
      showReader(tester, hoarded: false),
  'the reader, nobody signed in': (tester) =>
      showReader(tester, signedIn: false),
  'the reader, adjusting the text': (tester) =>
      showReader(tester, touched: true, presses: ['Adjust text']),
  'the reader, the site’s own page': (tester) =>
      showReader(tester, touched: true, presses: ['View site page']),
  'the reader, the menu over the site’s own page': (tester) => showReader(
    tester,
    touched: true,
    presses: ['View site page', 'Open menu'],
  ),
  'the reader, a list of fics on its site': (tester) =>
      showReader(tester, listing: true, seconds: 2),
  'the reader, choosing a shelf for a list of fics': (tester) => showReader(
    tester,
    listing: true,
    seconds: 2,
    presses: ['Hoard the other 3'],
  ),
  'the reader, choosing a shelf for a list its reader keeps on the site':
      (tester) => showReader(
        tester,
        history: true,
        seconds: 2,
        presses: ['Hoard the other 2', _everyPage],
      ),
  'the reader, a list being gone through by itself': (tester) => showReader(
    tester,
    history: true,
    seconds: 2,
    presses: ['Hoard the other 2', _everyPage, 'Put on To read'],
  ),
  'the reader, going through a list stopped': (tester) => showReader(
    tester,
    history: true,
    seconds: 2,
    presses: ['Hoard the other 2', _everyPage, 'Put on To read', 'Stop'],
  ),
  'the reader, a list gone through to its end': (tester) => showReader(
    tester,
    history: true,
    seconds: 2,
    presses: ['Hoard the other 2', _everyPage, 'Put on To read'],
    after: 16,
  ),
  'the reader, a list whose next page did not come': (tester) => showReader(
    tester,
    history: true,
    historyWithout: {2},
    seconds: 2,
    presses: ['Hoard the other 2', _everyPage, 'Put on To read'],
    after: 8,
  ),
  'the reader, a list whose site says it is being asked too often': (tester) =>
      showReader(
        tester,
        history: true,
        historyTooOften: {2},
        seconds: 2,
        presses: ['Hoard the other 2', _everyPage, 'Put on To read'],
        after: 8,
      ),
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
  'signing in, after signing out while the server did not answer':
      (tester) async {
        final hoard = FakeHoard();
        final store = signedInPhone(hoard);
        await pumpApp(tester, hoard: hoard, store: store, location: '/account');
        hoard.unreachable = true;
        await press(tester, 'Sign out');
      },
  'a server that does not answer, in a browser': (tester) async {
    final hoard = FakeHoard();
    final store = signedInPhone(hoard);
    hoard.unreachable = true;
    await pumpApp(tester, hoard: hoard, store: store, inBrowser: true);
  },
  'home with an empty hoard, in a browser': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: signedInPhone(hoard),
      inBrowser: true,
    );
  },
  'creating an account by invite': (tester) async {
    await pumpApp(
      tester,
      hoard: FakeHoard(signup: Signup.invite),
      store: phoneWithServer(),
    );
    await press(tester, 'New here? Create an account');
  },
  'creating an account by invite, refused': (tester) async {
    await pumpApp(
      tester,
      hoard: FakeHoard(signup: Signup.invite),
      store: phoneWithServer(),
    );
    await press(tester, 'New here? Create an account');
    await typeInto(tester, 'Username', 'newcomer');
    await typeInto(
      tester,
      'Password (10 or more characters)',
      'correct horse battery',
    );
    await typeInto(tester, 'Invite code', 'guess');
    await press(tester, 'Create account');
  },
  'creating an account from an invite link, in a browser': (tester) => pumpApp(
    tester,
    hoard: FakeHoard(signup: Signup.invite)..invite(code: 'welcome'),
    inBrowser: true,
    location: '/?invite=welcome',
  ),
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
    'the place at $place, hoard empty': (tester) async {
      final hoard = FakeHoard();
      await pumpApp(
        tester,
        hoard: hoard,
        store: signedInPhone(hoard),
        location: place,
      );
    },
  'the hoard, a link just shared to the app': (tester) async {
    final hoard = FakeHoard();
    final store = await stockedPhone(hoard);
    stockCatalogue(hoard);
    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/share?url=https%3A%2F%2Farchiveofourown.org%2Fworks%2F2',
    );
  },
  'the hoard, something shared that had no link': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/share?text=so+good',
    );
  },
  for (final place in ['/', '/hoard', '/discover', '/discover/browse'])
    'the place at $place, fics shaped like real ones': (tester) async {
      final hoard = FakeHoard();
      await pumpApp(
        tester,
        hoard: hoard,
        store: await realShapedPhone(hoard),
        location: place,
      );
    },
  'Browse, searching the sites with the catalogue': (tester) =>
      showSitesSearched(tester, words: 'lantern'),
  'Browse, most liked first: each site by its own count': (tester) =>
      showSitesSearched(tester, words: 'lantern', liked: true),
  'Browse on a phone, nothing typed: the newest updates everywhere': (tester) =>
      showSitesSearched(tester, words: ''),
  'Browse, a site that lists nothing and one that does not answer': (tester) =>
      showSitesSearched(tester, words: 'treatise', balk: true),
  'Browse, what each site said, opened under the one line': (tester) =>
      showSitesSearched(tester, words: 'treatise', balk: true, opened: true),
  'Browse, a site that says it is being asked too often': (tester) =>
      showSitesSearched(tester, words: 'lantern', tooOften: true, opened: true),
  'Browse, a story forum searched too': (tester) =>
      showSitesSearched(tester, words: 'lantern', forum: true, opened: true),
  'Browse, searches saved, the one shown chosen': (tester) =>
      showSitesSearched(tester, words: 'lantern', saved: _savedTwo),
  'Browse, saving a search': (tester) async {
    await showSitesSearched(tester, words: 'lantern');
    await pressOn(tester, find.text('Save this search'));
  },
  'Browse, saving a search under a name kept already': (tester) async {
    await showSitesSearched(tester, words: 'lanterns', saved: _savedTwo);
    await pressOn(tester, find.text('Save this search'));
    await tester.enterText(find.byType(TextField).last, 'Lanterns');
    await tester.pumpAndSettle();
  },
  'Browse, forgetting a saved search': (tester) async {
    await showSitesSearched(tester, words: 'lantern', saved: _savedTwo);
    await pressOn(tester, find.text('Forget this saved search'));
  },
  "Browse, a story forum's fic in the list": (tester) async {
    await showSitesSearched(tester, words: 'lantern', forum: true);
    await tester.scrollUntilVisible(
      find.text('The Lantern Keeper (Original/Fantasy)'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
  },
  'the hoard, a fic shaped like a real one opened under More': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await realShapedPhone(hoard),
      location: '/hoard',
    );
    await pressOn(tester, find.text('More').first);
  },
  'the hoard, under More, what the squares show in words': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await realShapedPhone(hoard),
      location: '/hoard',
    );
    await pressOn(tester, find.text('More').first);
    final rating = find.text(
      'Rating: Teen And Up Audiences',
      findRichText: true,
    );
    await reveal(tester, rating);
    await Scrollable.ensureVisible(tester.element(rating), alignment: 0.5);
    await tester.pumpAndSettle();
  },
  'the hoard, the keyboard on the app’s name': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/hoard',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  },
  'home with a hoard': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
  },
  'home, the next part of a series, not hoarded': (tester) async {
    final hoard = FakeHoard();
    final phone = await seriesPhone(
      hoard,
      finished: [lampOne],
      seen: [lampTwo],
    );
    await pumpApp(tester, hoard: hoard, store: phone);
    await reveal(tester, find.text("Don't offer this one"));
  },
  'home, the next part of a series, on To read': (tester) async {
    final hoard = FakeHoard();
    final phone = await seriesPhone(
      hoard,
      finished: [lampOne],
      kept: [lampTwo],
    );
    await pumpApp(tester, hoard: hoard, store: phone);
    await reveal(tester, find.text("Don't offer this one"));
  },
  'home, next parts of series nobody has seen': (tester) async {
    final hoard = FakeHoard();
    final phone = await seriesPhone(hoard, finished: [kettleYears]);
    await pumpApp(tester, hoard: hoard, store: phone);
    await reveal(tester, find.text("Don't offer these"));
  },
  'home, a next part nobody has seen': (tester) async {
    final hoard = FakeHoard();
    final phone = await seriesPhone(hoard, finished: [lampOne]);
    await pumpApp(tester, hoard: hoard, store: phone);
    await reveal(tester, find.text("Don't offer this one"));
  },
  'the hoard, the parts of a series': (tester) async {
    final hoard = FakeHoard();
    final phone = await seriesPhone(
      hoard,
      finished: [lampOne],
      kept: [lampThree, lampTwo],
    );
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
  },
  'the hoard, a fic of two series, its More open': (tester) async {
    final hoard = FakeHoard();
    final phone = await seriesPhone(
      hoard,
      finished: [kettleYears, lampOne],
      kept: [lampTwo],
    );
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    await openMore(tester, kettleYears['title'] as String);
    await reveal(tester, find.text('Part 104 of Winter Exchange 2025'));
  },
  'home, further down': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
    await reveal(
      tester,
      find.widgetWithText(OutlinedButton, "Don't ask about this one"),
    );
  },
  'home, several fics just finished': (tester) async {
    final hoard = FakeHoard();
    final phone = await seriesPhone(hoard, finished: [threeRooms, studyInRain]);
    await pumpApp(tester, hoard: hoard, store: phone);
    await reveal(tester, find.text("Don't ask about these"));
  },
  'home, part-way down, news of a fic from somewhere else': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
    await reveal(tester, cardOf('Three Rooms'));
    hoard.observe({
      ...paperBoats,
      'chaptersPosted': (paperBoats['chaptersPosted'] as int) + 1,
      'updatedAt': '2026-06-14',
    });
    await lookAwayAndBack(tester, hoard);
  },
  // A phone on its side, on either device: too low for a bar along the top
  // and another along the bottom.
  'home in a low window': (tester) async {
    tester.view.physicalSize =
        const Size(640, 360) * tester.view.devicePixelRatio;
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
  },
  'the hoard': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/hoard',
    );
  },
  'the hoard, further down among a dozen fics': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await wellStockedPhone(hoard),
      location: '/hoard',
    );
    // (From the third card on: nothing but cards between the bars.)
    final third = cardOf('Barricade Days');
    await reveal(tester, third);
    await Scrollable.ensureVisible(tester.element(third));
    await tester.pumpAndSettle();
  },
  'the hoard, part-way down, a fic hoarded somewhere else': (tester) async {
    final hoard = FakeHoard();
    final phone = await wellStockedPhone(hoard);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    final third = cardOf('Barricade Days');
    await reveal(tester, third);
    await Scrollable.ensureVisible(tester.element(third));
    await tester.pumpAndSettle();
    await hoardElsewhere(hoard, phone, 'Hoarded Elsewhere');
    await lookAwayAndBack(tester, hoard);
  },
  'the hoard, filters open and nothing matching': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/hoard',
    );
    await press(tester, 'Filter and sort');
    await typeInto(tester, 'Search your hoard', 'no such fic');
    await tester.pumpAndSettle();
  },
  'a finished fic being managed': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/hoard',
    );
    await pressOn(tester, shelfChip('Finished'));
    await press(tester, 'More');
    await press(tester, 'More like this');
  },
  'a fic being read, managed, further down': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/hoard',
    );
    await pressOn(tester, shelfChip('Reading'));
    await openMore(tester, 'The Long Way Round');
    await reveal(tester, find.text('Unhoard'));
  },
  'a fic being read, downloaded to the phone, under More': showDownloaded,
  'a fic downloading': (tester) => showDownloaded(tester, stallAt: 3),
  'a download waiting for a site that says it is asked too often': (tester) =>
      showDownloaded(tester, tooOften: true),
  'a download checked for new chapters, nothing new': (tester) async {
    final keeping = await showDownloaded(tester);
    await pressOn(tester, find.text('Check for new chapters'));
    await pumpUntil(
      tester,
      () => keeping.downloads.checked(idOf(longWay)) != null,
      'the check for new chapters',
    );
    await reveal(tester, find.text(_checkedAtNoon));
  },
  'a downloaded fic read with no connection': (tester) async {
    final keeping = await showDownloaded(tester);
    keeping.online = false;
    await pressOn(tester, find.text('Continue at chapter 4'));
    for (var second = 0; second < 2; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
  },
  'the server not answering, fics downloaded to the phone': (tester) async {
    final keeping = await showDownloaded(tester);
    final hoard = keeping.hoard!..unreachable = true;
    keeping.online = false;
    await pumpApp(
      tester,
      hoard: hoard,
      store: keeping.store,
      reader: keeping.phone!.reader,
    );
  },
  'the server not answering, asked before signing out with downloads':
      (tester) async {
        final keeping = await showDownloaded(tester);
        final hoard = keeping.hoard!..unreachable = true;
        keeping.online = false;
        await pumpApp(
          tester,
          hoard: hoard,
          store: keeping.store,
          reader: keeping.phone!.reader,
        );
        await press(tester, 'Sign out of this app instead');
      },
  'account, asked before signing out with downloads on the phone':
      (tester) async {
        final keeping = await showDownloaded(tester);
        await pumpApp(
          tester,
          hoard: keeping.hoard,
          store: keeping.store,
          location: '/account',
          reader: keeping.phone!.reader,
        );
        await press(tester, 'Sign out');
      },
  'signing in, signed out by the server with reading still on the phone':
      (tester) async {
        // A chapter was read from the phone with no connection; every
        // sign-in was ended from somewhere else before the server heard.
        final hoard = FakeHoard();
        final store = await stockedPhone(hoard);
        await store.write(
          StoreKey.outbox,
          '{"reader":"reader","reached":[{"site":"ao3","id":"1234567",'
          '"chapter":4,"reread":false,"at":"2026-06-14T21:10:00.000Z"}],'
          '"places":[]}',
        );
        hoard.endSignIns();
        await pumpApp(
          tester,
          hoard: hoard,
          store: store,
          reader: (FakePhone()..keeping = FakeKeeping()).reader,
        );
        expect(
          find.textContaining('is still here. It is told to the server'),
          findsOneWidget,
        );
      },
  'account on a phone that keeps downloads': (tester) async {
    final hoard = FakeHoard();
    final store = await stockedPhone(hoard);
    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/account',
      reader: (FakePhone()..keeping = FakeKeeping()).reader,
      // (As on a phone: a phone that keeps downloads also saves files.)
      saveFile: ({required name, required text}) async => true,
    );
    await reveal(tester, find.text('Download over mobile data'));
  },
  'account, checking fics for new chapters': (tester) async {
    await showChecks(tester);
    await reveal(tester, find.text('Answer on FanFiction.Net'));
  },
  'account, checks not turned on': (tester) async {
    await showChecks(tester, on: false);
    await reveal(tester, find.text('Check for new chapters over mobile data'));
  },
  'account, checks where notifications are off': (tester) async {
    await showChecks(tester, allowed: false, asks: false);
    await reveal(tester, find.text('Open notification settings'));
  },
  'account, checks where the web view is too old': (tester) async {
    await showChecks(
      tester,
      asks: false,
      oldWebView: const (package: 'part', version: 69),
    );
    await reveal(tester, find.textContaining('or newer is needed'));
  },
  'the hoard, opened from a notification of new chapters': (tester) async {
    final checks = await showChecks(tester, location: '/');
    checks.tap(['ffn:555', 'ao3:1234567']);
    await tester.pumpAndSettle();
  },
  'hoarding a fic': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
    await press(tester, 'Hoard a fic');
  },
  'hoarding a fic, refused': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
    await press(tester, 'Hoard a fic');
    await typeInto(tester, 'Link to the fic', 'https://example.org/a-page');
    await press(tester, 'Hoard it');
  },
  'importing': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/account/import',
    );
  },
  'importing, a list checked': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/account/import',
    );
    await typeInto(
      tester,
      'Links to fics',
      'https://archiveofourown.org/works/4242\n'
          'https://www.fanfiction.net/s/808/1/\n'
          'https://www.fanfiction.net/s/555/1/\n'
          'https://example.org/a-recipe',
    );
    await press(tester, 'Check the list');
    await reveal(tester, find.text('Import 2 fics'));
  },
  'importing, done, and the lists on Archive of Our Own': (tester) async {
    final hoard = FakeHoard();
    final phone = await stockedPhone(hoard);
    await phone.write(StoreKey.ao3Name, 'quillfeather');
    await pumpApp(
      tester,
      hoard: hoard,
      store: phone,
      location: '/account/import',
    );
    await typeInto(
      tester,
      'Links to fics',
      'https://archiveofourown.org/works/4242',
    );
    await press(tester, 'Check the list');
    await press(tester, 'Import 1 fic');
    await reveal(tester, find.text('Open your Bookmarks'));
  },
  'discover, what is suggested': _discover,
  'discover, the details of a fic': (tester) async {
    await _discover(tester);
    await pressOn(
      tester,
      find.descendant(
        of: foundCardOf('Barricade Days'),
        matching: find.textContaining('Show details'),
      ),
    );
  },
  'discover, a fic hoarded and one steered': (tester) async {
    await _discover(tester);
    await pressOn(tester, onFound('Barricade Days', 'More like this'));
    await pressOn(tester, onFound('Kites Over Ba Sing Se', 'Hoard it'));
  },
  'discover, what steers suggestions': (tester) async {
    await _discover(
      tester,
      first: (api) async {
        await api.steer(idOf(oldRoads), Steer.less);
        await api.steerBy(idOf(oldRoads), ['pairing', 'tropes']);
        await api.hide(idOf(elsewhere));
        await api.steer(idOf(studyInRain), Steer.more);
        await api.exclude(['Major Character Death', 'Unhappy Ending']);
      },
    );
    await press(tester, 'What steers your suggestions (5 choices)');
  },
  'discover, nothing to suggest': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      location: '/discover',
    );
  },
  'discover, suggestions that could not be fetched': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
    hoard.unreachable = true;
    await pressOn(tester, placeCalled('Discover'));
  },
  for (final at in ['/discover', '/discover/browse'])
    'the place at $at, a long list, at its end': (tester) async {
      final hoard = FakeHoard();
      final phone = await stockedPhone(hoard);
      stockCatalogue(hoard);
      // (Of a fandom the reader has finished a fic of: all are suggested.)
      for (var n = 1; n <= 45; n++) {
        hoard.observe(
          fic(
            id: '${5000 + n}',
            title: 'Barricade ${'$n'.padLeft(2, '0')}',
            authors: ['writer$n'],
            fandoms: ['Les Misérables - Victor Hugo'],
            relationships: [],
            tags: [],
            summary: null,
          ),
        );
      }
      await pumpApp(tester, hoard: hoard, store: phone, location: at);
      await reveal(tester, find.text('That is all of them.'));
    },
  'discover, the catalogue': (tester) =>
      _discover(tester, at: '/discover/browse'),
  'discover, the catalogue searched': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await searchCatalogue(tester, 'slow burn');
  },
  'discover, the search tips': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await press(tester, 'Show search tips');
  },
  'discover, a fandom to choose': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await openFilters(tester);
    await typeInto(tester, 'Any fandom', 'a');
    // (The box is brought up the screen to give what it offers room.)
    await tester.pumpAndSettle();
  },
  'discover, the filter string offering keys': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await openFilters(tester);
    await pressOn(tester, find.widgetWithText(TextField, 'Filter string'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Filter string'),
      'rating:teen ',
    );
    await tester.pumpAndSettle();
  },
  'discover, the filter string offering fandoms': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await openFilters(tester);
    await pressOn(tester, find.widgetWithText(TextField, 'Filter string'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Filter string'),
      'rating:teen fandom:',
    );
    await tester.pumpAndSettle();
  },
  'discover, the keyboard on what the filter string offers': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await openFilters(tester);
    await pressOn(tester, find.widgetWithText(TextField, 'Filter string'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
  },
  'discover, the keyboard on a fandom to choose': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await openFilters(tester);
    await typeInto(tester, 'Any fandom', 'a');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
  },
  'discover, the filters with things chosen': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await openFilters(tester);
    await press(tester, 'Teen');
    await press(tester, 'Hurt/Comfort');
    await typeInto(tester, 'Any fandom', 'avat');
    await press(tester, 'Avatar: The Last Airbender (2)');
    await reveal(tester, find.textContaining(RegExp('^Filters')));
  },
  'discover, the filters further down': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await openFilters(tester);
    await typeInto(
      tester,
      'Filter string',
      'fandom:"Avatar: The Last Airbender" character:Zuko -tag:angst '
          'category:gen words>10k complete:yes',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Tags to leave out'));
  },
  'discover, nothing matches': (tester) async {
    await _discover(tester, at: '/discover/browse');
    await searchCatalogue(tester, 'zeppelin');
  },
  'account, a connection code made': (tester) async {
    await _account(tester);
    await press(tester, 'Create connection code');
    await reveal(tester, find.text('Copy code'));
  },
  'account, a device token made': (tester) async {
    await _account(
      tester,
      first: (api) async {
        final bridge = await api.createToken('Kobo bridge');
        await _hoard.client(token: bridge.token).library();
      },
    );
    await typeInto(tester, 'Name for a new token', 'Reading tablet');
    await press(tester, 'Create token');
    await reveal(tester, listedCalled('Reading tablet'));
  },
  'account, asked before removing a token': (tester) async {
    await _account(tester, first: (api) => api.createToken('Kobo bridge'));
    await press(tester, 'Remove token');
  },
  'account, invites': (tester) async {
    await _account(
      tester,
      first: (api) async {
        final invite = await api.createInvite(note: 'Wren');
        await _hoard.client().createAccount(
          username: 'wren',
          password: 'correct horse battery',
          invite: invite.code,
        );
      },
    );
    await typeInto(tester, 'Who is it for? (optional)', 'Ash');
    await press(tester, 'Create invite');
    await reveal(tester, listedCalled('Wren'));
  },
  'account, the password and the data': (tester) async {
    await _account(tester, inBrowser: true);
    await reveal(tester, find.text('Read the privacy page'));
  },
  'account, a password too short': (tester) async {
    await _account(tester);
    await typeInto(tester, 'Current password', 'correct horse battery');
    await typeInto(tester, 'New password', 'short');
    await pressOn(
      tester,
      find.widgetWithText(OutlinedButton, 'Change password'),
    );
  },
  'account, the ways out': (tester) async {
    await _account(tester);
    await reveal(tester, find.text('Delete my account'));
  },
  'account, asked before another server': (tester) async {
    await _account(tester);
    await press(tester, 'Use another server');
  },
  'account, asked before deleting': (tester) async {
    await _account(tester);
    await press(tester, 'Delete my account');
  },
  'account, deleting refused': (tester) async {
    await _account(tester);
    await press(tester, 'Delete my account');
    await typeInto(tester, 'Your password', 'not the password');
    await pressOn(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete my account'),
      ),
    );
  },
  'account, of someone who runs the server': (tester) async {
    await _account(tester, username: 'keeper');
  },
  'account, of someone who runs the server, the ways out': (tester) async {
    await _account(tester, username: 'keeper');
    await reveal(tester, find.text('Delete account'));
  },
  'account, signed in elsewhere too': (tester) async {
    await _account(
      tester,
      first: (_) async {
        for (var times = 0; times < 2; times++) {
          await _hoard.client().signIn(
            username: 'reader',
            password: 'correct horse battery',
          );
        }
      },
    );
  },
  'account, that could not be loaded': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: signedInPhone(hoard),
      location: '/account',
      whenStarted: () => hoard.unreachable = true,
    );
  },
  'people': _people,
  'people, what can be done to one': (tester) async {
    await _people(tester);
    await press(tester, 'Manage wren');
  },
  'people, asked before deleting with everyone let in': (tester) async {
    await _people(tester);
    await press(tester, 'Manage wren');
    await press(tester, 'Delete wren and the 2 people they invited');
  },
  'people, refused': (tester) async {
    await _account(tester, at: '/account/people');
  },
  'your reading': (tester) => showReading(tester, readForMonths),
  'your reading, by fandom, pairing and tag': (tester) async {
    await showReading(tester, readForMonths);
    await reveal(tester, find.text('By tag'));
  },
  'your reading, how it is counted': (tester) async {
    await showReading(tester, readForMonths);
    await reveal(tester, find.textContaining('before an import'));
  },
  'your reading, the first chapters': (tester) =>
      showReading(tester, readALittle),
  'your reading, nothing read yet': (tester) => showReading(tester, null),
  'your reading, on a server that cannot say': (tester) =>
      showReading(tester, null, failing: serverWithoutReads),
  'privacy': (tester) => _account(tester, at: '/account/privacy'),
  'privacy, who to ask': (tester) async {
    await _account(tester, at: '/account/privacy');
    await reveal(tester, find.text('Open the contact address'));
  },
  'privacy, on a server with few readers': (tester) async {
    await _account(tester, at: '/account/privacy');
    await reveal(
      tester,
      find.textContaining('On a server with only a few readers'),
    );
  },
  'privacy, a phone that checks for new chapters': (tester) async {
    await _account(tester, at: '/account/privacy');
    await reveal(tester, find.textContaining('passes through nobody else'));
  },
  'privacy, before signing in': (tester) async {
    await pumpApp(
      tester,
      hoard: FakeHoard(contact: 'mailto:keeper@hoard.example'),
      store: phoneWithServer(),
    );
    await press(tester, 'Read the privacy page');
  },
  'a hoard that could not be fetched': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: await stockedPhone(hoard),
      whenStarted: () => hoard.unreachable = true,
    );
  },
};

/// What a download checked at the server's noon says, on a phone in this
/// machine's time zone: the time is written as the phone has it.
final String _checkedAtNoon = () {
  final at = DateTime.utc(2026, 6, 15, 12).toLocal();
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = '${at.minute}'.padLeft(2, '0');
  final half = at.hour < 12 ? 'AM' : 'PM';
  return 'Checked at $hour:$minute $half: no new chapters.';
}();

/// Words each screen of [screens] shows, and the fewest others do: an entry
/// that ends anywhere else (a spinner, an empty page, the screen before)
/// is found out before its screen is checked.
final screenSays = <String, String>{
  'the reader view': '“I could,” she agreed. She did not intend to.',
  'the reader view, the end of a chapter': 'End of chapter 3 of 12',
  'the reader view, sepia and Literata':
      '“I could,” she agreed. She did not intend to.',
  'the reader view, black and OpenDyslexic, justified':
      '“I could,” she agreed. She did not intend to.',
  'the reader view, a table and the rarer things':
      'LOW  06:10  bar shows\nHIGH 12:25  bar under',
  'the reader view, the rarer things further down': 'End of chapter 4 of 12',
  'the reader view, how the text looks': 'How the text looks',
  'the reader view, choosing a typeface':
      'Heavy at the bottom; some dyslexic readers find it easier.',
  'the reader view, the keyboard on a link in the text':
      'Part of the Harbour Lights, with the tide tables drawn up by gull.',
  'the reader, a chapter of a fic in the hoard':
      'Paragraph 2. It went on raining over the harbour, and the '
      'ledger stayed open on the desk where it had been left.',
  'the reader, the first chapter read on a phone':
      "Touch the page for the menu: text, the site's page, closing the "
      'reader and more.',
  'the reader, the menu over a chapter': 'View site page',
  'the reader, the end of a whole fic': 'Leave kudos on its site',
  'the reader, a chapter marked read': 'Chapter 4 of 7 marked read.',
  'the reader, a chapter slow to come': 'Still waiting for the site’s page.',
  'the reader, on a phone whose web view is too old':
      'Update Android System WebView',
  'the reader, a fic not in the hoard':
      'Unhoarded: this fic is not in your hoard.',
  'the reader, nobody signed in':
      'Sign in to Fic Hoard to keep your place here.',
  'the reader, adjusting the text': 'How the text looks',
  'the reader, the site’s own page': 'Use reader view',
  'the reader, the menu over the site’s own page': 'Use reader view',
  'the reader, a list of fics on its site':
      '2 of the 5 fics on this page are hoarded.',
  'the reader, choosing a shelf for a list of fics':
      'Put on Waiting until it is finished',
  'the reader, choosing a shelf for a list its reader keeps on the site':
      _everyPage,
  'the reader, a list being gone through by itself':
      'Hoarding every page: 2 new fics from 1 page so far.',
  'the reader, going through a list stopped':
      'Stopped after 1 page: 2 new fics. '
      '3 of the 3 fics on this page are hoarded.',
  'the reader, a list gone through to its end':
      'Every page is hoarded: 6 new fics from 3 pages.',
  'the reader, a list whose next page did not come':
      'Stopped after 1 page: 2 new fics. The next page of the list did '
      'not come: open it again to go on from it.',
  'the reader, a list whose site says it is being asked too often':
      'Stopped after 1 page: 2 new fics. The site says it is being asked '
      'too often: go on from the next page in a few minutes.',
  'the first screen': 'Keep track of the fics you are reading.',
  'choosing a server': 'Server address',
  'choosing a server, refused': 'Enter the address first.',
  'signing in': 'New here? Create an account',
  'signing in, refused': 'Fill in every box first.',
  'signing in, in a browser': 'New here? Create an account',
  'signing in, after signing out while the server did not answer':
      'Signed out of this app. The server could not be told: use "Sign '
      'out everywhere else" from another sign-in to be sure.',
  'a server that does not answer, in a browser':
      'Sign out of this browser instead',
  'home with an empty hoard, in a browser':
      'On a phone: install this app from your browser menu, then use '
      'Share on any fic page.',
  'creating an account by invite': 'This server is invite-only for now.',
  'creating an account by invite, refused':
      'That invite code is not valid, or has been used.',
  'creating an account from an invite link, in a browser':
      'You have been invited. Choose a username and password to start.',
  'signing in to a closed server':
      'This server is not taking new accounts. To get one, ask the '
      'person who runs it.',
  'a server that does not answer': 'Sign out of this app instead',
  'the place at /, hoard empty': 'Hoard your first fic',
  'the place at /discover, hoard empty':
      'Hoard a few fics you like first: suggestions are built from '
      'your shelves.',
  'the place at /hoard, hoard empty':
      'Your hoard is empty. Every dragon starts with one.',
  'the place at /account, hoard empty': 'Signed in here only.',
  'the hoard, a link just shared to the app':
      'Not started · 20 chapters · 90,000 words',
  'the hoard, something shared that had no link':
      'There was no fic link in what was shared.',
  'the place at /, fics shaped like real ones':
      'Nothing new. Fics on your shelves appear here when they get new '
      'chapters or are completed.',
  'the place at /hoard, fics shaped like real ones': 'Reading  1',
  'the place at /discover, fics shaped like real ones':
      'AO3 · Words: 302,117 · Chapters: 64/80',
  'the place at /discover/browse, fics shaped like real ones': 'Your fandoms:',
  'Browse, searching the sites with the catalogue': '3 fics',
  'Browse, most liked first: each site by its own count':
      'Most liked (kudos, favs)',
  'Browse on a phone, nothing typed: the newest updates everywhere':
      'Your fandoms:',
  'Browse, a site that lists nothing and one that does not answer':
      '1 fic · 1 site had trouble',
  'Browse, what each site said, opened under the one line':
      'Open Archive of Our Own’s search',
  'Browse, a site that says it is being asked too often':
      'FanFiction.Net says it is being asked too often. Try again in a few '
      'minutes.',
  'Browse, a story forum searched too': 'SpaceBattles: 1 fic, all it has',
  'Browse, searches saved, the one shown chosen': 'Forget this saved search',
  'Browse, saving a search':
      'Kept with your account, on every device you sign in on.',
  'Browse, saving a search under a name kept already':
      'Takes the place of the saved search of that name.',
  'Browse, forgetting a saved search':
      'Forget the saved search “Lanterns”? What it searches for stays as it '
      'is.',
  "Browse, a story forum's fic in the list":
      'Ba Sing Se, after. Zuko learns to make tea again.',
  'the hoard, a fic shaped like a real one opened under More':
      'Aizawa Shouta | Eraserhead/Yamada Hizashi | Present Mic',
  'the hoard, under More, what the squares show in words':
      'Archive Warnings: Creator Chose Not To Use Archive Warnings',
  // (What comes up beside the app's name, with the keyboard on it.)
  'the hoard, the keyboard on the app’s name': 'Go to Home',
  'home with a hoard': 'In progress · updated 2 weeks ago',
  'home, the next part of a series, not hoarded':
      'The Lamplighter’s Apprentice',
  'home, the next part of a series, on To read': 'The Lamplighter’s Apprentice',
  'home, next parts of series nobody has seen':
      'Part 105 of Winter Exchange 2025',
  'home, a next part nobody has seen': 'Open the series',
  'the hoard, the parts of a series': 'Part 1 of The Baker Street Lamps',
  'the hoard, a fic of two series, its More open': 'Series:',
  'home, further down': 'Just finished: want more like it?',
  'home, several fics just finished': "Don't ask about these",
  'home, part-way down, news of a fic from somewhere else': 'News of 1 fic:',
  'home in a low window': 'New since you last looked',
  'the hoard': 'You finished it Jun 13, 2026 · 3 chapters · 9,800 words',
  'the hoard, further down among a dozen fics':
      'Chapter 5 of 9 · 4 chapters to read',
  'the hoard, part-way down, a fic hoarded somewhere else': '1 new fic:',
  'the hoard, filters open and nothing matching':
      'No fics match your search and filters.',
  'a finished fic being managed':
      'More like this because of its… (tick none for all of it)',
  'a fic being read, managed, further down': 'Sherlock Holmes/John Watson',
  'a fic being read, downloaded to the phone, under More':
      'Downloaded: 7 chapters, Jun 15, 2026',
  'a fic downloading': 'Downloading: 2 of 7 chapters',
  'a download waiting for a site that says it is asked too often':
      'The site says it is being asked too often. The download goes on by '
      'itself in a few minutes.',
  'a download checked for new chapters, nothing new': _checkedAtNoon,
  'a downloaded fic read with no connection': 'The kept text of chapter 4.',
  'the server not answering, fics downloaded to the phone':
      'Downloaded to this phone',
  'the server not answering, asked before signing out with '
          'downloads':
      'Sign out anyway',
  'account, asked before signing out with downloads on the phone':
      'Sign out? The fic downloaded to this phone is deleted.',
  'signing in, signed out by the server with reading still on the phone':
      'What you read on this phone without the server is still here. It is '
      'told to the server when you sign in again.',
  'account on a phone that keeps downloads': 'Keep my Reading shelf downloaded',
  'account, checking fics for new chapters':
      'Last check: Jun 15, 2026, 7:40 AM. 12 fics read; 2 fics have news.',
  'account, checks not turned on': 'Check my fics for new chapters',
  'account, checks where notifications are off': 'Open notification settings',
  'account, checks where the web view is too old':
      'Last check: Jun 15, 2026, 7:40 AM. No fic was read; 2 fics have news.',
  'the hoard, opened from a notification of new chapters': 'New in 2 fics',
  'hoarding a fic':
      'Any page of the fic on Archive of Our Own, FanFiction.Net, '
      'SpaceBattles or Sufficient Velocity.',
  'hoarding a fic, refused':
      'That is not the link of a fic on Archive of Our Own, '
      'FanFiction.Net, SpaceBattles or Sufficient Velocity. Check it and try '
      'again.',
  'importing': 'Check the list',
  'importing, a list checked':
      '1 more is already in your hoard and will not be touched.',
  'importing, done, and the lists on Archive of Our Own':
      'Fics you set aside. "To read" is the shelf for these.',
  'discover, what is suggested': '2 suggestions',
  'discover, the details of a fic':
      "The summary is the author's own, as posted.",
  'discover, a fic hoarded and one steered': 'Hoarded: To read',
  'discover, what steers suggestions':
      'Less like this (only its pairing, tropes and tags)',
  'discover, nothing to suggest':
      'Nothing to suggest yet. Suggestions are chosen from fics this '
      'server has seen (4 fics so far) that share something with your '
      'shelves. It learns about more fics as you browse with the '
      'browser script.',
  'discover, suggestions that could not be fetched':
      'Could not load this list: The server did not answer. Check your '
      'connection and try again.',
  'the place at /discover, a long list, at its end': 'That is all of them.',
  'the place at /discover/browse, a long list, at its end':
      'In progress · updated 3 years ago · may be abandoned',
  'discover, the catalogue': 'Les Misérables - Victor Hugo',
  'discover, the catalogue searched':
      'Sherlock Holmes/John Watson · Slow Burn · Hurt/Comfort',
  'discover, the search tips':
      'tag:"slow burn" -tag:angst  with one tag and without another',
  'discover, a fandom to choose': 'Sherlock Holmes - Arthur Conan Doyle (3)',
  'discover, the filter string offering keys':
      'teen, mature, …; several: teen,mature',
  'discover, the filter string offering fandoms': '1 fic',
  'discover, the keyboard on what the filter string offers':
      'teen, mature, …; several: teen,mature',
  'discover, the keyboard on a fandom to choose':
      'Sherlock Holmes - Arthur Conan Doyle (3)',
  'discover, the filters with things chosen': 'Filters (3 chosen)',
  'discover, the filters further down': 'Filters (6 chosen)',
  'discover, nothing matches': 'Nothing unhoarded matches.',
  'account, a connection code made':
      'Your connection code. It is not shown again.',
  'account, a device token made': 'Last used Jun 15, 2026',
  'account, asked before removing a token':
      'Remove the token "Kobo bridge"? The device using it will stop '
      'syncing.',
  'account, invites': 'Send this link. It is not shown again.',
  'account, the password and the data':
      'Everything this server holds about you, as one file.',
  'account, a password too short': 'A password needs 10 or more characters.',
  'account, the ways out': 'Delete my account',
  'account, asked before another server': 'Disconnect',
  'account, asked before deleting': 'Delete your account?',
  'account, deleting refused': 'Wrong password.',
  'account, of someone who runs the server': 'Signed in as keeper',
  'account, of someone who runs the server, the ways out':
      'Your account helps run this server, so it cannot be deleted '
      "here: take it off the server's admin list first.",
  'account, signed in elsewhere too': 'Sign out everywhere else',
  'account, that could not be loaded':
      'Could not load your account: The server did not answer. Check '
      'your connection and try again.',
  'people': 'Manage ash',
  'people, what can be done to one':
      'Delete wren and the 2 people they invited',
  'people, asked before deleting with everyone let in':
      'Delete wren AND the 2 people they invited (directly or through '
      'others)? All of their data is erased. This cannot be undone.',
  'people, refused':
      'Could not load the list: Only the people who run this server '
      'can do that.',
  'your reading': '4 fics finished',
  'your reading, by fandom, pairing and tag': 'By tag',
  'your reading, how it is counted':
      '2 chapters you had read before an import are not counted.',
  'your reading, the first chapters': 'No fic finished yet',
  'your reading, nothing read yet': 'Go to your hoard',
  'your reading, on a server that cannot say':
      'Your server cannot do this yet: it needs a newer version of Fic '
      'Hoard.',
  'privacy':
      'Each place you are signed in, and each device token: its name, when '
      'it was made and when it was last used. A sign-in unused for 90 days '
      'is removed. For 30 days after you sign in, a scrambled note of the '
      'network address you signed in from.',
  'privacy, who to ask':
      'Each place you are signed in, and each device token: its name, when '
      'it was made and when it was last used. A sign-in unused for 90 days '
      'is removed. For 30 days after you sign in, a scrambled note of the '
      'network address you signed in from.',
  'privacy, on a server with few readers':
      'Each place you are signed in, and each device token: its name, when '
      'it was made and when it was last used. A sign-in unused for 90 days '
      'is removed. For 30 days after you sign in, a scrambled note of the '
      'network address you signed in from.',
  'privacy, a phone that checks for new chapters':
      'When your phone checks for new chapters',
  'privacy, before signing in': 'Go back to sign in',
  'a hoard that could not be fetched':
      'Your hoard could not be fetched. The server did not answer. '
      'Check your connection and try again.',
};

/// Discover, for a reader with a hoard, on a server that has seen fics
/// they do not have. [first] is what they did before opening the app.
Future<void> _discover(
  WidgetTester tester, {
  String at = '/discover',
  Future<void> Function(HoardApi api)? first,
}) async {
  final hoard = FakeHoard();
  final phone = await stockedPhone(hoard);
  stockCatalogue(hoard);
  if (first != null) {
    final api = hoard.client(token: await phone.read(StoreKey.token));
    await first(api);
    api.close();
  }
  await pumpApp(tester, hoard: hoard, store: phone, location: at);
}

// The server of the scenario being shown: for what a scenario does as
// someone else, before the app is opened.
late FakeHoard _hoard;

/// Account, on a server that takes people by invite and is run by
/// "keeper". [first] is what [username] did before opening the app.
Future<void> _account(
  WidgetTester tester, {
  String username = 'reader',
  String at = '/account',
  bool inBrowser = false,
  Future<void> Function(HoardApi api)? first,
}) async {
  final hoard = _hoard = FakeHoard(
    admins: {'keeper'},
    invitesPerUser: 2,
    signup: Signup.invite,
    contact: 'mailto:keeper@hoard.example',
  );
  final phone = signedInPhone(hoard, username: username);
  if (first != null) {
    final api = hoard.client(token: await phone.read(StoreKey.token));
    await first(api);
    api.close();
  }
  await pumpApp(
    tester,
    hoard: hoard,
    store: phone,
    location: at,
    inBrowser: inBrowser,
    saveFile: inBrowser ? ({required name, required text}) async => true : null,
  );
}

/// What a server from before it could be asked for the reading log answers.
const serverWithoutReads = ApiError(
  status: 404,
  code: 'not_found',
  message: 'Nothing here.',
);

/// "Your reading", of someone whose account was made in January (or
/// [since]) and who has done [read] from then on.
Future<FakeHoard> showReading(
  WidgetTester tester,
  Future<void> Function(FakeHoard hoard, HoardApi api)? read, {
  ApiFailure? failing,
  DateTime? since,
}) async {
  final hoard = FakeHoard();
  final today = hoard.now;
  hoard.now = since ?? DateTime.utc(2026, 1, 9, 12);
  final phone = signedInPhone(hoard);
  final api = hoard.client(token: await phone.read(StoreKey.token));
  await read?.call(hoard, api);
  api.close();
  hoard.now = today;
  await pumpApp(
    tester,
    hoard: hoard,
    store: phone,
    location: '/account/reading',
    whenStarted: () => hoard.failing = failing,
  );
  return hoard;
}

/// Some months of reading: fics finished, one of them on a day in March,
/// one brought in finished, one moved to Finished by hand; two months with
/// nothing; and names as long as sites have them.
Future<void> readForMonths(FakeHoard hoard, HoardApi api) async {
  final lighthouse = fic(
    id: '9001',
    title: 'The Lighthouse Keeper Counts the Ships',
    tags: ['Slow Burn', 'Lighthouses', 'Letters', 'Epistolary', 'Winter'],
    chapters: 24,
    planned: 24,
    complete: true,
    words: 118400,
  );
  final embers = fic(
    site: 'ffn',
    id: '9002',
    title: 'Embers Under Snow',
    fandoms: ['Avatar: The Last Airbender'],
    relationships: ['Katara/Zuko'],
    tags: ['Hurt/Comfort'],
    chapters: 12,
    complete: true,
    words: 52300,
  );
  final brought = fic(
    id: '9003',
    title: 'Tea for the Dragon',
    fandoms: ['Original Work'],
    relationships: [],
    tags: ['Slow Burn', 'Dragons'],
    chapters: 3,
    planned: 3,
    complete: true,
    words: 8100,
  );
  await api.observe([
    lighthouse,
    embers,
    brought,
    threeRooms,
    longWay,
    paperBoats,
  ]);
  await api.importWorks([
    ImportWork(work: idOf(brought), status: Shelf.finished, chapter: 3),
    ImportWork(work: idOf(paperBoats), status: Shelf.reading, chapter: 2),
  ]);
  hoard.now = DateTime.utc(2026, 1, 20, 20);
  await api.progress(idOf(lighthouse), chapter: 9);
  hoard.now = DateTime.utc(2026, 2, 3, 20);
  await api.progress(idOf(lighthouse), chapter: 24);
  hoard.now = DateTime.utc(2026, 5, 11, 20);
  await api.progress(idOf(embers), chapter: 12);
  await api.progress(idOf(longWay), chapter: 4);
  hoard.now = DateTime.utc(2026, 6, 13, 20);
  await api.hoard(idOf(threeRooms));
  hoard.now = DateTime.utc(2026, 6, 14, 20);
  await api.move(idOf(threeRooms), Shelf.finished);
  await api.progress(idOf(longWay), chapter: 5);
}

/// The first days with the app: chapters of two fics, and none finished.
Future<void> readALittle(FakeHoard hoard, HoardApi api) async {
  await api.observe([longWay, paperBoats]);
  hoard.now = DateTime.utc(2026, 6, 12, 20);
  await api.progress(idOf(longWay), chapter: 3);
  await api.progress(idOf(paperBoats), chapter: 2);
}

/// The people on a server, for whoever runs it: some let in by others,
/// one suspended.
Future<void> _people(WidgetTester tester) async {
  final hoard = FakeHoard(
    admins: {'keeper'},
    invitesPerUser: 2,
    signup: Signup.invite,
  );
  final phone = signedInPhone(hoard, username: 'keeper');
  final keeper = hoard.client(token: await phone.read(StoreKey.token));
  var host = keeper;
  for (final name in ['wren', 'ash', 'birch']) {
    final invite = await host.createInvite();
    host = hoard.client(
      token: (await hoard.client().createAccount(
        username: name,
        password: 'correct horse battery',
        invite: invite.code,
      )).token,
    );
  }
  await keeper.suspend('birch', suspended: true);
  await pumpApp(
    tester,
    hoard: hoard,
    store: phone,
    location: '/account/people',
  );
}

/// Two searches saved on a phone, as the app keeps them: the first is
/// Browse's search for "lantern", everywhere Browse searches first.
const List<SavedSearch> _savedTwo = [
  SavedSearch(
    name: 'Lanterns',
    query: BrowseQuery(q: 'lantern'),
    places: {'server', 'ao3', 'ffn'},
  ),
  SavedSearch(
    name: 'Avatar, teen hurt/comfort',
    query: BrowseQuery(
      filters:
          'fandom:"Avatar: The Last Airbender" rating:teen genre:hurt/comfort',
      sort: BrowseOrder.liked,
    ),
    places: {'ao3'},
  ),
];

/// Browse on a phone that reads the sites' searches, [words] searched in
/// every place (none: Browse as it is come to, each place's newest):
/// Archive of Our Own and FanFiction.Net list fics shaped like real ones;
/// or, when [balk], one lists nothing and the other does not answer.
///
/// With [forum], SpaceBattles is ticked too, and its story library lists a
/// thread whose title has the words.
///
/// With [liked], the list is sorted most liked first: Archive of Our Own's
/// search is asked for it, and FanFiction.Net's cannot be.
///
/// With [saved], the reader's account keeps those searches saved.
///
/// With [opened], the line that counts what came is pressed: what each
/// place said is shown under it.
Future<void> showSitesSearched(
  WidgetTester tester, {
  required String words,
  bool balk = false,
  bool forum = false,
  bool liked = false,
  bool tooOften = false,
  bool opened = false,
  List<SavedSearch> saved = const [],
}) async {
  final hoard = FakeHoard();
  final phone = FakePhone()..lister = FakeLister();
  if (forum) {
    phone.lister!.put(
      siteListing('sb', words),
      listingOf([
        {
          ...fic(
            site: 'sb',
            id: '4242',
            title: 'The Lantern Keeper (Original/Fantasy)',
            authors: ['Quillfeather'],
            fandoms: ['original'],
            relationships: [],
            tags: ['fantasy', 'slow burn'],
            summary: null,
            chapters: 14,
            planned: null,
            words: 130000,
            updatedAt: '2026-06-18',
          ),
          'characters': ['mira vell'],
        },
      ]),
    );
  }
  if (balk) {
    phone.lister!.put(siteListing('ffn', words), null);
  } else {
    phone.lister!
      ..put(
        siteListing('ao3', words),
        listingOf([
          {
            ...fic(
              id: '40001',
              title: 'Lantern Season',
              authors: ['wickandwax', 'second_hand'],
              fandoms: ['Les Misérables - Victor Hugo'],
              relationships: ['Enjolras/Grantaire'],
              tags: ['Fluff', 'Festivals', 'Pining'],
              summary:
                  'Every June the city hangs its lanterns, and every June '
                  'Grantaire says he will not go.',
              chapters: 3,
              planned: 5,
              words: 12480,
              updatedAt: '2026-06-20',
            ),
            'rating': 'General Audiences',
            'categories': ['M/M'],
            'warnings': ['No Archive Warnings Apply'],
            'likes': 1204,
            'follows': 233,
            'comments': 187,
            'hits': 15020,
            'characters': ['Enjolras', 'Grantaire'],
            'language': 'English',
          },
          {...treatise, 'updatedAt': '2026-06-10'},
        ]),
      )
      ..put(
        siteListing('ffn', words),
        listingOf([
          {
            ...fic(
              site: 'ffn',
              id: '40101',
              title: 'Kites and Lanterns',
              authors: ['windrider'],
              fandoms: ['Avatar: Last Airbender'],
              relationships: [],
              tags: ['Friendship', 'Hurt/Comfort'],
              summary: 'Ba Sing Se, after. Zuko learns to make tea again.',
              chapters: 7,
              planned: null,
              words: 23100,
              updatedAt: '2026-06-15',
            ),
            'rating': 'T',
            'language': 'English',
            'likes': 310,
            'follows': 402,
            'comments': 96,
          },
        ]),
      );
  }
  if (tooOften) {
    phone.lister!.put(siteListing('ffn', words), const TooOften());
  }
  if (liked) {
    // (The same fics, as the site lists them most liked first.)
    phone.lister!.put(
      listingIn('ao3', words, order: BrowseOrder.liked).address!,
      await phone.lister!.read(siteListing('ao3', words)),
    );
  }
  final store = await realShapedPhone(hoard);
  if (forum) await store.write(StoreKey.searchIn, 'server,ao3,ffn,sb');
  if (saved.isNotEmpty) {
    final account = hoard.client(token: await store.read(StoreKey.token));
    for (final search in saved) {
      await account.keepSearch(search);
    }
    account.close();
  }
  await pumpApp(
    tester,
    hoard: hoard,
    store: store,
    location: '/discover/browse',
    reader: phone.reader,
  );
  // (Nothing typed: Browse as it is come to, every place's newest.)
  if (words.isNotEmpty) {
    await typeInto(tester, 'Search your server and the sites', words);
    await tester.testTextInput.receiveAction(TextInputAction.search);
  }
  // (The sites are asked once the search has stayed as it is.)
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  if (liked) {
    await choose(tester, 'Sort by', 'Most liked (kudos, favs)');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }
  // (What each place said is under the one line that counts the fics.)
  if (opened) await openSites(tester);
}

/// The hoard on a phone that keeps downloads, the fic being read opened
/// under More after it was downloaded: all seven chapters, or (with
/// [stallAt]) as far as the one before that, still going; or ([tooOften])
/// not begun, its site saying it is asked too often.
Future<FakeKeeping> showDownloaded(
  WidgetTester tester, {
  int? stallAt,
  bool tooOften = false,
}) async {
  final hoard = FakeHoard();
  final store = await stockedPhone(hoard);
  await store.write(StoreKey.menuHint, 'shown');
  final keeping = FakeKeeping()
    ..post(longWay, 7)
    ..stallAt = stallAt
    ..tooOften = tooOften
    ..hoard = hoard
    ..store = store;
  final phone = FakePhone()..keeping = keeping;
  keeping.phone = phone;
  await pumpApp(
    tester,
    hoard: hoard,
    store: store,
    location: '/hoard',
    reader: phone.reader,
  );
  await pressOn(tester, shelfChip('Reading'));
  await openMore(tester, 'The Long Way Round');
  await pressOn(tester, find.text('Download for offline reading'));
  final fic = idOf(longWay);
  await pumpUntil(
    tester,
    () => tooOften
        ? keeping.downloads.leftAlone(fic)
        : stallAt == null
        ? keeping.ended(fic)
        : keeping.downloads.running(fic)?.got == stallAt - 1,
    tooOften
        ? 'the download put off'
        : stallAt == null
        ? 'the download'
        : 'the download, up to chapter $stallAt',
  );
  await reveal(tester, find.text('On this phone'));
  if (stallAt == null && !tooOften) {
    // (On the server's clock: the same in every picture, whatever the day.)
    expect(find.text('Downloaded: 7 chapters, Jun 15, 2026'), findsOneWidget);
  }
  return keeping;
}
