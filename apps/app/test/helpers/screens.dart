import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_hoard.dart';
import 'fake_offline.dart';
import 'fake_site.dart';
import 'fics.dart';
import 'pump_app.dart';
import 'reader_screens.dart';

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
  'the reader, a chapter of a fic in the hoard': showReader,
  'the reader, the first chapter read on a phone': (tester) =>
      showReader(tester, firstTime: true),
  'the reader, the menu over a chapter': (tester) =>
      showReader(tester, reading: true, touched: true),
  'the reader, a chapter marked read': (tester) =>
      showReader(tester, paragraphs: 2, seconds: 6, touched: true),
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
  'Browse, a story forum searched too': (tester) =>
      showSitesSearched(tester, words: 'lantern', forum: true),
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
  'the hoard, a fic shaped like a real one opened under Manage':
      (tester) async {
        final hoard = FakeHoard();
        await pumpApp(
          tester,
          hoard: hoard,
          store: await realShapedPhone(hoard),
          location: '/hoard',
        );
        await pressOn(tester, find.textContaining('Manage: shelf').first);
      },
  'home with a hoard': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
  },
  'home, further down': (tester) async {
    final hoard = FakeHoard();
    await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));
    await reveal(
      tester,
      find.widgetWithText(OutlinedButton, "Don't ask about this one"),
    );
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
    await press(tester, 'More like this');
    await press(tester, 'Manage: shelf, chapter, rating, note, unhoard');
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
    await pressOn(
      tester,
      onCard(
        'The Long Way Round',
        'Manage: shelf, chapter, rating, note, unhoard',
      ),
    );
    await reveal(tester, find.text('Unhoard'));
  },
  'a fic being read, downloaded to the phone, under Manage': showDownloaded,
  'a fic downloading': (tester) => showDownloaded(tester, stallAt: 3),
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
    await reveal(tester, find.byType(SwitchListTile));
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
  'privacy': (tester) => _account(tester, at: '/account/privacy'),
  'privacy, who to ask': (tester) async {
    await _account(tester, at: '/account/privacy');
    await reveal(tester, find.text('Open the contact address'));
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
Future<void> showSitesSearched(
  WidgetTester tester, {
  required String words,
  bool balk = false,
  bool forum = false,
  bool liked = false,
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
  if (liked) {
    // (The same fics, as the site lists them most liked first.)
    phone.lister!.put(
      listingIn('ao3', words, order: BrowseOrder.liked).address!,
      await phone.lister!.read(siteListing('ao3', words)),
    );
  }
  final store = await realShapedPhone(hoard);
  if (forum) await store.write(StoreKey.searchIn, 'server,ao3,ffn,sb');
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
}

/// The hoard on a phone that keeps downloads, the fic being read opened
/// under Manage after it was downloaded: all seven chapters, or (with
/// [stallAt]) as far as the one before that, still going.
Future<FakeKeeping> showDownloaded(WidgetTester tester, {int? stallAt}) async {
  final hoard = FakeHoard();
  final store = await stockedPhone(hoard);
  await store.write(StoreKey.menuHint, 'shown');
  final keeping = FakeKeeping()
    ..post(longWay, 7)
    ..stallAt = stallAt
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
  await pressOn(
    tester,
    find.descendant(
      of: cardOf('The Long Way Round'),
      matching: find.textContaining('Manage'),
    ),
  );
  await pressOn(tester, find.text('Download for offline reading'));
  final fic = idOf(longWay);
  await pumpUntil(
    tester,
    () => stallAt == null
        ? keeping.ended(fic)
        : keeping.downloads.running(fic)?.got == stallAt - 1,
    stallAt == null ? 'the download' : 'the download, up to chapter $stallAt',
  );
  await reveal(tester, find.text('On this phone'));
  if (stallAt == null) {
    // (On the server's clock: the same in every picture, whatever the day.)
    expect(find.text('Downloaded: 7 chapters, Jun 15, 2026'), findsOneWidget);
  }
  return keeping;
}
