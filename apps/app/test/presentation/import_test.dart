// Import: bringing a reading list kept somewhere else into the hoard.

import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/files.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

const _first = WorkId(site: 'ao3', siteWorkId: '4242');
const _second = WorkId(site: 'ffn', siteWorkId: '808');

// Two fics new to the hoard (one of them twice), one that is in it, and a
// link that is not a fic.
const _list = '''
My list
https://archiveofourown.org/works/4242/chapters/9 - loved it
https://archiveofourown.org/works/4242
https://m.fanfiction.net/s/808/2/Some-Title
https://www.fanfiction.net/s/555/1/Paper-Boats
https://example.org/a-recipe
''';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
  });

  Future<void> open(WidgetTester tester, {PickFile? pickFile}) => pumpApp(
    tester,
    hoard: hoard,
    store: phone,
    location: '/account/import',
    pickFile: pickFile,
  );

  /// What is in the box for the list.
  String typed(WidgetTester tester) => tester
      .widget<TextField>(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              (widget.decoration?.labelText ?? '').startsWith('Links to fics'),
        ),
      )
      .controller!
      .text;

  Future<List<Entry>> library() async =>
      await hoard.client(token: await phone.read(StoreKey.token)).library();

  group('the way to it', () {
    testWidgets('is on Account, and leads back there', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone, location: '/account');

      await press(tester, 'Import fics');

      expect(find.text('From a list or a file'), findsOneWidget);
      expectOpenPlace(tester, 'Account');

      await press(tester, 'Go back to Account');

      // Account is where it was left: its top is a scroll away.
      await expectShown(tester, 'Signed in as reader');
    });

    testWidgets('is offered to a reader whose hoard is empty', (tester) async {
      final empty = FakeHoard();
      await pumpApp(tester, hoard: empty, store: signedInPhone(empty));

      await press(tester, 'Import a list');

      expect(find.text('From a list or a file'), findsOneWidget);
      expectOpenPlace(tester, 'Account');
    });

    testWidgets('is offered where one fic is hoarded, for many', (
      tester,
    ) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      await press(tester, 'Hoard a fic');
      expect(
        find.text('Many fics to bring from somewhere else?'),
        findsOneWidget,
      );

      await press(tester, 'Import a list');

      expect(find.text('Link to the fic'), findsNothing);
      expect(find.text('From a list or a file'), findsOneWidget);
      expectOpenPlace(tester, 'Account');
    });

    testWidgets('the address it had before still opens it', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone, location: '/import');

      expect(find.text('From a list or a file'), findsOneWidget);
    });
  });

  group('a pasted list', () {
    testWidgets('is checked first: what is new, what is hoarded, what is '
        'not a fic. Nothing is brought in yet', (tester) async {
      await open(tester);

      await typeInto(tester, 'Links to fics', _list);
      await press(tester, 'Check the list');

      expect(find.text('2 fics to import.'), findsOneWidget);
      expect(
        find.text('1 more is already in your hoard and will not be touched.'),
        findsOneWidget,
      );
      expect(
        find.text(
          '1 other link is not a fic on Archive of Our Own, FanFiction.Net, '
          'SpaceBattles or Sufficient Velocity, and will be left out.',
        ),
        findsOneWidget,
      );
      expect(find.text('Check the list'), findsNothing);
      expect(await library(), hasLength(5));
    });

    testWidgets('is brought in on the shelf chosen, and the hoard shows it', (
      tester,
    ) async {
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);
      await press(tester, 'Check the list');

      await choose(tester, 'Put them on', 'Reading');
      await press(tester, 'Import 2 fics');

      expect(find.text('2 fics imported onto Reading.'), findsOneWidget);
      expect(find.text('Import 2 fics'), findsNothing);
      expect(find.text('2 fics to import.'), findsNothing);
      expect((await held(hoard, phone, _first)).status, Shelf.reading);
      expect((await held(hoard, phone, _second)).status, Shelf.reading);
      // What was hoarded is as it was.
      final boats = await held(hoard, phone, idOf(paperBoats));
      expect(boats.lastChapter, 2);

      await press(tester, 'Go to your hoard');

      expectOpenPlace(tester, 'Hoard');
      await expectSaid(tester, 'All, 7 fics');
      await expectSaid(tester, 'Reading, 4 fics');
    });

    testWidgets('goes on To read unless another shelf is chosen', (
      tester,
    ) async {
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);
      await press(tester, 'Check the list');

      await press(tester, 'Import 2 fics');

      expect(find.text('2 fics imported onto To read.'), findsOneWidget);
      expect((await held(hoard, phone, _first)).status, Shelf.toRead);
    });

    testWidgets('of one fic is counted as one', (tester) async {
      await open(tester);
      await typeInto(
        tester,
        'Links to fics',
        'https://archiveofourown.org/works/4242',
      );
      await press(tester, 'Check the list');

      expect(find.text('1 fic to import.'), findsOneWidget);

      await press(tester, 'Import 1 fic');

      expect(find.text('1 fic imported onto To read.'), findsOneWidget);
    });

    testWidgets('changed after it was checked has to be checked again', (
      tester,
    ) async {
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);
      await press(tester, 'Check the list');

      await typeInto(tester, 'Links to fics', '$_list more');
      await tester.pumpAndSettle();

      expect(find.text('2 fics to import.'), findsNothing);
      expect(find.text('Import 2 fics'), findsNothing);
      expect(find.text('Check the list'), findsOneWidget);
    });

    testWidgets('longer than the server takes at once goes in pieces', (
      tester,
    ) async {
      await open(tester);
      await typeInto(
        tester,
        'Links to fics',
        [
          for (var i = 1; i <= 620; i++)
            'https://archiveofourown.org/works/90$i',
        ].join('\n'),
      );
      await press(tester, 'Check the list');

      expect(find.text('620 fics to import.'), findsOneWidget);

      await press(tester, 'Import 620 fics');

      expect(find.text('620 fics imported onto To read.'), findsOneWidget);
      expect(await library(), hasLength(625));
    });
  });

  group('an import under way', () {
    testWidgets('is still there after a look at another screen: what was '
        'pasted, what the check found, the shelf chosen', (tester) async {
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);
      await press(tester, 'Check the list');
      final found = tester
          .widgetList<Text>(find.textContaining('to import.'))
          .single
          .data!;
      await choose(tester, 'Put them on', 'Reading');

      await press(tester, 'Go back to Account');
      await pressOn(tester, placeCalled('Hoard'));
      await pressOn(tester, placeCalled('Account'));
      await press(tester, 'Import fics');

      expect(typed(tester), _list);
      expect(find.text(found), findsOneWidget);
      expect(find.text('Reading'), findsOneWidget);
    });

    testWidgets('once brought in, what was imported is still said after a '
        'look at another screen, and the box is empty', (tester) async {
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);
      await press(tester, 'Check the list');
      await pressOn(tester, find.textContaining(RegExp(r'^Import \d+ fics?$')));
      final said = tester
          .widgetList<Text>(find.textContaining('imported onto'))
          .single
          .data!;

      await press(tester, 'Go back to Account');
      await press(tester, 'Import fics');

      expect(find.text(said), findsOneWidget);
      expect(typed(tester), isEmpty);
    });

    testWidgets('is nobody else’s: whoever signs in next finds the screen '
        'empty', (tester) async {
      hoard.join('wren');
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);
      await press(tester, 'Check the list');
      await press(tester, 'Go back to Account');

      await press(tester, 'Sign out');
      await typeInto(tester, 'Username', 'wren');
      await typeInto(tester, 'Password', 'correct horse battery');
      await press(tester, 'Sign in');
      await pressOn(tester, placeCalled('Account'));
      await press(tester, 'Import fics');

      expect(typed(tester), isEmpty);
      expect(find.textContaining('to import.'), findsNothing);
    });
  });

  group('a list with nothing to bring in', () {
    testWidgets('says so when nothing was typed', (tester) async {
      await open(tester);

      await press(tester, 'Check the list');

      expect(
        find.text('Paste some links first, or choose a file.'),
        findsOneWidget,
      );
    });

    testWidgets('says so when there is no link in it', (tester) async {
      await open(tester);

      await typeInto(tester, 'Links to fics', 'just some words');
      await press(tester, 'Check the list');

      expect(find.text('No links found in that.'), findsOneWidget);
      expect(find.textContaining('to import'), findsNothing);
    });

    testWidgets('says so when none of its links is a fic', (tester) async {
      await open(tester);

      await typeInto(tester, 'Links to fics', 'https://example.org/a-recipe');
      await press(tester, 'Check the list');

      expect(
        find.text(
          'No fics found. The 1 link in it is not a fic on Archive of Our '
          'Own, FanFiction.Net, SpaceBattles or Sufficient Velocity.',
        ),
        findsOneWidget,
      );

      await typeInto(
        tester,
        'Links to fics',
        'https://example.org/a https://example.org/b',
      );
      await press(tester, 'Check the list');

      expect(
        find.text(
          'No fics found. None of the 2 links in it is a fic on Archive of '
          'Our Own, FanFiction.Net, SpaceBattles or Sufficient Velocity.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('says so when every fic in it is hoarded already', (
      tester,
    ) async {
      await open(tester);

      await typeInto(
        tester,
        'Links to fics',
        'https://www.fanfiction.net/s/555/1/ https://example.org/a',
      );
      await press(tester, 'Check the list');

      expect(
        find.text(
          'Nothing to import: the 1 fic in it is already in your hoard.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('1 other link is not a fic'), findsOneWidget);
      expect(find.text('Put them on'), findsNothing);
    });
  });

  group('a file', () {
    testWidgets('is looked through as soon as it is chosen', (tester) async {
      await open(
        tester,
        pickFile: () async => (
          name: 'bookmarks.html',
          text: '<a href="https://archiveofourown.org/works/4242">One</a>',
        ),
      );

      await press(tester, 'Choose a file');

      // What was read from it is in the box, to be seen and corrected.
      expect(typed(tester), contains('archiveofourown.org/works/4242'));
      expect(find.text('Links to fics (from bookmarks.html)'), findsOneWidget);
      expect(find.text('1 fic to import.'), findsOneWidget);

      await press(tester, 'Import 1 fic');

      expect(find.text('1 fic imported onto To read.'), findsOneWidget);
      expect(find.textContaining('bookmarks.html'), findsNothing);
      expect(typed(tester), isEmpty);
      expect(await held(hoard, phone, _first), isNotNull);
    });

    testWidgets('with more in it than a box can hold is looked through as '
        'it is, and said to have been', (tester) async {
      final long = '${'x' * 200000}\nhttps://archiveofourown.org/works/4242';
      await open(
        tester,
        pickFile: () async => (name: 'everything.txt', text: long),
      );

      await press(tester, 'Choose a file');

      expect(typed(tester), isEmpty);
      expect(find.text('Looked through everything.txt.'), findsOneWidget);
      expect(find.text('1 fic to import.'), findsOneWidget);
    });

    testWidgets('can be corrected in the box, and what is checked then is '
        'what the box says', (tester) async {
      await open(
        tester,
        pickFile: () async =>
            (name: 'list.txt', text: 'https://archiveofourown.org/works/4242'),
      );
      await press(tester, 'Choose a file');
      expect(find.text('1 fic to import.'), findsOneWidget);

      await typeInto(
        tester,
        'Links to fics (from list.txt)',
        'https://archiveofourown.org/works/4242 '
            'https://archiveofourown.org/works/4343',
      );
      await tester.pumpAndSettle();
      expect(find.text('Links to fics'), findsOneWidget);
      await press(tester, 'Check the list');

      expect(find.text('2 fics to import.'), findsOneWidget);
    });

    testWidgets('gives way to what is typed after it', (tester) async {
      await open(
        tester,
        pickFile: () async =>
            (name: 'list.txt', text: 'https://archiveofourown.org/works/4242'),
      );
      await press(tester, 'Choose a file');

      await typeInto(
        tester,
        'Links to fics (from list.txt)',
        'just some words',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('list.txt'), findsNothing);
      await press(tester, 'Check the list');

      expect(find.text('No links found in that.'), findsOneWidget);
    });

    testWidgets('not chosen after all changes nothing', (tester) async {
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);

      await press(tester, 'Choose a file');

      expect(find.textContaining('Looked through'), findsNothing);
      expect(find.text('Check the list'), findsOneWidget);
      expect(find.textContaining('loved it'), findsOneWidget);
    });

    testWidgets('too large to look through is said to be', (tester) async {
      await open(tester, pickFile: () => throw const FileTooLarge());

      await press(tester, 'Choose a file');

      expect(
        find.text('That file is too large to look through here (over 30 MB).'),
        findsOneWidget,
      );
    });

    testWidgets('that cannot be opened is said to be', (tester) async {
      await open(tester, pickFile: () => throw Exception('no permission'));

      await press(tester, 'Choose a file');

      expect(find.text('That file could not be opened.'), findsOneWidget);
    });

    testWidgets('exported by Fic Hoard brings shelves, chapters, ratings '
        'and notes: no shelf is asked for', (tester) async {
      final known = fic(id: '4242', title: 'Borrowed Time', chapters: 9);
      await open(
        tester,
        pickFile: () async => (
          name: 'fic-hoard-export.json',
          text: jsonEncode({
            'library': [
              {
                'work': {'site': 'ao3', 'siteWorkId': '4242', 'meta': known},
                'status': 'waiting',
                'lastChapter': 4,
                'rating': 5,
                'note': 'Wait for the ending.',
              },
              {
                'work': {'site': 'ffn', 'siteWorkId': '555'},
                'status': 'dropped',
                'lastChapter': 9,
                'rating': 1,
                'note': null,
              },
            ],
          }),
        ),
      );

      await press(tester, 'Choose a file');

      expect(find.text('1 fic to import.'), findsOneWidget);
      expect(
        find.text(
          'This is a Fic Hoard export: each fic comes with its shelf, the '
          'chapter you reached, your rating and your note.',
        ),
        findsOneWidget,
      );
      expect(find.text('Put them on'), findsNothing);

      await press(tester, 'Import 1 fic');

      expect(find.text('1 fic imported.'), findsOneWidget);
      final entry = await held(hoard, phone, _first);
      expect(entry.status, Shelf.waiting);
      expect(entry.lastChapter, 4);
      expect(entry.rating, 5);
      expect(entry.note, 'Wait for the ending.');
      expect(entry.work.title, 'Borrowed Time');
      // The one already hoarded was not touched by what the export says.
      final boats = await held(hoard, phone, idOf(paperBoats));
      expect(boats.status, Shelf.reading);
      expect(boats.lastChapter, 2);
    });
  });

  group('when the server does not answer', () {
    testWidgets('the check says so, and can be asked again', (tester) async {
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);
      hoard.unreachable = true;

      await press(tester, 'Check the list');

      expect(
        find.text(
          'That did not work: The server did not answer. Check your '
          'connection and try again.',
        ),
        findsOneWidget,
      );

      hoard.unreachable = false;
      await press(tester, 'Check the list');

      expect(find.text('2 fics to import.'), findsOneWidget);
    });

    testWidgets('the import says so, and what was checked stays to be '
        'tried again', (tester) async {
      await open(tester);
      await typeInto(tester, 'Links to fics', _list);
      await press(tester, 'Check the list');
      hoard.unreachable = true;

      await press(tester, 'Import 2 fics');

      expect(find.textContaining('That did not work:'), findsOneWidget);
      expect(find.textContaining('imported'), findsNothing);

      hoard.unreachable = false;
      await press(tester, 'Import 2 fics');

      expect(find.text('2 fics imported onto To read.'), findsOneWidget);
    });
  });

  group('lists on Archive of Our Own', () {
    testWidgets('says where the lists can be read: in a browser with the '
        'script, or in the app', (tester) async {
      const start =
          'Archive of Our Own cannot export your lists, so Fic Hoard reads '
          'them where you can see them. Open one of your lists below, signed '
          'in there as usual, in a browser with the Fic Hoard browser script';
      const rest =
          'On a page, press "Hoard all" and choose a shelf. For the whole '
          'list, tick "Every page after this one too" there: the pages '
          'after it are then gone through by themselves, one every few '
          'seconds, until the list ends or you press "Stop". Without it, '
          '"Go to next page" takes you on. Fic Hoard never signs in for '
          'you and never sees your password.';
      await open(tester);

      await expectShown(tester, '$start or in the Fic Hoard app. $rest');

      // Where fics open inside the app, that is here.
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account/import',
        reader: FakePhone().reader,
      );

      await expectShown(tester, '$start or here in the app. $rest');
    });

    testWidgets('are linked to once the reader has typed their name there', (
      tester,
    ) async {
      await open(tester);
      await reveal(
        tester,
        find.text('Type your name there to get the links to your lists.'),
      );
      expect(find.text('Open your Bookmarks'), findsNothing);

      await typeInto(
        tester,
        'Your name on Archive of Our Own',
        ' quill feather ',
      );
      await tester.pumpAndSettle();
      for (final list in ['Marked for Later', 'History', 'Bookmarks']) {
        await press(tester, 'Open your $list');
      }

      expect(opened, [
        'https://archiveofourown.org/users/quill%20feather/readings?show=to-read',
        'https://archiveofourown.org/users/quill%20feather/readings',
        'https://archiveofourown.org/users/quill%20feather/bookmarks',
      ]);
    });

    testWidgets('the name is kept on the device for the next time, also '
        'when the reader signs out', (tester) async {
      await open(tester);
      await typeInto(tester, 'Your name on Archive of Our Own', 'quill');
      await tester.pumpAndSettle();
      expect(await phone.read(StoreKey.ao3Name), 'quill');

      await open(tester);

      await reveal(tester, find.text('Open your Bookmarks'));
      expect(find.widgetWithText(TextField, 'quill'), findsOneWidget);

      await press(tester, 'Go back to Account');
      await press(tester, 'Sign out');

      expect(await phone.read(StoreKey.ao3Name), 'quill');
    });
  });
}
