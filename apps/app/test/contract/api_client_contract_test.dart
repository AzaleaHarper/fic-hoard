// One set of questions, put to the real server (`apps/server`, started for
// each test and asked over HTTP) and to the stand-in the screen tests use.
// The same answers are expected of both: that is what lets a screen tested
// against the stand-in be trusted against the real thing.
//
// Run with:  flutter test test/contract

import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/hoard/reading_log.dart';
import 'package:fic_hoard/domain/reader/site_names_repository.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/hoard_server.dart';

const _password = 'correct horse battery';
const _fic = WorkId(site: 'ao3', siteWorkId: '1234567');

void main() {
  group('the real server', () {
    late HoardServer server;

    setUp(() async => server = await HoardServer.start());
    tearDown(() => server.stop());

    _contract(() => ApiClient(server: server.address));

    group('run by invite', () {
      late HoardServer kept;

      setUp(
        () async => kept = await HoardServer.start(
          signup: 'invite',
          admins: ['keeper'],
          invitesPerUser: 2,
          onDisk: true,
        ),
      );
      tearDown(() => kept.stop());

      _keeping(() => ApiClient(server: kept.address), () => kept.invite());
    });

    test('it ends with whoever started it, even one stopped before '
        'it could stop the server', () async {
      final ended = server.loseStarter();

      expect(await ended.timeout(const Duration(seconds: 10)), 0);
    });

    test('an address with nothing behind it is unreachable', () async {
      final nowhere = ApiClient(server: Uri.parse('http://127.0.0.1:1'));
      addTearDown(nowhere.close);

      await expectLater(nowhere.health(), throwsA(isA<Unreachable>()));
    });
  });

  group('the stand-in for it', () {
    late FakeHoard server;

    setUp(() => server = FakeHoard());

    _contract(() => server.client());

    group('run by invite', () {
      late FakeHoard kept;

      setUp(
        () => kept = FakeHoard(
          signup: Signup.invite,
          admins: {'keeper'},
          invitesPerUser: 2,
        ),
      );

      _keeping(() => kept.client(), () async => kept.invite());
    });

    test('a server that cannot be reached says nothing', () async {
      final api = server.client();
      server.unreachable = true;

      await expectLater(api.health(), throwsA(isA<Unreachable>()));
    });
  });
}

/// What any Fic Hoard server answers, asked through [connect].
void _contract(HoardApi Function() connect) {
  late HoardApi api;

  setUp(() => api = connect());
  tearDown(() => api.close());

  Future<void> join(String username) async {
    final signedIn = await api.createAccount(
      username: username,
      password: _password,
    );
    api.token = signedIn.token;
  }

  test('a Fic Hoard server says that it is one', () async {
    final health = await api.health();

    expect(health.ok, isTrue);
    expect(health.signup, Signup.open);
  });

  test('an account is made, signed in to, and described', () async {
    final made = await api.createAccount(
      username: 'reader',
      password: _password,
    );
    expect(made.username, 'reader');

    final signedIn = await api.signIn(
      username: 'reader',
      password: _password,
      device: 'contract test',
    );
    api.token = signedIn.token;
    final account = await api.account();

    expect(account.username, 'reader');
    expect(account.admin, isFalse);
  });

  test('a username is 3 to 30 letters, digits, "_" or "-"', () async {
    for (final (name, why) in [
      ('ab', '"username" must be 3-30 characters.'),
      ('a' * 31, '"username" must be 3-30 characters.'),
      ('ada lovelace', '"username" may use letters, digits, "_" and "-".'),
      ('ada@home', '"username" may use letters, digits, "_" and "-".'),
    ]) {
      await expectLater(
        api.createAccount(username: name, password: _password),
        throwsA(
          isA<ApiError>()
              .having((e) => e.code, 'code', 'invalid')
              .having((e) => e.message, 'message', why),
        ),
        reason: name,
      );
    }
    expect(
      (await api.createAccount(
        username: 'Ada_L-1',
        password: _password,
      )).username,
      'Ada_L-1',
    );
  });

  test('a wrong password is refused, and says so', () async {
    await join('reader');

    await expectLater(
      api.signIn(username: 'reader', password: 'not the password'),
      throwsA(
        isA<ApiError>()
            .having((e) => e.status, 'status', 401)
            .having((e) => e.code, 'code', 'bad_credentials')
            .having((e) => e.signedOut, 'signedOut', isFalse),
      ),
    );
  });

  test('without a sign-in the hoard is closed', () async {
    await expectLater(
      api.library(),
      throwsA(isA<ApiError>().having((e) => e.signedOut, 'signedOut', isTrue)),
    );
  });

  test('signing out ends the sign-in', () async {
    await join('reader');
    await api.signOut();

    await expectLater(
      api.account(),
      throwsA(isA<ApiError>().having((e) => e.signedOut, 'signedOut', isTrue)),
    );
  });

  test('a fic is hoarded by its address, found, moved and unhoarded', () async {
    await join('reader');
    expect(await api.library(), isEmpty);

    final added = await api.hoard(
      const WorkRef.url(
        'https://archiveofourown.org/works/1234567/chapters/333',
      ),
    );
    expect(added.work.site, 'ao3');
    expect(added.work.siteWorkId, '1234567');
    expect(added.status, Shelf.toRead);
    expect(added.lastChapter, 0);
    expect(added.place, isNull);

    final moved = await api.hoard(_fic, shelf: Shelf.waiting);
    expect(moved.status, Shelf.waiting);
    expect(await api.library(shelf: Shelf.waiting), hasLength(1));
    expect(await api.library(shelf: Shelf.toRead), isEmpty);
    expect((await api.entry(_fic)).status, Shelf.waiting);

    await api.unhoard(_fic);
    expect(await api.library(), isEmpty);
    await expectLater(
      api.entry(_fic),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 404)),
    );
  });

  group('the account', () {
    setUp(() => join('reader'));

    /// Another device, signed in to the same account.
    Future<HoardApi> another({String? device}) async {
      final other = connect();
      addTearDown(other.close);
      final signedIn = await other.signIn(
        username: 'reader',
        password: _password,
        device: device,
      );
      return other..token = signedIn.token;
    }

    /// A program holding a device token of the account.
    Future<HoardApi> bridge(String name) async {
      final made = await api.createToken(name);
      final program = connect();
      addTearDown(program.close);
      return program..token = made.token;
    }

    test('says where it is signed in, and which of them is asking', () async {
      await another(device: 'phone');
      await another();

      final access = await api.access();

      expect(
        [for (final each in access.sessions) (each.name, each.current)],
        [('sign-up', true), ('phone', false), ('sign-in', false)],
      );
      expect(access.tokens, isEmpty);
      // The one asking has been used today; the others, never.
      expect(access.sessions.first.lastUsedAt, isNotNull);
      expect(access.sessions.last.lastUsedAt, isNull);
    });

    test('a device token is made once, listed by name, and works in the '
        'hoard', () async {
      final made = await api.createToken(' Kobo bridge ');
      expect(made.name, 'Kobo bridge');
      expect(made.token, matches(RegExp(r'^fh_[A-Za-z0-9_-]{20,}$')));
      final program = connect()..token = made.token;
      addTearDown(program.close);

      expect(await program.library(), isEmpty);
      expect((await program.account()).username, 'reader');

      final listed = (await api.access()).tokens.single;
      expect(listed.id, made.id);
      expect(listed.name, 'Kobo bridge');
      expect(listed.lastUsedAt, isNotNull);
    });

    test('a device token cannot touch the account', () async {
      final program = await bridge('Kobo bridge');

      for (final ask in <Future<Object?> Function()>[
        program.access,
        () => program.createToken('another'),
        program.signOutElsewhere,
        () => program.changePassword(
          current: _password,
          password: 'a different password',
          withdrawTokens: true,
        ),
        program.invites,
        program.createInvite,
        () => program.deleteAccount(_password),
        program.people,
        program.exportData,
      ]) {
        await expectLater(
          ask(),
          throwsA(
            isA<ApiError>()
                .having((e) => e.status, 'status', 403)
                .having((e) => e.code, 'code', 'not_allowed')
                .having(
                  (e) => e.message,
                  'message',
                  'A device token cannot do that. Sign in with your password.',
                ),
          ),
        );
      }
      // It still reaches the hoard.
      expect(await program.library(), isA<List<Object?>>());
    });

    test('a token needs a name', () async {
      await expectLater(
        api.createToken('   '),
        throwsA(
          isA<ApiError>()
              .having((e) => e.code, 'code', 'invalid')
              .having(
                (e) => e.message,
                'message',
                '"name" must be 1-100 characters.',
              ),
        ),
      );
    });

    test('a token removed stops working; one that is not there cannot be '
        'removed', () async {
      final made = await api.createToken('Kobo bridge');
      final program = connect()..token = made.token;
      addTearDown(program.close);

      await api.removeToken(made.id);

      await expectLater(
        program.library(),
        throwsA(isA<ApiError>().having((e) => e.signedOut, 'signedOut', true)),
      );
      expect((await api.access()).tokens, isEmpty);
      await expectLater(
        api.removeToken(made.id),
        throwsA(
          isA<ApiError>()
              .having((e) => e.status, 'status', 404)
              .having((e) => e.message, 'message', 'No such token.'),
        ),
      );
    });

    test('a sign-in is not a token: it cannot be removed as one', () async {
      final mine = (await api.access()).sessions.single;

      await expectLater(
        api.removeToken(mine.id),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 404)),
      );
      expect((await api.account()).username, 'reader');
    });

    test('signing out everywhere else ends the other sign-ins, and '
        'nothing else', () async {
      final phone = await another(device: 'phone');
      final program = await bridge('Kobo bridge');

      expect(await api.signOutElsewhere(), 1);

      await expectLater(
        phone.account(),
        throwsA(isA<ApiError>().having((e) => e.signedOut, 'signedOut', true)),
      );
      expect((await api.account()).username, 'reader');
      expect(await program.library(), isEmpty);
      // With nowhere else to sign out of, it says so.
      expect(await api.signOutElsewhere(), 0);
    });

    test('the password is changed only by who knows it, and to one long '
        'enough', () async {
      await expectLater(
        api.changePassword(
          current: 'not the password',
          password: 'x' * 12,
          withdrawTokens: false,
        ),
        throwsA(
          isA<ApiError>()
              .having((e) => e.status, 'status', 401)
              .having((e) => e.code, 'code', 'bad_credentials')
              .having((e) => e.message, 'message', 'Wrong password.')
              .having((e) => e.signedOut, 'signedOut', isFalse),
        ),
      );
      await expectLater(
        api.changePassword(
          current: _password,
          password: 'too short',
          withdrawTokens: false,
        ),
        throwsA(
          isA<ApiError>()
              .having((e) => e.code, 'code', 'invalid')
              .having(
                (e) => e.message,
                'message',
                '"password" must be 10-200 characters.',
              ),
        ),
      );
      // Neither changed it.
      await another();
    });

    test('a new password ends every other sign-in, keeps device tokens, '
        'and is the one that works', () async {
      final phone = await another(device: 'phone');
      final program = await bridge('Kobo bridge');

      final done = await api.changePassword(
        current: _password,
        password: 'a much better password',
        withdrawTokens: false,
      );

      expect(done, (ended: 1, withdrawn: 0));
      await expectLater(
        phone.account(),
        throwsA(isA<ApiError>().having((e) => e.signedOut, 'signedOut', true)),
      );
      expect((await api.account()).username, 'reader');
      expect(await program.library(), isEmpty);
      await expectLater(
        phone.signIn(username: 'reader', password: _password),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 401)),
      );
      final again = await phone.signIn(
        username: 'reader',
        password: 'a much better password',
      );
      expect(again.username, 'reader');
    });

    test('a new password withdraws every device token when asked, and '
        'keeps the sign-in that changed it', () async {
      final kobo = await bridge('Kobo bridge');
      final script = await bridge('Browser script');

      final done = await api.changePassword(
        current: _password,
        password: 'a much better password',
        withdrawTokens: true,
      );

      expect(done, (ended: 0, withdrawn: 2));
      for (final program in [kobo, script]) {
        await expectLater(
          program.library(),
          throwsA(isA<ApiError>().having((e) => e.status, 'status', 401)),
        );
      }
      expect((await api.access()).tokens, isEmpty);
      expect((await api.account()).username, 'reader');
    });

    test('where anyone may join, only who runs the server invites', () async {
      expect((await api.account()).invitesLeft, 0);
      expect(await api.invites(), isEmpty);
      await expectLater(
        api.createInvite(note: 'a friend'),
        throwsA(
          isA<ApiError>()
              .having((e) => e.status, 'status', 403)
              .having(
                (e) => e.message,
                'message',
                'Only the people who run this server can invite.',
              ),
        ),
      );
    });

    test('everything held about the reader can be taken away as one '
        'answer', () async {
      await api.observe([longWay]);
      await api.hoard(idOf(longWay), shelf: Shelf.reading);
      await api.exclude(['Angst']);
      await api.keepSearch(
        const SavedSearch(
          name: 'Slow burns',
          query: BrowseQuery(q: 'rain', sort: BrowseOrder.title),
        ),
      );

      final held = await api.exportData();

      expect(held.keys.toSet(), {
        'user',
        'tokens',
        'invites',
        'library',
        'reads',
        'signals',
        'exclusions',
        'savedSearches',
        'signedInFrom',
      });
      // The one place this reader has signed in from: when, and not the
      // note the server keeps of it.
      final place =
          (held['signedInFrom'] as List<dynamic>).single
              as Map<String, dynamic>;
      expect(place.keys, ['at']);
      expect(DateTime.tryParse(place['at'] as String), isNotNull);
      expect(held['savedSearches'], [
        {
          'name': 'Slow burns',
          'q': 'rain',
          'filters': '',
          'sort': 'title',
          'places': <Object?>[],
        },
      ]);
      expect((held['user'] as Map<String, dynamic>)['username'], 'reader');
      final library = held['library'] as List<dynamic>;
      final entry = library.single as Map<String, dynamic>;
      expect(entry['status'], 'reading');
      expect(
        (entry['work'] as Map<String, dynamic>)['title'],
        'The Long Way Round',
      );
      expect(held['exclusions'], ['Angst']);
      expect(
        (held['tokens'] as List<dynamic>).single,
        containsPair('kind', 'session'),
      );
    });

    test('the account is deleted only by who knows the password', () async {
      await expectLater(
        api.deleteAccount('not the password'),
        throwsA(
          isA<ApiError>()
              .having((e) => e.code, 'code', 'bad_credentials')
              .having((e) => e.signedOut, 'signedOut', isFalse),
        ),
      );

      expect((await api.account()).username, 'reader');
    });

    test('an account deleted is gone: its sign-ins, its hoard, its '
        'name', () async {
      final phone = await another(device: 'phone');
      await api.hoard(_fic);

      await api.deleteAccount(_password);

      for (final device in [api, phone]) {
        await expectLater(
          device.account(),
          throwsA(
            isA<ApiError>().having((e) => e.signedOut, 'signedOut', true),
          ),
        );
      }
      await expectLater(
        phone.signIn(username: 'reader', password: _password),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'bad_credentials'),
        ),
      );
      // The name is free again, and whoever takes it starts with nothing.
      await join('reader');
      expect(await api.library(), isEmpty);
    });

    test('who does not run the server cannot see who is on it', () async {
      await expectLater(
        api.people(),
        throwsA(
          isA<ApiError>()
              .having((e) => e.status, 'status', 403)
              .having(
                (e) => e.message,
                'message',
                'Only the people who run this server can do that.',
              ),
        ),
      );
    });
  });

  group('a list of fics', () {
    const fresh = 'https://archiveofourown.org/works/4242/chapters/9';
    const elsewhere = 'https://example.org/a-page';
    const list = [
      ImportWork(work: WorkRef.url(fresh)),
      ImportWork(work: WorkRef.url('https://archiveofourown.org/works/4242')),
      ImportWork(work: WorkRef.url('https://m.fanfiction.net/s/555/3/Title')),
      ImportWork(work: _fic),
      ImportWork(work: WorkRef.url(elsewhere)),
      ImportWork(
        work: WorkRef.id(site: 'wattpad', siteWorkId: '9'),
      ),
    ];

    setUp(() async {
      await join('reader');
      await api.progress(_fic, chapter: 2);
    });

    test('is looked through first: what is new, what is hoarded, what is '
        'not a fic, and nothing is changed', () async {
      final preview = await api.previewImport(list);

      expect(preview.fresh, ['ao3:4242', 'ffn:555']);
      expect(preview.have, ['ao3:1234567']);
      expect(preview.unsupportedCount, 2);
      expect(preview.unsupported, [elsewhere, 'wattpad:9']);
      expect(await api.library(), hasLength(1));
    });

    test('is brought in on the shelf asked for, each fic once, and what is '
        'hoarded is left exactly as it is', () async {
      final done = await api.importWorks(list, shelf: Shelf.waiting);

      expect(done.added, 2);
      expect(done.already, 1);
      expect(done.unsupportedCount, 2);
      expect(await api.library(shelf: Shelf.waiting), hasLength(2));
      final had = await api.entry(_fic);
      expect(had.status, Shelf.reading);
      expect(had.lastChapter, 2);
    });

    test('goes on To read when no shelf is asked for', () async {
      await api.importWorks(const [ImportWork(work: WorkRef.url(fresh))]);

      final entry = await api.entry(
        const WorkId(site: 'ao3', siteWorkId: '4242'),
      );
      expect(entry.status, Shelf.toRead);
      expect(entry.lastChapter, 0);
    });

    test('from another Fic Hoard comes with shelves, chapters, ratings, '
        'notes and what was known of each fic', () async {
      final known = fic(id: '31', title: 'Old Roads', chapters: 14);
      final done = await api.importWorks([
        ImportWork(
          work: idOf(known),
          status: Shelf.dropped,
          chapter: 6,
          rating: 2,
          note: 'Lost the thread.',
          meta: known,
        ),
        const ImportWork(
          work: WorkId(site: 'ffn', siteWorkId: '555'),
          status: Shelf.toRead,
          chapter: 3,
        ),
        const ImportWork(
          work: WorkId(site: 'ao3', siteWorkId: '4242'),
          chapter: 1,
        ),
      ], shelf: Shelf.waiting);
      expect(done.added, 3);

      final dropped = await api.entry(idOf(known));
      expect(dropped.status, Shelf.dropped);
      expect(dropped.lastChapter, 6);
      expect(dropped.rating, 2);
      expect(dropped.note, 'Lost the thread.');
      expect(dropped.work.title, 'Old Roads');
      expect(dropped.unreadChapters, 8);
      // What was already posted when it came is not news.
      expect(dropped.newChapters, 0);

      // The shelf a fic came with has the last word over what reaching a
      // chapter would have made it.
      final toRead = await api.entry(
        const WorkId(site: 'ffn', siteWorkId: '555'),
      );
      expect(toRead.status, Shelf.toRead);
      expect(toRead.lastChapter, 3);

      // One that came with a chapter and no shelf goes on the shelf asked
      // for, at that chapter.
      final waiting = await api.entry(
        const WorkId(site: 'ao3', siteWorkId: '4242'),
      );
      expect(waiting.status, Shelf.waiting);
      expect(waiting.lastChapter, 1);
    });

    test('that is empty, or over 500 long, is refused', () async {
      final invalid = throwsA(
        isA<ApiError>().having((e) => e.code, 'code', 'invalid'),
      );

      await expectLater(api.previewImport(const []), invalid);
      await expectLater(api.importWorks(const []), invalid);
      await expectLater(
        api.importWorks([
          for (var i = 1; i <= 501; i++)
            ImportWork(
              work: WorkId(site: 'ao3', siteWorkId: '$i'),
            ),
        ]),
        invalid,
      );
    });
  });

  group('the catalogue', () {
    // Two fics of one fandom and pairing, and two that share nothing with
    // them or with each other.
    final longWay = fic();
    final rain = fic(
      id: '2',
      title: 'A Study in Rain',
      authors: ['otherwriter'],
      tags: ['Slow Burn', 'Hurt/Comfort'],
      summary: 'It rains in Baker Street.',
      chapters: 20,
      planned: 20,
      complete: true,
      words: 90000,
      updatedAt: '2026-04-01',
    );
    final boats = fic(
      site: 'ffn',
      id: '3',
      title: 'Paper Boats',
      authors: ['driftwood'],
      fandoms: ['Avatar: The Last Airbender'],
      relationships: [],
      tags: ['Found Family'],
      summary: null,
      words: 3000,
      updatedAt: '2026-02-01',
    );
    final rooms = fic(
      id: '4',
      title: 'Three Rooms',
      authors: ['inkwell'],
      fandoms: ['Les Misérables - Victor Hugo'],
      relationships: [],
      tags: ['Character Study'],
      summary: null,
      words: 12000,
      updatedAt: '2026-01-01',
    );

    List<String> titles(Iterable<Found> works) => [
      for (final work in works) work.title,
    ];
    Future<List<String>> found(BrowseQuery query) async =>
        titles((await api.search(query)).works);
    Future<List<String>> suggested() async => [
      for (final one in (await api.suggestions()).recommendations)
        one.work.title,
    ];

    setUp(() async {
      await join('reader');
      await api.observe([longWay, rain, boats, rooms]);
    });

    test('is searched by words in titles, tags, writers and summaries: every '
        'word has to be there', () async {
      expect(await found(const BrowseQuery(q: 'rain')), ['A Study in Rain']);
      expect(await found(const BrowseQuery(q: 'BAKER street')), [
        'A Study in Rain',
      ]);
      expect(await found(const BrowseQuery(q: 'driftwood')), ['Paper Boats']);
      expect(await found(const BrowseQuery(q: 'slow burn')), [
        'A Study in Rain',
        'The Long Way Round',
      ]);
      expect(await found(const BrowseQuery(q: 'slow -comfort')), [
        'The Long Way Round',
      ]);
      expect(await found(const BrowseQuery(q: 'slow boats')), isEmpty);
    });

    test('describes each fic it finds', () async {
      final page = await api.search(const BrowseQuery(q: 'rain'));

      expect(page.total, 1);
      expect(page.inLibrary, 0);
      final work = page.works.single;
      expect(work.id, idOf(rain));
      expect(work.url, 'https://archiveofourown.org/works/2');
      expect(work.complete, isTrue);
      expect(work.chaptersPosted, 20);
      expect(work.chaptersPlanned, 20);
      expect(work.words, 90000);
      expect(work.updatedAt, '2026-04-01');
      expect(work.details.authors, ['otherwriter']);
      expect(work.details.summary, 'It rains in Baker Street.');
      expect(work.shelf, isNull);
      expect(work.signal, isNull);
      expect(work.hidden, isFalse);
    });

    test(
      'comes newest update first unless another order is asked for',
      () async {
        expect(await found(const BrowseQuery()), [
          'A Study in Rain',
          'The Long Way Round',
          'Paper Boats',
          'Three Rooms',
        ]);
        expect(await found(const BrowseQuery(sort: BrowseOrder.longest)), [
          'A Study in Rain',
          'The Long Way Round',
          'Three Rooms',
          'Paper Boats',
        ]);
        expect(
          (await found(const BrowseQuery(sort: BrowseOrder.shortest))).first,
          'Paper Boats',
        );
        expect(await found(const BrowseQuery(sort: BrowseOrder.title)), [
          'A Study in Rain',
          'Paper Boats',
          'The Long Way Round',
          'Three Rooms',
        ]);
      },
    );

    test('offers the names it holds as they are typed: most fics first, '
        'in one fandom, however the name is written, and refuses a kind a '
        'filter does not ask for', () async {
      await api.observe([
        {
          ...fic(id: '11', title: 'Eleven'),
          'characters': ['Hermione Granger', 'Draco Malfoy'],
          'relationships': ['Hermione Granger/Draco Malfoy'],
          'categories': ['F/M'],
        },
        {
          ...fic(id: '12', title: 'Twelve'),
          'characters': ['Hermione Granger', 'Éowyn'],
          'relationships': ['Draco M./Hermione G.'],
          'categories': ['F/F'],
        },
        {
          ...fic(id: '13', title: 'Thirteen', fandoms: ['The Owl House']),
          'characters': ['Hermione Granger', 'Luz Noceda'],
          'relationships': <String>[],
          'categories': ['F/F'],
        },
      ]);
      Future<List<(String, int)>> named(
        String kind, {
        String? fandom,
        String typed = '',
        int limit = 12,
      }) async => [
        for (final name in await api.names(
          kind,
          fandom: fandom,
          typed: typed,
          limit: limit,
        ))
          (name.name, name.works),
      ];

      // Most fics first; then by name, capitals aside.
      expect(await named('character'), [
        ('Hermione Granger', 3),
        ('Draco Malfoy', 1),
        ('Luz Noceda', 1),
        ('Éowyn', 1),
      ]);
      expect(await named('character', limit: 2), [
        ('Hermione Granger', 3),
        ('Draco Malfoy', 1),
      ]);
      // One fandom, however its name is written.
      expect(await named('character', fandom: 'Owl House (Cartoon)'), [
        ('Hermione Granger', 1),
        ('Luz Noceda', 1),
      ]);
      // Typed as a site writes it, in capitals, or without its accent.
      expect(await named('character', typed: 'Hermione G.'), [
        ('Hermione Granger', 3),
      ]);
      expect(await named('character', typed: 'LUZ'), [('Luz Noceda', 1)]);
      expect(await named('character', typed: 'eowyn'), [('Éowyn', 1)]);
      // A pairing written either way round is found by either.
      expect(await named('relationship', typed: 'draco m/hermione g'), [
        ('Draco M./Hermione G.', 1),
        ('Hermione Granger/Draco Malfoy', 1),
      ]);
      expect(await named('category'), [('F/F', 2), ('F/M', 1)]);
      await expectLater(
        api.names('fandom'),
        throwsA(
          isA<ApiError>()
              .having((e) => e.status, 'status', 400)
              .having((e) => e.code, 'code', 'invalid'),
        ),
      );
    });

    group('narrowed by what is typed in a search', () {
      // Three fics of one fandom, written as each site writes it.
      final hexside = {
        ...fic(
          id: '9000001',
          title: 'Hexside Nights',
          authors: ['nightowl'],
          fandoms: ['The Owl House (Cartoon)'],
          relationships: ['Amity Blight/Luz Noceda'],
          tags: ['Fluff'],
          complete: true,
          words: 12000,
          updatedAt: '2026-05-03',
        ),
        'characters': ['Luz Noceda', 'Amity Blight', 'Eda Clawthorne'],
        'rating': 'Teen And Up Audiences',
        'language': 'English',
        'categories': ['F/F'],
        'warnings': ['No Archive Warnings Apply'],
        'likes': 50,
        'comments': 5,
        'hits': 1000,
        'publishedAt': '2026-01-01',
      };
      final rests = {
        ...fic(
          id: '9000002',
          title: 'The Owl Lady Rests',
          authors: ['quietbell'],
          fandoms: ['The Owl House (Cartoon)'],
          relationships: ['Eda Clawthorne & Raine Whispers'],
          tags: ['Angst'],
          words: 60000,
          updatedAt: '2026-05-02',
        ),
        'characters': ['Eda Clawthorne', 'Raine Whispers'],
        'rating': 'Mature',
        'language': 'Español',
        'categories': ['Gen'],
        'warnings': ['Major Character Death'],
        'follows': 10,
        'comments': 5,
        'hits': 1000,
      };
      final post = {
        ...fic(
          site: 'ffn',
          id: '99000003',
          title: 'Palisman Post',
          authors: ['quietbell'],
          fandoms: ['Owl House'],
          relationships: ['Luz N./Amity B.'],
          tags: ['Romance', 'Humor'],
          complete: true,
          words: 3000,
          updatedAt: '2026-05-01',
        ),
        'characters': ['Luz N.', 'Amity B.'],
        'rating': 'T',
        'language': 'Spanish',
        'likes': 50,
        'follows': 3,
        'hits': 20,
        'publishedAt': '2025-06-01',
      };
      const owls = 'fandom:"Owl House"';

      setUp(() => api.observe([hexside, rests, post]));

      test('each filter means the same here as on the server', () async {
        final asked = <String, List<String>>{
          '': ['Hexside Nights', 'The Owl Lady Rests', 'Palisman Post'],
          // In whole words, as either site writes the name.
          'character:luz': ['Hexside Nights', 'Palisman Post'],
          'character:eda': ['Hexside Nights', 'The Owl Lady Rests'],
          'character:noc': [],
          // Everyone named, in one pairing, in any order.
          'pairing:luz/amity': ['Hexside Nights', 'Palisman Post'],
          'pairing:"amity & luz"': ['Hexside Nights', 'Palisman Post'],
          'pairing:amity/eda': [],
          'pairing:"raine & eda"': ['The Owl Lady Rests'],
          'rating:teen': ['Hexside Nights', 'Palisman Post'],
          '-rating:teen': ['The Owl Lady Rests'],
          'rating:general,mature': ['The Owl Lady Rests'],
          'genre:romance': ['Palisman Post'],
          'category:f/f': ['Hexside Nights'],
          '-warning:"major character death"': [
            'Hexside Nights',
            'Palisman Post',
          ],
          'language:spanish': ['The Owl Lady Rests', 'Palisman Post'],
          'complete:yes': ['Hexside Nights', 'Palisman Post'],
          'words>10k': ['Hexside Nights', 'The Owl Lady Rests'],
          'words<5000': ['Palisman Post'],
          'tag:angst': ['The Owl Lady Rests'],
          '-tag:angst': ['Hexside Nights', 'Palisman Post'],
          'author:quietbell': ['The Owl Lady Rests', 'Palisman Post'],
          'site:ffn': ['Palisman Post'],
          '-site:ffn': ['Hexside Nights', 'The Owl Lady Rests'],
          'luz': ['Hexside Nights', 'Palisman Post'],
          '-luz': ['The Owl Lady Rests'],
        };
        // (Every difference at once.)
        final got = {
          for (final filter in asked.keys)
            filter: await found(BrowseQuery(filters: '$owls $filter'.trim())),
        };
        expect([
          for (final filter in asked.keys)
            if (got[filter]!.join(' | ') != asked[filter]!.join(' | '))
              '$filter: ${got[filter]}',
        ], isEmpty);
      });

      test('comes in each of its orders: what is not known last, and fics '
          'that tie newest to the catalogue first', () async {
        final orders = <BrowseOrder, List<String>>{
          .updated: ['Hexside Nights', 'The Owl Lady Rests', 'Palisman Post'],
          .published: ['Hexside Nights', 'Palisman Post', 'The Owl Lady Rests'],
          .liked: ['Palisman Post', 'Hexside Nights', 'The Owl Lady Rests'],
          .followed: ['The Owl Lady Rests', 'Palisman Post', 'Hexside Nights'],
          .commented: ['The Owl Lady Rests', 'Hexside Nights', 'Palisman Post'],
          .read: ['The Owl Lady Rests', 'Hexside Nights', 'Palisman Post'],
          .longest: ['The Owl Lady Rests', 'Hexside Nights', 'Palisman Post'],
          .shortest: ['Palisman Post', 'Hexside Nights', 'The Owl Lady Rests'],
          .title: ['Hexside Nights', 'Palisman Post', 'The Owl Lady Rests'],
        };
        expect(orders.keys.toSet(), BrowseOrder.values.toSet());
        final got = {
          for (final order in orders.keys)
            order: await found(BrowseQuery(filters: owls, sort: order)),
        };
        expect([
          for (final order in orders.keys)
            if (got[order]!.join(' | ') != orders[order]!.join(' | '))
              '${order.name}: ${got[order]}',
        ], isEmpty);
      });
    });

    test('is narrowed to one fandom, and to what is complete', () async {
      final fandoms = await api.fandoms();
      expect(fandoms.first.fandom, 'Sherlock Holmes - Arthur Conan Doyle');
      expect(fandoms.first.works, 2);
      expect(fandoms, hasLength(3));

      // (The fandom as the filters write it: its name.)
      final sherlock = BrowseQuery(filters: 'fandom:"${fandoms.first.fandom}"');
      expect(await found(sherlock), ['A Study in Rain', 'The Long Way Round']);
      expect(
        await found(
          sherlock.copyWith(filters: '${sherlock.filters} complete:yes'),
        ),
        ['A Study in Rain'],
      );
      expect(await found(sherlock.copyWith(q: 'boats')), isEmpty);
    });

    test(
      'leaves out what is in the hoard, and says how many that is',
      () async {
        await api.hoard(idOf(longWay));

        final page = await api.search(const BrowseQuery(q: 'slow'));

        expect(titles(page.works), ['A Study in Rain']);
        expect(page.total, 1);
        expect(page.inLibrary, 1);
      },
    );

    test('comes a page at a time', () async {
      final first = await api.search(const BrowseQuery(), limit: 3);
      final rest = await api.search(const BrowseQuery(), limit: 3, offset: 3);
      final past = await api.search(const BrowseQuery(), limit: 3, offset: 4);

      expect(first.total, 4);
      expect(titles(first.works), hasLength(3));
      expect(titles(rest.works), ['Three Rooms']);
      expect(rest.total, 4);
      expect(past.works, isEmpty);
    });

    test('a fic nobody has opened is not in it', () async {
      await api.hoard(const WorkRef.url('https://archiveofourown.org/works/9'));
      await api.unhoard(const WorkId(site: 'ao3', siteWorkId: '9'));

      expect((await api.search(const BrowseQuery())).total, 4);
      expect((await api.suggestions()).catalogue, 4);
    });

    test(
      'suggests nothing to a reader who has hoarded and said nothing',
      () async {
        final none = await api.suggestions();

        expect(none.total, 0);
        expect(none.recommendations, isEmpty);
        expect(none.catalogue, 4);
      },
    );

    test('suggests what shares a fandom or a pairing with the hoard, and '
        'says what it shares, strongest first', () async {
      await api.hoard(idOf(longWay));

      final answer = await api.suggestions();

      expect(answer.total, 1);
      final one = answer.recommendations.single;
      expect(one.work.title, 'A Study in Rain');
      expect(one.work.shelf, isNull);
      expect(
        [for (final reason in one.reasons) (reason.kind, reason.tag)],
        [
          ('relationship', 'Sherlock Holmes/John Watson'),
          ('fandom', 'Sherlock Holmes - Arthur Conan Doyle'),
          ('tag', 'Slow Burn'),
        ],
      );
      for (final reason in one.reasons) {
        expect(reason.because, 'The Long Way Round');
        expect(reason.explicit, isFalse);
      }
    });

    test('does not suggest a fic for one shared tag', () async {
      await api.observe([
        fic(
          id: '5',
          title: 'Elsewhere',
          authors: ['someone'],
          fandoms: ['Another Fandom'],
          relationships: [],
          tags: ['Found Family'],
        ),
      ]);
      await api.hoard(idOf(boats));

      expect(await suggested(), isEmpty);
    });

    test('says which parts come next in the series the reader has finished '
        'a part of, where it has them and the reader does not', () async {
      Future<List<(String, int, String, bool)>> next() async => [
        for (final part in await api.nextParts())
          (part.series, part.position, part.work.title, part.work.hidden),
      ];
      await api.observe([lampOne, lampTwo, lampThree]);

      expect(await next(), isEmpty, reason: 'nothing is finished');

      await api.move((await api.hoard(idOf(lampOne))).work.id, Shelf.finished);
      expect(await next(), [('55', 2, 'The Lamplighter’s Apprentice', false)]);

      await api.hide(idOf(lampTwo));
      expect((await next()).single.$4, isTrue, reason: 'not interested in');

      await api.hoard(idOf(lampTwo));
      expect(await next(), isEmpty, reason: 'it is hoarded');

      await api.move(idOf(lampTwo), Shelf.finished);
      expect((await next()).single.$3, 'What the Fog Kept');

      // Two said to be the same part: the one seen last.
      await api.observe([
        fic(id: '5504', title: 'Fog', series: [partOf('Lamps', 3)]),
      ]);
      expect((await next()).single.$3, 'Fog');
    });

    test('takes "more like this" on a fic outside the hoard as something '
        'asked for outright', () async {
      await api.observe([
        fic(
          id: '6',
          title: 'Barricade Days',
          authors: ['someone'],
          fandoms: ['Les Misérables - Victor Hugo'],
          relationships: [],
          tags: [],
        ),
      ]);

      expect((await api.steer(idOf(rooms), Steer.more)).signal, Steer.more);

      final answer = await api.suggestions();
      // Not the fic itself: something has been said about it.
      expect(
        [for (final one in answer.recommendations) one.work.title],
        ['Barricade Days'],
      );
      final reason = answer.recommendations.single.reasons.single;
      expect(reason.kind, 'fandom');
      expect(reason.because, 'Three Rooms');
      expect(reason.explicit, isTrue);
    });

    test('counts "less like this", a low rating and a dropped fic against '
        'what they share', () async {
      await api.hoard(idOf(longWay));
      expect(await suggested(), ['A Study in Rain']);

      await api.steer(idOf(longWay), Steer.less);
      expect(await suggested(), isEmpty);

      await api.steer(idOf(longWay), Steer.exclude);
      expect(await suggested(), isEmpty, reason: 'it is not learned from');

      await api.steer(idOf(longWay), null);
      expect(await suggested(), ['A Study in Rain']);

      await api.rate(idOf(longWay), 1);
      expect(await suggested(), isEmpty);
      await api.rate(idOf(longWay), null);

      await api.move(idOf(longWay), Shelf.dropped);
      expect(await suggested(), isEmpty);
    });

    test('never suggests a fic the reader is not interested in', () async {
      await api.hoard(idOf(longWay));

      final hidden = await api.hide(idOf(rain));
      expect(hidden.hidden, isTrue);
      expect(hidden.signal, isNull);
      expect(await suggested(), isEmpty);

      await api.clearSignal(idOf(rain));
      expect(await suggested(), ['A Study in Rain']);
    });

    test('never suggests a fic with a tag the reader excluded, however the '
        'tag is capitalised', () async {
      await api.hoard(idOf(longWay));
      expect(await api.exclusions(), isEmpty);

      // Kept once each whatever the capitals, in the order of the alphabet.
      expect(await api.exclude(['hurt/comfort', 'Zombies', 'Hurt/Comfort']), [
        'hurt/comfort',
        'Zombies',
      ]);
      expect(await api.exclusions(), ['hurt/comfort', 'Zombies']);
      expect(await suggested(), isEmpty);

      expect(await api.exclude([]), isEmpty);
      expect(await suggested(), ['A Study in Rain']);
    });

    test('keeps what the reader has said, about hoarded fics and others, '
        'until it is taken back', () async {
      await api.hoard(idOf(longWay));
      await api.steer(idOf(longWay), Steer.more);
      await api.steerBy(idOf(longWay), ['pairing']);
      await api.hide(idOf(boats));

      final said = await api.signals();
      expect(
        titles(said),
        unorderedEquals(['The Long Way Round', 'Paper Boats']),
      );
      final more = said.firstWhere((found) => found.title != 'Paper Boats');
      expect(more.signal, Steer.more);
      expect(more.aspects, ['pairing']);
      expect(more.shelf, Shelf.toRead);
      expect(more.hidden, isFalse);
      final hidden = said.firstWhere((found) => found.title == 'Paper Boats');
      expect(hidden.hidden, isTrue);
      expect(hidden.shelf, isNull);

      // Unhoarding a fic does not take back what was said about it.
      await api.unhoard(idOf(longWay));
      expect(await api.signals(), hasLength(2));

      await api.clearSignal(idOf(longWay));
      await api.clearSignal(idOf(boats));
      expect(await api.signals(), isEmpty);
      await expectLater(
        api.clearSignal(idOf(boats)),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 404)),
      );
    });

    test('suggestions come a page at a time, best first', () async {
      await api.observe([
        for (var i = 10; i < 15; i++)
          fic(id: '$i', title: 'Case $i', authors: ['writer $i'], tags: []),
      ]);
      await api.hoard(idOf(longWay));

      final all = await api.suggestions();
      final first = await api.suggestions(limit: 4);
      final rest = await api.suggestions(limit: 4, offset: 4);

      expect(all.total, 6);
      expect(first.total, 6);
      expect(first.recommendations, hasLength(4));
      expect(rest.recommendations, hasLength(2));
      expect(
        {
          for (final one in [...first.recommendations, ...rest.recommendations])
            one.work.title,
        },
        {for (final one in all.recommendations) one.work.title},
      );
    });
  });

  test('a taken name and a short password are refused', () async {
    await join('reader');

    await expectLater(
      api.createAccount(username: 'reader', password: _password),
      throwsA(
        isA<ApiError>()
            .having((e) => e.status, 'status', 409)
            .having((e) => e.code, 'code', 'username_taken'),
      ),
    );
    await expectLater(
      api.createAccount(username: 'another', password: 'short'),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'invalid')),
    );
  });

  test('an address that is not a fic is refused', () async {
    await join('reader');

    await expectLater(
      api.hoard(const WorkRef.url('https://example.org/a-page')),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'invalid')),
    );
  });

  test('hoarding from a page of the fic tells the catalogue what the page '
      'said', () async {
    await join('reader');
    final story = fic();

    final entry = await api.hoard(
      idOf(story),
      shelf: Shelf.reading,
      meta: story,
    );

    expect(entry.status, Shelf.reading);
    expect(entry.work.title, 'The Long Way Round');
    expect(entry.work.chaptersPosted, 5);
    expect(entry.newChapters, 0);
  });

  test('reading from a page of the fic tells the catalogue what the page '
      'said', () async {
    await join('reader');
    final story = fic();

    final entry = await api.progress(idOf(story), chapter: 2, meta: story);

    expect(entry.lastChapter, 2);
    expect(entry.work.title, 'The Long Way Round');
    expect(entry.unreadChapters, 3);
  });

  test(
    'what a page says is taken only for the fic it is the page of',
    () async {
      await join('reader');
      const another = WorkId(site: 'ao3', siteWorkId: '777');

      await expectLater(
        api.hoard(another, meta: fic()),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 400)),
      );
      await expectLater(
        api.progress(another, chapter: 1, meta: fic()),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 400)),
      );
      expect(await api.library(), isEmpty);
    },
  );

  test('a fic nobody has opened is known only by where it is', () async {
    await join('reader');

    final phone = await api.hoard(
      const WorkRef.url('https://m.fanfiction.net/s/555/3/A-Title'),
    );

    expect(phone.work.site, 'ffn');
    expect(phone.work.siteWorkId, '555');
    expect(phone.work.title, isEmpty);
    expect(phone.work.url, 'https://www.fanfiction.net/s/555/1/');
    expect(phone.work.readUrl, phone.work.url);
    expect(phone.work.chaptersPosted, isNull);
    expect(phone.unreadChapters, 0);
  });

  group('a fic whose page has been opened', () {
    final story = fic();
    final id = idOf(story);

    setUp(() async {
      await join('reader');
      await api.observe([story]);
    });

    test('is known by its title, its writer and its chapters', () async {
      final entry = await api.hoard(id);

      expect(entry.work.known, isTrue);
      expect(entry.work.title, 'The Long Way Round');
      expect(entry.work.authors, ['quillfeather']);
      expect(entry.work.fandoms, ['Sherlock Holmes - Arthur Conan Doyle']);
      expect(entry.work.relationships, ['Sherlock Holmes/John Watson']);
      expect(entry.work.tags, ['Slow Burn', 'Case Fic']);
      expect(entry.work.summary, 'A case that will not stay closed.');
      expect(entry.work.chaptersPosted, 5);
      expect(entry.work.chaptersPlanned, 12);
      expect(entry.work.words, 41250);
      expect(entry.work.complete, isFalse);
      expect(entry.work.updatedAt, '2026-03-01');
      expect(entry.status, Shelf.toRead);
      expect(entry.unreadChapters, 5);
      // Just hoarded: what is already there is not news.
      expect(entry.newChapters, 0);
      expect(entry.newlyComplete, isFalse);
      expect(entry.work.readUrl, 'https://archiveofourown.org/works/1234567');
    });

    test('reading goes forward only, unless going back is meant', () async {
      await api.hoard(id);

      final third = await api.progress(id, chapter: 3);
      expect(third.lastChapter, 3);
      expect(third.status, Shelf.reading);
      expect(third.unreadChapters, 2);
      expect(third.startedAt, isNotNull);
      expect(third.progressAt, isNotNull);
      expect(
        third.work.readUrl,
        'https://archiveofourown.org/works/1234567/navigate#chapter-4',
      );

      // A device that reports late does not take the reader back.
      expect((await api.progress(id, chapter: 2)).lastChapter, 3);

      final back = await api.progress(id, chapter: 2, reread: true);
      expect(back.lastChapter, 2);
      expect(back.unreadChapters, 3);
    });

    test('told late (read with no connection): going back from before newer '
        'reading is not taken, and a fic not hoarded is refused, not '
        'hoarded', () async {
      await api.hoard(id);
      await api.progress(id, chapter: 3);
      final early = DateTime.utc(2026, 1, 2);

      final late = await api.progress(
        id,
        chapter: 1,
        reread: true,
        at: early,
        onlyIfHoarded: true,
      );
      expect(late.lastChapter, 3);

      await api.unhoard(id);
      await expectLater(
        api.progress(id, chapter: 4, at: early, onlyIfHoarded: true),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 404)),
      );
      expect(await api.library(), isEmpty);
    });

    test('reading one not in the hoard hoards it, as being read', () async {
      final entry = await api.progress(id, chapter: 1);

      expect(entry.status, Shelf.reading);
      expect(await api.library(), hasLength(1));
    });

    test('where the reader stopped inside a chapter is kept, and it marks '
        'nothing read', () async {
      await api.hoard(id);
      await api.progress(id, chapter: 2);
      expect((await api.entry(id)).place, isNull);

      final kept = await api.keepPlace(id, chapter: 3, fraction: 0.425);

      expect(kept.place?.chapter, 3);
      expect(kept.place?.fraction, 0.425);
      expect(kept.place?.at, isNotEmpty);
      expect(kept.lastChapter, 2);
      expect((await api.entry(id)).place?.fraction, 0.425);
      expect((await api.library()).single.place?.chapter, 3);
    });

    test('a place told late, read with no connection, does not undo a '
        'newer one; told late with nothing newer, it is kept', () async {
      await api.hoard(id);
      await api.keepPlace(id, chapter: 3, fraction: 0.6);
      // (Before either server's clock: the real one's, and the stand-in's.)
      final earlier = DateTime.utc(2025, 6, 1, 12);

      final late = await api.keepPlace(
        id,
        chapter: 3,
        fraction: 0.1,
        at: earlier,
      );
      expect(late.place?.fraction, 0.6);

      final other = WorkId(site: id.site, siteWorkId: '${id.siteWorkId}9');
      await api.hoard(other);
      final kept = await api.keepPlace(
        other,
        chapter: 2,
        fraction: 0.3,
        at: earlier,
      );
      expect(kept.place?.fraction, 0.3);
      expect(DateTime.parse(kept.place!.at), earlier);
    });

    test('the newest place wins, scrolling back included', () async {
      await api.hoard(id);
      await api.keepPlace(id, chapter: 1, fraction: 0.8);

      final back = await api.keepPlace(id, chapter: 1, fraction: 0.2);

      expect(back.place?.fraction, 0.2);
    });

    test('a place in a chapter already read is not kept, and a place is '
        'gone once its chapter is read', () async {
      await api.hoard(id);
      await api.progress(id, chapter: 2);

      expect((await api.keepPlace(id, chapter: 2, fraction: 0.5)).place, null);
      expect((await api.keepPlace(id, chapter: 1, fraction: 0.5)).place, null);

      await api.keepPlace(id, chapter: 3, fraction: 0.5);
      final read = await api.progress(id, chapter: 3);

      expect(read.place, isNull);
      expect((await api.entry(id)).place, isNull);
    });

    test('a place further on outlasts reading up to before it', () async {
      await api.hoard(id);
      await api.keepPlace(id, chapter: 4, fraction: 0.5);

      final read = await api.progress(id, chapter: 2);

      expect(read.place?.chapter, 4);
    });

    test('a fic outside the hoard has no place, and a place has to be '
        'somewhere in a chapter', () async {
      await expectLater(
        api.keepPlace(id, chapter: 1, fraction: 0.5),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 404)),
      );
      await api.hoard(id);
      for (final (chapter, fraction) in [(0, 0.5), (1, 1.5), (1, -0.1)]) {
        await expectLater(
          api.keepPlace(id, chapter: chapter, fraction: fraction),
          throwsA(isA<ApiError>().having((e) => e.status, 'status', 400)),
          reason: '$chapter, $fraction',
        );
      }
      expect((await api.entry(id)).place, isNull);
    });

    test('the fics of a list that are hoarded are looked up together, in '
        'the order asked', () async {
      const other = WorkId(site: 'ffn', siteWorkId: '424242');
      const stranger = WorkId(site: 'ao3', siteWorkId: '999');
      await api.hoard(other);
      await api.hoard(id);
      await api.progress(id, chapter: 2);

      final found = await api.lookup([id, stranger, other]);

      expect(found.map((entry) => entry.key), ['ao3:1234567', 'ffn:424242']);
      expect(found.first.lastChapter, 2);
      expect(found.first.work.title, 'The Long Way Round');
      expect(await api.lookup([stranger]), isEmpty);
      expect(await api.lookup([]), isEmpty);
    });

    test('no more than 200 are looked up at once', () async {
      List<WorkId> many(int count) => [
        for (var at = 1; at <= count; at++)
          WorkId(site: 'ao3', siteWorkId: '$at'),
      ];

      expect(await api.lookup(many(200)), isEmpty);
      await expectLater(
        api.lookup(many(201)),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 400)),
      );
    });

    test('chapters posted since are news until they are marked seen', () async {
      await api.hoard(id);

      await api.observe([fic(chapters: 7, updatedAt: '2026-03-20')]);
      final news = await api.entry(id);
      expect(news.newChapters, 2);
      expect(news.unreadChapters, 7);

      await api.markSeen(works: [id]);
      final seen = await api.entry(id);
      expect(seen.newChapters, 0);
      expect(seen.unreadChapters, 7);

      await api.observe([
        fic(chapters: 8, planned: 8, complete: true, updatedAt: '2026-04-02'),
      ]);
      final done = await api.entry(id);
      expect(done.newChapters, 1);
      expect(done.newlyComplete, isTrue);
      expect(done.work.complete, isTrue);

      await api.markSeen();
      final quiet = await api.entry(id);
      expect(quiet.newChapters, 0);
      expect(quiet.newlyComplete, isFalse);
    });

    test('how many words the unread and the new chapters come to is said, '
        'where the fic was seen at that length', () async {
      await api.hoard(id);
      final whole = await api.entry(id);
      expect(whole.unreadWords, 41250);
      expect(whole.newWords, isNull);

      // It was never seen with three chapters: how long it was then is
      // not known.
      await api.progress(id, chapter: 3);
      expect((await api.entry(id)).unreadWords, isNull);

      await api.progress(id, chapter: 5);
      expect((await api.entry(id)).unreadWords, 0);

      await api.observe([
        fic(chapters: 7, words: 55900, updatedAt: '2026-03-20'),
      ]);
      final news = await api.entry(id);
      expect(news.newWords, 14650);
      expect(news.unreadWords, 14650);
      expect((await api.library()).single.newWords, 14650);

      await api.markSeen(works: [id]);
      final seen = await api.entry(id);
      expect(seen.newWords, isNull);
      expect(seen.unreadWords, 14650);
    });

    test('reading a new chapter is having seen it', () async {
      await api.hoard(id);
      await api.progress(id, chapter: 5);
      await api.observe([fic(chapters: 7, updatedAt: '2026-03-20')]);

      final entry = await api.progress(id, chapter: 6);

      expect(entry.newChapters, 1);
      expect(entry.unreadChapters, 1);
    });

    test('an older copy of its page does not undo a newer one', () async {
      FakeHoard.meanOldCopies();
      await api.hoard(id);
      await api.observe([fic(chapters: 7, updatedAt: '2026-03-20')]);

      await api.observe([fic(updatedAt: '2026-03-10')]);

      expect((await api.entry(id)).work.chaptersPosted, 7);
    });

    test('the Finished shelf counts all of it as read', () async {
      await api.hoard(id);

      final finished = await api.move(id, Shelf.finished);
      expect(finished.status, Shelf.finished);
      expect(finished.lastChapter, 5);
      expect(finished.unreadChapters, 0);
      expect(finished.finishedAt, isNotNull);

      final dropped = await api.move(id, Shelf.dropped);
      expect(dropped.status, Shelf.dropped);
      expect(dropped.finishedAt, isNull);
      expect(dropped.lastChapter, 5);
    });

    test('a rating and a note are kept, and taken away', () async {
      await api.hoard(id);

      expect((await api.rate(id, 4)).rating, 4);
      expect((await api.annotate(id, 'Reread in winter.')).note, isNotNull);
      final kept = await api.entry(id);
      expect(kept.rating, 4);
      expect(kept.note, 'Reread in winter.');

      expect((await api.rate(id, null)).rating, isNull);
      expect((await api.annotate(id, null)).note, isNull);
      await expectLater(
        api.rate(id, 9),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'invalid')),
      );
    });

    test('what is said to steer suggestions is kept on the fic', () async {
      await api.hoard(id);

      expect((await api.steer(id, Steer.more)).signal, Steer.more);
      final narrowed = await api.steerBy(id, ['pairing', 'length']);
      expect(narrowed.aspects, ['pairing', 'length']);
      final entry = await api.entry(id);
      expect(entry.signal, Steer.more);
      expect(entry.aspects, ['pairing', 'length']);

      // "Do not learn from this" is about all of it.
      final excluded = await api.steer(id, Steer.exclude);
      expect(excluded.signal, Steer.exclude);
      expect(excluded.aspects, isEmpty);

      expect((await api.steer(id, null)).signal, isNull);
      expect((await api.entry(id)).signal, isNull);
    });

    test('what is not in the hoard cannot be moved or rated', () async {
      final absent = isA<ApiError>().having((e) => e.status, 'status', 404);

      await expectLater(api.move(id, Shelf.reading), throwsA(absent));
      await expectLater(api.rate(id, 3), throwsA(absent));
      await expectLater(api.annotate(id, 'x'), throwsA(absent));
    });
  });

  group('a complete fic', () {
    final story = fic(
      id: '777',
      title: 'Three Rooms',
      chapters: 3,
      planned: 3,
      complete: true,
    );
    final id = idOf(story);

    setUp(() async {
      await join('reader');
      await api.observe([story]);
      await api.hoard(id);
    });

    test('is finished by reaching its last chapter', () async {
      expect((await api.progress(id, chapter: 2)).status, Shelf.reading);

      final end = await api.progress(id, chapter: 3);

      expect(end.status, Shelf.finished);
      expect(end.finishedAt, isNotNull);
      expect(end.unreadChapters, 0);
    });

    test(
      'leaves each move in the reading log, until it is unhoarded',
      () async {
        final before = await api.readingLog();
        expect(before.moves, isEmpty);
        await api.progress(id, chapter: 2);
        await api.progress(id, chapter: 2);
        await api.progress(id, chapter: 1, reread: true);
        await api.move(id, Shelf.finished);
        await api.importWorks([
          const ImportWork(
            work: WorkId(site: 'ao3', siteWorkId: '888'),
            chapter: 4,
          ),
        ]);

        final log = await api.readingLog();
        expect(
          log.moves.map(
            (move) => (move.key, move.fromChapter, move.toChapter, move.client),
          ),
          [
            ('ao3:777', 0, 2, 'app'),
            ('ao3:777', 2, 1, 'app'),
            ('ao3:888', 0, 4, 'import'),
          ],
        );
        expect(
          DateTime.parse(log.since).isAfter(DateTime.parse(log.moves.first.at)),
          isFalse,
        );

        await api.unhoard(id);

        expect((await api.readingLog()).moves.single.key, 'ao3:888');
      },
    );

    test('is being read again once the reader goes back in it', () async {
      await api.progress(id, chapter: 3);

      final back = await api.progress(id, chapter: 2, reread: true);

      expect(back.status, Shelf.reading);
      expect(back.finishedAt, isNull);
    });
  });

  test(
    'a fic hoarded by link learns its title without that being news',
    () async {
      await join('reader');
      final story = fic(id: '4242', chapters: 9);
      await api.hoard(idOf(story));

      await api.observe([story]);
      final entry = await api.entry(idOf(story));

      expect(entry.work.title, 'The Long Way Round');
      expect(entry.unreadChapters, 9);
      expect(entry.newChapters, 0);
    },
  );

  test('the hoard comes most recently read first', () async {
    await join('reader');
    final first = fic(id: '1', title: 'First');
    final second = fic(id: '2', title: 'Second');
    await api.observe([first, second]);
    await api.hoard(idOf(first));
    await api.hoard(idOf(second));

    await api.progress(idOf(first), chapter: 1);

    expect((await api.library()).map((e) => e.work.title), ['First', 'Second']);
  });

  group('what the sites call things', () {
    Uri cartoon(String name) =>
        Uri.https('www.fanfiction.net', '/cartoon/$name/');
    final house = cartoon('Lantern-House');
    Matcher refused(String message) => throwsA(
      isA<ApiError>()
          .having((e) => e.status, 'status', 400)
          .having((e) => e.message, 'message', message),
    );
    ListChoices? offered(FfnFandomFound found) =>
        (found as FfnFandomAt).choices;

    test("FanFiction.Net's fandoms: a section's list is read and told first; "
        'then a fandom is found by every reader, by any site’s name for it '
        'or by its first title alone', () async {
      await join('wren');
      expect(
        await api.ffnFandom('The Lantern House (Cartoon)', ['cartoon', 'tv']),
        isA<FfnSectionToRead>().having(
          (it) => it.section,
          'section',
          'cartoon',
        ),
      );
      await api.ffnListed('cartoon', [
        (name: 'Lantern House', address: house),
        (name: 'Gundam Wing/AC', address: cartoon('Gundam-Wing-AC')),
        // (What the server does not take is left out, and the rest kept.)
        (
          name: 'Elsewhere',
          address: Uri.https('www.fanfiction.net', '/book/Elsewhere/'),
        ),
        (name: 'Long ${'a' * 300}', address: cartoon('Long')),
      ]);

      await join('ash');
      expect(
        await api.ffnFandom('The Lantern House (Cartoon)', ['cartoon', 'tv']),
        isA<FfnFandomAt>()
            .having((it) => it.page, 'page', house)
            .having((it) => it.choices, 'choices', isNull),
      );
      expect(
        await api.ffnFandom('Gundam Wing', ['cartoon']),
        isA<FfnFandomAt>().having(
          (it) => it.page,
          'page',
          cartoon('Gundam-Wing-AC'),
        ),
      );
      for (final name in ['Elsewhere', 'Long ${'a' * 300}'.substring(0, 300)]) {
        expect(
          await api.ffnFandom(name, ['cartoon']),
          isA<FfnFandomNowhere>(),
          reason: name,
        );
      }
      expect(
        await api.ffnFandom('Elsewhere', ['cartoon', 'book']),
        isA<FfnSectionToRead>().having((it) => it.section, 'section', 'book'),
      );
    });

    test("what a fandom's page offers is known to every reader: what it "
        'offers now, in the order first offered; a page that offers none '
        'does not take its place, and a page no list has had is not '
        'kept', () async {
      await join('wren');
      await api.ffnListed('cartoon', [(name: 'Lantern House', address: house)]);
      await api.ffnOffered(
        house,
        const ListChoices(
          languages: {'English': '1', 'Español': '2'},
          characters: {'Wren A.': '101', 'Ash B.': '102'},
        ),
      );
      await api.ffnOffered(house, const ListChoices());

      await join('ash');
      var now = offered(await api.ffnFandom('Lantern House', ['cartoon']));
      expect(
        [now?.languages, now?.characters],
        [
          {'English': '1', 'Español': '2'},
          {'Wren A.': '101', 'Ash B.': '102'},
        ],
      );
      await api.ffnOffered(
        house,
        const ListChoices(characters: {'Cy O.': '103', 'Wren A.': '101'}),
      );
      now = offered(await api.ffnFandom('Lantern House', ['cartoon']));
      expect(
        [now?.languages, now?.characters.keys.toList()],
        [
          <String, String>{},
          ['Wren A.', 'Cy O.'],
        ],
      );

      await api.ffnOffered(
        cartoon('Unlisted'),
        const ListChoices(characters: {'Wren A.': '101'}),
      );
      expect(
        await api.ffnFandom('Unlisted', ['cartoon']),
        isA<FfnFandomNowhere>(),
      );
    });

    test('what is not a section, a fandom’s page or a choice on its form is '
        'refused, and nothing is asked without a sign-in', () async {
      await expectLater(
        api.ffnFandom('Lantern House', ['cartoon']),
        throwsA(
          isA<ApiError>().having((e) => e.signedOut, 'signedOut', isTrue),
        ),
      );
      await join('wren');
      for (final sections in [
        <String>[],
        ['cartoon', 'cartoon'],
        ['cartoons'],
      ]) {
        await expectLater(
          api.ffnFandom('Lantern House', sections),
          refused(
            '"sections" must be 1-9 of FanFiction.Net\'s sections, each '
            'once.',
          ),
          reason: '$sections',
        );
      }
      await expectLater(
        api.ffnFandom(' ', ['cartoon']),
        refused('"name" must be 1-300 characters.'),
      );
      await expectLater(
        api.ffnListed('cartoons', const []),
        refused(
          '"section" must be one of: anime, book, cartoon, comic, game, '
          'misc, movie, play, tv.',
        ),
      );
      // (A list with nothing in it, or nothing the server would take.)
      for (final fandoms in [
        const <({String name, Uri address})>[],
        [(name: ' ', address: house)],
      ]) {
        await expectLater(
          api.ffnListed('cartoon', fandoms),
          refused(
            '"fandoms" must not be empty in a whole list: every section has '
            'some.',
          ),
          reason: '$fandoms',
        );
      }
      await expectLater(
        api.ffnOffered(
          Uri.https('www.fanfiction.net', '/s/123/1/'),
          const ListChoices(),
        ),
        refused(
          '"page" must be a fandom\'s page on FanFiction.Net: '
          '/<section>/<name>/.',
        ),
      );
      for (final (choices, message) in [
        (
          const ListChoices(characters: {'Wren A.': '0101'}),
          '"characters[0].code" must be a number of 1-12 digits, not '
              'starting with 0.',
        ),
        (
          const ListChoices(characters: {'Wren A.': '1234567890123'}),
          '"characters[0].code" must be 1-12 characters.',
        ),
        (
          ListChoices(languages: {'English': '1', 'a' * 101: '2'}),
          '"languages[1].name" must be 1-100 characters.',
        ),
        (
          const ListChoices(languages: {' ': '1'}),
          '"languages[0].name" must be 1-100 characters.',
        ),
      ]) {
        await expectLater(
          api.ffnOffered(house, choices),
          refused(message),
          reason: message,
        );
      }
    });
  });

  group('saved searches', () {
    SavedSearch search(
      String name, {
      String q = '',
      String filters = '',
      BrowseOrder sort = BrowseOrder.updated,
      Set<String> places = const {},
    }) => SavedSearch(
      name: name,
      query: BrowseQuery(q: q, filters: filters, sort: sort),
      places: places,
    );
    List<String> names(SavedSearches kept) => [
      for (final each in kept.all) each.name,
    ];
    final refused = throwsA(
      isA<ApiError>().having((e) => e.status, 'status', 400),
    );

    test('are kept with the account in the order saved, one to a name '
        'whatever its capitals, and forgotten by name', () async {
      await join('reader');
      expect((await api.savedSearches()).all, isEmpty);

      final slow = (await api.keepSearch(
        search(
          ' Slow burns ',
          q: 'rain',
          filters: 'complete:yes',
          sort: BrowseOrder.title,
          places: {'server', 'ao3'},
        ),
      )).all.single;
      expect(
        [slow.name, slow.query, slow.places],
        [
          'Slow burns',
          const BrowseQuery(
            q: 'rain',
            filters: 'complete:yes',
            sort: BrowseOrder.title,
          ),
          {'server', 'ao3'},
        ],
      );
      expect(names(await api.keepSearch(search('Fluff'))), [
        'Slow burns',
        'Fluff',
      ]);

      // In the place of the one of the same name, as it is now written.
      final again = await api.keepSearch(search('SLOW BURNS', q: 'snow'));
      expect(names(again), ['SLOW BURNS', 'Fluff']);
      expect(again.all.first.query, const BrowseQuery(q: 'snow'));
      expect(again.all.first.places, isEmpty);
      // A name can be anything a reader types.
      expect(names(await api.keepSearch(search('../Ä/b?c=d'))), [
        'SLOW BURNS',
        'Fluff',
        '../Ä/b?c=d',
      ]);
      expect(names(await api.keepSearch(search('../ä/B?C=D'))), [
        'SLOW BURNS',
        'Fluff',
        '../ä/B?C=D',
      ]);

      expect(names(await api.forgetSearch('slow Burns')), [
        'Fluff',
        '../ä/B?C=D',
      ]);
      expect(names(await api.forgetSearch('none of that name')), [
        'Fluff',
        '../ä/B?C=D',
      ]);
      expect(names(await api.savedSearches()), ['Fluff', '../ä/B?C=D']);

      // Another reader has none of them.
      await join('other');
      expect((await api.savedSearches()).all, isEmpty);
      expect(names(await api.forgetSearch('Fluff')), isEmpty);
    });

    test('at most 100 are kept, and one with no name or a place that is no '
        'word is refused', () async {
      await join('reader');
      await expectLater(api.keepSearch(search('   ')), refused);
      await expectLater(
        api.keepSearch(search('Here', places: {'a/b'})),
        refused,
      );
      await expectLater(api.forgetSearch('  '), refused);
      expect((await api.savedSearches()).all, isEmpty);

      for (var i = 0; i < 100; i++) {
        await api.keepSearch(search('search $i'));
      }
      await expectLater(api.keepSearch(search('one more')), refused);
      final kept = await api.keepSearch(search('SEARCH 7', q: 'changed'));
      expect(kept.all, hasLength(100));
      expect(kept.all[7].query.q, 'changed');
    });
  });
}

/// What a server run by invite answers: one whose admin list names
/// "keeper", and where everyone else may make two invites. [connect] makes a
/// client of it; [invite] makes an invite from its command line.
void _keeping(HoardApi Function() connect, Future<String> Function() invite) {
  late HoardApi keeper;

  setUp(() async {
    keeper = connect();
    final made = await keeper.createAccount(
      username: 'keeper',
      password: _password,
      invite: await invite(),
    );
    keeper.token = made.token;
  });
  tearDown(() => keeper.close());

  /// Someone new, let in by [by] and signed in.
  Future<HoardApi> joined(
    String username, {
    required HoardApi by,
    String? note,
  }) async {
    final code = (await by.createInvite(note: note)).code;
    final device = connect();
    addTearDown(device.close);
    final made = await device.createAccount(
      username: username,
      password: _password,
      invite: code,
    );
    return device..token = made.token;
  }

  Matcher refused(int status, String message) => throwsA(
    isA<ApiError>()
        .having((e) => e.status, 'status', status)
        .having((e) => e.message, 'message', message),
  );

  final signedOut = throwsA(
    isA<ApiError>().having((e) => e.signedOut, 'signedOut', true),
  );

  test('nobody joins without an invite', () async {
    final stranger = connect();
    addTearDown(stranger.close);

    await expectLater(
      stranger.createAccount(username: 'stranger', password: _password),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'invalid')),
    );
    await expectLater(
      stranger.createAccount(
        username: 'stranger',
        password: _password,
        invite: 'hoard-made-up',
      ),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'bad_invite')),
    );
  });

  test('the name on the admin list runs the server, and invites without '
      'limit', () async {
    final account = await keeper.account();

    expect(account.admin, isTrue);
    expect(account.invitesLeft, isNull);
  });

  test('an invite is made with a reminder, listed, and works once', () async {
    final made = await keeper.createInvite(note: ' for ada ');
    expect(made.note, 'for ada');
    expect(made.code, isNotEmpty);

    final unused = (await keeper.invites()).first;
    expect(
      (unused.note, unused.used, unused.by, unused.usedBy),
      ('for ada', false, 'keeper', null),
    );

    final ada = connect();
    addTearDown(ada.close);
    await ada.createAccount(
      username: 'ada',
      password: _password,
      invite: made.code,
    );

    final used = (await keeper.invites()).first;
    expect((used.id, used.used, used.usedBy), (unused.id, true, 'ada'));
    await expectLater(
      ada.createAccount(
        username: 'bob',
        password: _password,
        invite: made.code,
      ),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'bad_invite')),
    );
  });

  test('invites are listed newest first; the one from the command line is '
      "nobody's", () async {
    await keeper.createInvite(note: 'first');
    await keeper.createInvite();

    final listed = await keeper.invites();

    expect(
      [for (final each in listed) (each.note, each.by, each.usedBy)],
      [
        (null, 'keeper', null),
        ('first', 'keeper', null),
        (null, null, 'keeper'),
      ],
    );
  });

  test('who does not run the server has an allowance, and sees only their '
      'own invites', () async {
    final ada = await joined('ada', by: keeper);
    expect((await ada.account()).invitesLeft, 2);
    expect(await ada.invites(), isEmpty);

    await ada.createInvite(note: 'one');
    await ada.createInvite(note: 'two');

    expect((await ada.account()).invitesLeft, 0);
    expect([for (final each in await ada.invites()) each.note], ['two', 'one']);
    await expectLater(
      ada.createInvite(note: 'three'),
      refused(403, 'You have used all your invites.'),
    );
    // Whoever runs the server sees everyone's, and whose each is.
    expect(
      [for (final each in await keeper.invites()) each.by],
      ['ada', 'ada', 'keeper', null],
    );
  });

  test('withdrawing an invite nobody has used gives it back, and its code '
      'stops working', () async {
    final ada = await joined('ada', by: keeper);
    final made = await ada.createInvite(note: 'one');
    await ada.createInvite(note: 'two');
    final one = (await ada.invites()).last;

    await ada.withdrawInvite(one.id);

    expect((await ada.account()).invitesLeft, 1);
    expect([for (final each in await ada.invites()) each.note], ['two']);
    final bob = connect();
    addTearDown(bob.close);
    await expectLater(
      bob.createAccount(
        username: 'bob',
        password: _password,
        invite: made.code,
      ),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'bad_invite')),
    );
  });

  test("an invite that was used, or is someone else's, cannot be "
      'withdrawn; whoever runs the server can withdraw any', () async {
    final ada = await joined('ada', by: keeper);
    final bob = await joined('bob', by: ada);
    await ada.createInvite(note: 'spare');
    final [spare, used] = await ada.invites();
    expect(used.usedBy, 'bob');

    await expectLater(
      ada.withdrawInvite(used.id),
      refused(404, 'No unused invite with that id.'),
    );
    await expectLater(
      bob.withdrawInvite(spare.id),
      refused(404, 'No unused invite with that id.'),
    );

    await keeper.withdrawInvite(spare.id);

    expect([for (final each in await ada.invites()) each.id], [used.id]);
  });

  test('the people on the server: who let each in, and how many came '
      'through them', () async {
    final ada = await joined('ada', by: keeper);
    await joined('bob', by: ada);

    final people = await keeper.people();

    expect(
      [
        for (final each in people)
          (each.username, each.admin, each.invitedBy, each.invited),
      ],
      [
        ('keeper', true, null, 2),
        ('ada', false, 'keeper', 1),
        ('bob', false, 'ada', 0),
      ],
    );
    expect(people.every((each) => !each.suspended), isTrue);
    // Active is to the day; someone who joined and did nothing more has
    // not been.
    expect(people[0].lastActiveAt, matches(RegExp(r'^\d{4}-\d\d-\d\d$')));
    expect(people[1].lastActiveAt, people[0].lastActiveAt);
    expect(people[2].lastActiveAt, isNull);
  });

  test('only who runs the server acts on people; not on themselves, and '
      'not on nobody', () async {
    final ada = await joined('ada', by: keeper);
    await joined('bob', by: ada);
    const notYours = 'Only the people who run this server can do that.';

    await expectLater(ada.people(), refused(403, notYours));
    await expectLater(
      ada.suspend('bob', suspended: true),
      refused(403, notYours),
    );
    await expectLater(ada.signOutPerson('bob'), refused(403, notYours));
    await expectLater(ada.deletePerson('bob'), refused(403, notYours));
    await expectLater(
      keeper.suspend('keeper', suspended: true),
      refused(403, 'Use the Account screen for your own account.'),
    );
    await expectLater(
      keeper.deletePerson('nobody'),
      refused(404, 'No such account.'),
    );
  });

  test('suspending signs someone out everywhere, shuts them out, and '
      'withdraws the invites they have not handed out', () async {
    final ada = await joined('ada', by: keeper);
    final token = await ada.createToken('Kobo bridge');
    final program = connect()..token = token.token;
    addTearDown(program.close);
    await joined('bob', by: ada);
    await ada.createInvite(note: 'spare');

    await keeper.suspend('ada', suspended: true);

    await expectLater(ada.account(), signedOut);
    await expectLater(program.library(), signedOut);
    await expectLater(
      ada.signIn(username: 'ada', password: _password),
      throwsA(
        isA<ApiError>()
            .having((e) => e.status, 'status', 403)
            .having((e) => e.code, 'code', 'suspended')
            .having((e) => e.signedOut, 'signedOut', isFalse),
      ),
    );
    final people = await keeper.people();
    expect(
      [for (final each in people) (each.username, each.suspended)],
      [('keeper', false), ('ada', true), ('bob', false)],
    );
    // The invite bob used stays on record; the spare is gone.
    expect(
      [for (final each in await keeper.invites()) (each.by, each.usedBy)],
      [('ada', 'bob'), ('keeper', 'ada'), (null, 'keeper')],
    );
  });

  test('lifting a suspension lets them sign in again, with what they '
      'had', () async {
    final ada = await joined('ada', by: keeper);
    await ada.hoard(_fic);
    await keeper.suspend('ada', suspended: true);

    await keeper.suspend('ada', suspended: false);

    final again = await ada.signIn(username: 'ada', password: _password);
    ada.token = again.token;
    expect(await ada.library(), hasLength(1));
    expect((await keeper.people())[1].suspended, isFalse);
  });

  test('signing someone out ends every sign-in and device token of '
      'theirs, and they can sign in again', () async {
    final ada = await joined('ada', by: keeper);
    final token = await ada.createToken('Kobo bridge');
    final program = connect()..token = token.token;
    addTearDown(program.close);

    expect(await keeper.signOutPerson('ada'), 2);

    await expectLater(ada.account(), signedOut);
    await expectLater(program.library(), signedOut);
    final again = await ada.signIn(username: 'ada', password: _password);
    expect(again.username, 'ada');
  });

  test('deleting someone leaves the people they let in answering to '
      'whoever let them in', () async {
    final ada = await joined('ada', by: keeper);
    final bob = await joined('bob', by: ada);
    await ada.createInvite(note: 'spare');

    expect(await keeper.deletePerson('ada'), ['ada']);

    await expectLater(ada.account(), signedOut);
    expect(
      [
        for (final each in await keeper.people())
          (each.username, each.invitedBy, each.invited),
      ],
      [('keeper', null, 1), ('bob', 'keeper', 0)],
    );
    expect((await bob.account()).username, 'bob');
    // The invites that were used stay on record, without the name that has
    // gone; the spare went with its maker.
    expect(
      [for (final each in await keeper.invites()) (each.by, each.usedBy)],
      [(null, 'bob'), ('keeper', null), (null, 'keeper')],
    );
  });

  test('deleting someone and everyone they let in removes them all', () async {
    final ada = await joined('ada', by: keeper);
    final bob = await joined('bob', by: ada);
    await joined('cyd', by: bob);
    await joined('dee', by: keeper);

    expect(await keeper.deletePerson('ada', invited: true), [
      'ada',
      'bob',
      'cyd',
    ]);

    expect(
      [for (final each in await keeper.people()) each.username],
      ['keeper', 'dee'],
    );
    await expectLater(bob.account(), signedOut);
  });

  test('an account that runs the server cannot delete itself', () async {
    await expectLater(
      keeper.deleteAccount(_password),
      refused(
        403,
        'This account helps run this server. Take it off the admin list '
        'first.',
      ),
    );
    expect((await keeper.account()).username, 'keeper');
  });

  test('the name that runs the server is not to be had in another '
      'spelling by someone invited', () async {
    final code = (await keeper.createInvite()).code;
    final other = connect();
    addTearDown(other.close);

    await expectLater(
      other.createAccount(
        username: 'Keeper',
        password: _password,
        invite: code,
      ),
      refused(409, 'That username is taken.'),
    );
  });
}
