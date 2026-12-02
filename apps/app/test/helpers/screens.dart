import 'package:fic_hoard/core/api/models.dart';
import 'package:fic_hoard/core/app_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_hoard.dart';
import 'fics.dart';
import 'pump_app.dart';

/// Every screen, and how the app comes to show it.
final screens = <String, Future<void> Function(WidgetTester tester)>{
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
  'creating an account by invite': (tester) async {
    await pumpApp(
      tester,
      hoard: FakeHoard(signup: Signup.invite),
      store: phoneWithServer(),
    );
    await press(tester, 'New here? Create an account');
  },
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
