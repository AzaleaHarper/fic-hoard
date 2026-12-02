// One set of questions, put to the real server (`apps/server`, started for
// each test and asked over HTTP) and to the stand-in the screen tests use.
// The same answers are expected of both: that is what lets a screen tested
// against the stand-in be trusted against the real thing.
//
// Run with:  flutter test test/contract

import 'package:fic_hoard/core/api/api_client.dart';
import 'package:fic_hoard/core/api/api_failure.dart';
import 'package:fic_hoard/core/api/hoard_api.dart';
import 'package:fic_hoard/core/api/models.dart';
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

    test('is narrowed to one fandom, and to what is complete', () async {
      final fandoms = await api.fandoms();
      expect(fandoms.first.fandom, 'Sherlock Holmes - Arthur Conan Doyle');
      expect(fandoms.first.works, 2);
      expect(fandoms, hasLength(3));

      final sherlock = BrowseQuery(fandom: fandoms.first.key);
      expect(await found(sherlock), ['A Study in Rain', 'The Long Way Round']);
      expect(await found(sherlock.copyWith(complete: true)), [
        'A Study in Rain',
      ]);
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

    test('reading one not in the hoard hoards it, as being read', () async {
      final entry = await api.progress(id, chapter: 1);

      expect(entry.status, Shelf.reading);
      expect(await api.library(), hasLength(1));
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

    test('reading a new chapter is having seen it', () async {
      await api.hoard(id);
      await api.progress(id, chapter: 5);
      await api.observe([fic(chapters: 7, updatedAt: '2026-03-20')]);

      final entry = await api.progress(id, chapter: 6);

      expect(entry.newChapters, 1);
      expect(entry.unreadChapters, 1);
    });

    test('an older copy of its page does not undo a newer one', () async {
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
}
