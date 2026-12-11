// Browse searching the sites with the catalogue: one list, newest update
// first, from every place ticked; each place's part as far as it goes;
// "Show more" asking only the places that are needed; what a site that
// lists nothing, or does not answer, leaves; and the ticks remembered.

import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/reader/site_names_repository.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';

const DiscoverView _browse = DiscoverView.browse;

/// A fic of the search's own, on [site], last updated [updated].
Map<String, dynamic> _lantern(
  String site,
  String id,
  String updated, {
  List<String> fandoms = const ['Les Misérables - Victor Hugo'],
  bool complete = false,
}) => fic(
  site: site,
  id: id,
  title: 'Lantern $id',
  authors: ['lamplighter'],
  fandoms: fandoms,
  relationships: [],
  tags: [],
  summary: null,
  complete: complete,
  updatedAt: updated,
);

final Uri _ao3 = siteListing('ao3', 'lantern');
final Uri _ffn = siteListing('ffn', 'lantern');
final Uri _ao3Next = Uri.parse(
  'https://archiveofourown.org/works/search?page=2&work_search[query]=lantern',
);

/// The server's names as a device asks them, where asking for a fandom's
/// page waits while [hold] is set: [reached] once one does.
class _HeldNames implements SiteNamesRepository {
  new(this._server);

  final SiteNamesRepository _server;
  Completer<void>? hold;
  final reached = Completer<void>();

  @override
  Future<FfnFandomFound> ffnFandom(String fandom, List<String> sections) async {
    if (hold case final held?) {
      if (!reached.isCompleted) reached.complete();
      await held.future;
    }
    return await _server.ffnFandom(fandom, sections);
  }

  @override
  Future<void> ffnListed(
    String section,
    List<({String name, Uri address})> fandoms,
  ) => _server.ffnListed(section, fandoms);

  @override
  Future<void> ffnOffered(Uri page, ListChoices choices) =>
      _server.ffnOffered(page, choices);
}

void main() {
  late FakeHoard server;
  late HoardApi api;
  late MemoryStore store;
  late Hoard hoard;
  late FakeLister sites;
  late Discover discover;

  Discover make({
    int pageSize = 20,
    Duration siteWait = Duration.zero,
    bool lister = true,
    SiteNamesRepository? names,
    AppStore? on,
  }) => Discover(
    catalogue: api,
    steering: api,
    savedSearches: api,
    fics: api,
    hoard: hoard,
    lister: lister ? sites : null,
    names: names ?? api,
    store: on ?? store,
    pageSize: pageSize,
    siteWait: siteWait,
  );

  setUp(() async {
    server = FakeHoard();
    store = await stockedPhone(server);
    stockCatalogue(server);
    api = server.client(token: await store.read(StoreKey.token));
    hoard = Hoard(
      fics: api,
      steering: api,
      store: store,
      now: () => server.now,
      onChanged: () => discover.shelvesChanged(),
    );
    sites = FakeLister();
    discover = make();
    await hoard.load();
  });

  List<String> titles() => [
    for (final item in discover.list(_browse).items) item.work.title,
  ];

  PlaceRun run(String place) => discover.list(_browse).runs[place]!;

  // (Browse searches the sites as soon as it is come to, with no words:
  // what is asked after that is the search's own.)
  Future<void> search(String words, {String filters = ''}) async {
    await discover.visit(_browse);
    sites.asked.clear();
    await discover.ask(BrowseQuery(q: words, filters: filters));
  }

  test('one list from every place ticked, newest update first, each fic '
      'once', () async {
    server
      ..observe(_lantern('ao3', '901', '2026-05-01'))
      ..observe(_lantern('ffn', '902', '2026-03-01'));
    sites
      ..put(
        _ao3,
        listingOf([
          _lantern('ao3', '911', '2026-06-01'),
          _lantern('ao3', '901', '2026-05-01'),
        ]),
      )
      ..put(_ffn, listingOf([_lantern('ffn', '921', '2026-04-01')]));

    await search('lantern');

    expect(sites.asked, [_ao3, _ffn]);
    expect(titles(), [
      'Lantern 911',
      'Lantern 901',
      'Lantern 921',
      'Lantern 902',
    ]);
    expect(discover.list(_browse).runs.keys, ['server', 'ao3', 'ffn']);
    for (final place in ['server', 'ao3', 'ffn']) {
      expect(run(place).done, isTrue, reason: place);
    }
    expect(discover.list(_browse).showsMore, isFalse);
    // Where it is on its site comes from its address there, not the page.
    expect(
      discover.list(_browse).items.first.work.url,
      'https://archiveofourown.org/works/911',
    );
    // Not told to the catalogue for being listed: its own next page
    // would start somewhere else.
    final known = await api.search(const BrowseQuery(q: 'lantern'));
    expect(
      {for (final work in known.works) work.title},
      {'Lantern 901', 'Lantern 902'},
    );
  });

  test(
    'a fic of the hoard that a site lists is marked with its shelf',
    () async {
      sites.put(_ao3, listingOf([longWay]));

      await search('lantern');

      final shown = discover.list(_browse).items.single;
      expect(shown.work.title, 'The Long Way Round');
      expect(shown.work.shelf, Shelf.reading);
    },
  );

  test('the list goes only as far down as nothing still to come could be '
      'newer; "Show more" asks only the places it needs', () async {
    discover = make(pageSize: 2);
    await discover.searchOnly({'server', 'ao3'});
    server
      ..observe(_lantern('ao3', '801', '2026-06-05'))
      ..observe(_lantern('ao3', '802', '2026-04-01'))
      ..observe(_lantern('ao3', '803', '2026-02-01'));
    sites
      ..put(
        _ao3,
        listingOf([
          _lantern('ao3', '811', '2026-06-10'),
          _lantern('ao3', '812', '2026-06-09'),
        ], next: _ao3Next),
      )
      ..put(
        _ao3Next,
        listingOf([
          _lantern('ao3', '813', '2026-06-08'),
          _lantern('ao3', '814', '2026-05-01'),
        ]),
      );

    await search('lantern');

    // The catalogue's two may yet be preceded by Archive of Our Own's
    // next page: not shown yet.
    expect(titles(), ['Lantern 811', 'Lantern 812']);
    expect(discover.list(_browse).showsMore, isTrue);

    await discover.showMore();

    // Archive of Our Own was what held the list back; the catalogue had
    // two not shown yet, and was not asked.
    expect(sites.asked, [_ao3, _ao3Next]);
    expect(titles(), [
      'Lantern 811',
      'Lantern 812',
      'Lantern 813',
      'Lantern 801',
      'Lantern 814',
      'Lantern 802',
    ]);
    expect(run('ao3').done, isTrue);
    expect(run('server').done, isFalse);

    await discover.showMore();

    expect(titles().last, 'Lantern 803');
    expect(discover.list(_browse).done, isTrue);
    expect(discover.list(_browse).showsMore, isFalse);
  });

  test('a site that lists nothing says so; one that does not answer is '
      'asked again when the reader says', () async {
    sites.put(_ffn, null);

    await search('lantern');

    expect(run('ao3').listedNothing, isTrue);
    expect(run('ao3').address, _ao3);
    expect(run('ffn').noAnswer, isTrue);
    expect(run('ffn').goesOn, isFalse);
    // What the others found is shown all the same.
    expect(run('server').answered, isTrue);

    sites.put(_ffn, listingOf([_lantern('ffn', '921', '2026-04-01')]));
    await discover.retryPlace('ffn');

    expect(run('ffn').noAnswer, isFalse);
    expect(titles(), contains('Lantern 921'));
  });

  test('a site that says it is being asked too often says so, and is '
      'asked again when the reader says', () async {
    sites.put(_ffn, const TooOften());

    await search('lantern');

    expect(run('ffn').tooOften, isTrue);
    expect(run('ffn').noAnswer, isFalse);
    expect(run('ffn').listedNothing, isFalse);
    expect(run('ffn').answered, isFalse);
    expect(run('ffn').stopped, isTrue);
    expect(run('ffn').goesOn, isFalse);
    // What the others found is shown all the same.
    expect(run('server').answered, isTrue);

    sites.put(_ffn, listingOf([_lantern('ffn', '921', '2026-04-01')]));
    await discover.retryPlace('ffn');

    expect(run('ffn').tooOften, isFalse);
    expect(run('ffn').answered, isTrue);
    expect(titles(), contains('Lantern 921'));
  });

  test('said for a later page of its list, that is not the end of the '
      'list: it stopped short, and goes on from that page when asked '
      'again', () async {
    discover = make(pageSize: 2);
    await discover.searchOnly({'ao3'});
    sites
      ..put(
        _ao3,
        listingOf([
          _lantern('ao3', '811', '2026-06-10'),
          _lantern('ao3', '812', '2026-06-09'),
        ], next: _ao3Next),
      )
      ..put(_ao3Next, const TooOften());
    await search('lantern');
    expect(titles(), ['Lantern 811', 'Lantern 812']);

    await discover.showMore();

    expect(sites.asked, [_ao3, _ao3Next]);
    expect(run('ao3').tooOften, isTrue);
    expect(run('ao3').done, isFalse);
    expect(run('ao3').stopped, isTrue);
    expect(discover.list(_browse).done, isFalse);
    expect(titles(), ['Lantern 811', 'Lantern 812']);

    sites.put(_ao3Next, listingOf([_lantern('ao3', '813', '2026-06-08')]));
    await discover.retryPlace('ao3');

    expect(sites.asked, [_ao3, _ao3Next, _ao3Next]);
    expect(run('ao3').tooOften, isFalse);
    expect(run('ao3').done, isTrue);
    expect(titles(), ['Lantern 811', 'Lantern 812', 'Lantern 813']);
  });

  test('FanFiction.Net, which cannot be asked for them, is kept to the '
      'fandom chosen and to complete fics; Archive of Our Own is asked '
      'for what its search takes', () async {
    sites.put(
      _ffn,
      listingOf([
        _lantern(
          'ffn',
          '931',
          '2026-04-03',
          fandoms: ['Les Misérables'],
          complete: true,
        ),
        _lantern(
          'ffn',
          '932',
          '2026-04-02',
          fandoms: ['Harry Potter'],
          complete: true,
        ),
        _lantern('ffn', '933', '2026-04-01', fandoms: ['Les Misérables']),
      ]),
    );
    await discover.visit(_browse);
    sites.asked.clear();
    final lesMis = discover.fandoms.firstWhere(
      (fandom) => fandom.key == 'les miserables',
    );

    // (A fandom chosen is written by its name.)
    final filters = 'fandom:"${lesMis.fandom}" complete:yes';
    await discover.ask(BrowseQuery(q: 'lantern', filters: filters));

    expect(
      sites.asked.first,
      siteListing('ao3', 'lantern', filters: Filters.parse(filters)),
    );
    expect(sites.asked.last, _ffn);
    expect(titles(), ['Lantern 931']);
  });

  test('the ticks are remembered; one place at least is searched', () async {
    await discover.searchOnly({'ao3'});
    expect(await store.read(StoreKey.searchIn), 'ao3');
    await discover.searchOnly({});
    expect(discover.searchIn, {'ao3'});

    sites.put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]));
    await search('lantern');

    expect(discover.list(_browse).runs.keys, ['ao3']);
    expect(titles(), ['Lantern 911']);

    // Next time the app is opened.
    final again = make();
    await again.visit(_browse);
    expect(again.searchIn, {'ao3'});
  });

  test('with no words, Browse is what every place ticked has had updated '
      'last; where the device cannot read the sites, it is the catalogue '
      'alone', () async {
    final newest = siteListing('ao3', '');
    final justIn = siteListing('ffn', '');
    expect(justIn, Uri.parse('https://www.fanfiction.net/j/0/0/0/'));
    sites
      ..put(newest, listingOf([_lantern('ao3', '911', '2099-06-01')]))
      ..put(justIn, listingOf([_lantern('ffn', '921', '2099-05-01')]));

    await discover.visit(_browse);

    expect(discover.mixed, isTrue);
    expect(sites.asked, [newest, justIn]);
    expect(discover.list(_browse).runs.keys, ['server', 'ao3', 'ffn']);
    expect(titles().take(2), ['Lantern 911', 'Lantern 921']);
    expect(titles().length, greaterThan(2));
    sites.asked.clear();

    discover = make(lister: false);
    await search('lantern');
    expect(discover.searchesSites, isFalse);
    expect(discover.list(_browse).runs, isEmpty);
    expect(sites.asked, isEmpty);
  });

  test('where what reads a page is too old to, the sites are not '
      'searched; once it is updated, they are', () async {
    sites.readable = false;
    await search('lantern');
    expect(discover.searchesSites, isFalse);
    expect(discover.list(_browse).runs, isEmpty);
    expect(sites.asked, isEmpty);

    // Updated from the phone's store meanwhile: the next visit asks.
    sites.readable = true;
    await discover.visit(_browse);
    expect(discover.searchesSites, isTrue);
    await discover.reload(_browse);
    expect(sites.asked, [_ao3, _ffn]);
  });

  test('the sites are asked once the search has stayed as it is', () async {
    discover = make(siteWait: const Duration(milliseconds: 200));
    await discover.visit(_browse);
    sites.asked.clear();

    final asked = discover.ask(const BrowseQuery(q: 'lantern'));
    // By the clock, on purpose: the sites are NOT asked before the search
    // has stayed as it is for 200 ms, which only time can show.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(sites.asked, isEmpty);
    // (The catalogue is not kept waiting.)
    expect(run('server').answered, isTrue);
    await asked;
    expect(sites.asked, [_ao3, _ffn]);
  });

  test('what a site finds for a search since replaced is dropped', () async {
    sites.put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]));
    await discover.visit(_browse);
    final held = sites.hold = Completer<void>();

    final first = discover.ask(const BrowseQuery(q: 'lantern'));
    await Future<void>.delayed(Duration.zero);
    sites.hold = null;
    await discover.ask(const BrowseQuery(q: 'kites'));
    held.complete();
    await first;

    expect(titles(), isNot(contains('Lantern 911')));
    expect(discover.query.q, 'kites');
  });

  test(
    'a fic hoarded from what a site found stays where it is, marked',
    () async {
      sites.put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]));
      await search('lantern');

      final entry = await discover.hoard(
        _browse,
        discover
            .list(_browse)
            .items
            .firstWhere((item) => item.work.title == 'Lantern 911'),
      );

      expect(entry?.status, Shelf.toRead);
      // The catalogue has it now: what the reader does to a fic is done to
      // one it knows.
      final known = await api.search(const BrowseQuery(q: 'lantern'));
      expect(known.inLibrary, 1);
      expect(
        discover
            .list(_browse)
            .items
            .firstWhere((item) => item.work.title == 'Lantern 911')
            .work
            .shelf,
        Shelf.toRead,
      );
    },
  );

  test('in another order, each place is asked for its list in that order, '
      'and the one list is in it too; a place that cannot sort that way '
      'says so and holds nothing back', () async {
    server.observe({..._lantern('ao3', '901', '2026-05-01'), 'likes': 50});
    final liked = listingIn('ao3', 'lantern', order: BrowseOrder.liked);
    expect(
      liked.address!.queryParameters['work_search[sort_column]'],
      'kudos_count',
    );
    sites.put(
      liked.address!,
      listingOf([
        {..._lantern('ao3', '911', '2026-01-01'), 'likes': 900},
        {..._lantern('ao3', '912', '2026-06-01'), 'likes': 10},
      ]),
    );
    await discover.visit(_browse);
    sites.asked.clear();

    await discover.ask(
      const BrowseQuery(q: 'lantern', sort: BrowseOrder.liked),
    );

    // FanFiction.Net's search sorts by date alone: it is not asked.
    expect(sites.asked, [liked.address]);
    expect(run('ffn').why, NotAsked.datesOnly);
    expect(titles(), ['Lantern 911', 'Lantern 901', 'Lantern 912']);
  });

  test('FanFiction.Net, with a fandom chosen and nothing typed, is read from '
      "the fandom's own page in the order chosen: found in the site's own "
      'lists of fandoms, the likeliest first, and remembered', () async {
    final house = Uri.parse(
      'https://www.fanfiction.net/cartoon/Lantern-House/',
    );
    sites
      ..put(
        ffnSection('cartoon'),
        FandomsPage(
          site: 'ffn',
          fandoms: [
            (
              name: 'Example Toon',
              address: Uri.parse(
                'https://www.fanfiction.net/cartoon/Example-Toon/',
              ),
            ),
            (name: 'Lantern House', address: house),
          ],
        ),
      )
      ..put(
        house.replace(query: '&srt=4&r=10'),
        listingOf([
          {
            ..._lantern('ffn', '931', '2026-01-01', fandoms: ['Lantern House']),
            'likes': 70,
          },
          {
            ..._lantern('ffn', '932', '2026-02-01', fandoms: ['Lantern House']),
            'likes': 5,
          },
        ]),
      );
    await discover.searchOnly({'ffn'});
    await discover.visit(_browse);
    sites.asked.clear();

    const query = BrowseQuery(
      filters: 'fandom:"The Lantern House (Cartoon)"',
      sort: BrowseOrder.liked,
    );
    await discover.ask(query);

    // (The Cartoons first: Archive of Our Own's name says it is one.)
    expect(sites.asked, [
      ffnSection('cartoon'),
      house.replace(query: '&srt=4&r=10'),
    ]);
    expect(titles(), ['Lantern 931', 'Lantern 932']);

    // The app opened again: the fandom's page is known.
    discover = make();
    await discover.visit(_browse);
    sites.asked.clear();
    await discover.ask(query);
    expect(sites.asked, [house.replace(query: '&srt=4&r=10')]);

    // On another phone signed in to the server, with nothing of it kept on
    // that phone: known there too, from the server.
    discover = make(on: MemoryStore());
    await discover.searchOnly({'ffn'});
    await discover.visit(_browse);
    sites.asked.clear();
    await discover.ask(query);
    expect(sites.asked, [house.replace(query: '&srt=4&r=10')]);
  });

  group("FanFiction.Net's fandom page, asked for what of the filters its "
      'form takes', () {
    final house = Uri.parse(
      'https://www.fanfiction.net/cartoon/Lantern-House/',
    );
    const offered = ListChoices(
      languages: {'English': '1', 'Español': '2'},
      characters: {'Wren A.': '301', 'Ash B.': '302', 'Eda': '303'},
    );
    final plain = house.replace(query: '&srt=1&r=10');
    final romance = house.replace(query: '&srt=1&g1=2&r=10');
    final narrowed = house.replace(
      query: '&srt=1&g1=2&lan=1&r=10&c1=302&c2=301',
    );
    // Ash and Wren's, as FanFiction.Net names them.
    Map<String, dynamic> paired(String id, String updated) => {
      ..._lantern('ffn', id, updated, fandoms: ['Lantern House']),
      'relationships': ['Ash B./Wren A.'],
      'characters': ['Ash B.', 'Wren A.'],
      'tags': ['Romance'],
      'language': 'English',
    };
    ListingPage listing(List<Map<String, dynamic>> fics) => ListingPage(
      site: 'ffn',
      fics: [for (final fic in fics) Listed(idOf(fic), fic)],
      choices: offered,
    );
    const pairing = BrowseQuery(
      filters:
          'fandom:"The Lantern House (Cartoon)" genre:romance '
          'pairing:"Ash Bell/Wren Alder" language:english',
    );

    setUp(() async {
      sites.put(
        ffnSection('cartoon'),
        FandomsPage(
          site: 'ffn',
          fandoms: [(name: 'Lantern House', address: house)],
        ),
      );
      await discover.searchOnly({'ffn'});
      await discover.visit(_browse);
      sites.asked.clear();
    });

    test("the fandom's own languages and characters, by their codes there, "
        'read from its page the first time and remembered', () async {
      sites
        // Its newest fics: none of them Ash and Wren's.
        ..put(
          plain,
          listing([
            _lantern('ffn', '951', '2026-05-01', fandoms: ['Lantern House']),
          ]),
        )
        ..put(
          narrowed,
          listing([paired('952', '2026-04-01'), paired('953', '2026-03-01')]),
        );

      await discover.ask(pairing);

      expect(sites.asked, [ffnSection('cartoon'), plain, narrowed]);
      expect(titles(), ['Lantern 952', 'Lantern 953']);

      // The app opened again: the fandom's page and its codes are known.
      discover = make();
      await discover.visit(_browse);
      sites.asked.clear();
      await discover.ask(pairing);
      expect(sites.asked, [narrowed]);
      expect(titles(), ['Lantern 952', 'Lantern 953']);
    });

    test('what every fandom’s form takes alike is asked for with nothing '
        'read first; what the page offers is kept from any of its pages, '
        'the next too', () async {
      final second = romance.replace(query: '${romance.query}&p=2');
      sites
        ..put(
          romance,
          ListingPage(
            site: 'ffn',
            fics: [
              Listed(
                idOf(paired('961', '2026-04-01')),
                paired('961', '2026-04-01'),
              ),
            ],
            next: second,
          ),
        )
        ..put(second, listing([paired('962', '2026-03-01')]))
        ..put(narrowed, listing([paired('963', '2026-02-01')]));

      await discover.ask(
        const BrowseQuery(
          filters: 'fandom:"The Lantern House (Cartoon)" genre:romance',
        ),
      );
      expect(sites.asked, [ffnSection('cartoon'), romance]);
      await discover.showMore();
      expect(sites.asked, [ffnSection('cartoon'), romance, second]);
      expect(titles(), ['Lantern 961', 'Lantern 962']);

      // (Its second page offered them: its first did not.)
      sites.asked.clear();
      await discover.ask(pairing);
      expect(sites.asked, [narrowed]);
      expect(titles(), ['Lantern 963']);
    });

    test('a search changed while the server is asked for the fandom’s '
        'page: nothing more is asked for the first', () async {
      final names = _HeldNames(api);
      discover = make(names: names);
      await discover.visit(_browse);
      sites
        ..asked.clear()
        ..put(romance, listing([paired('981', '2026-04-01')]));
      final held = names.hold = Completer<void>();

      final first = discover.ask(pairing);
      await names.reached.future;
      final second = discover.ask(
        const BrowseQuery(
          filters: 'fandom:"The Lantern House (Cartoon)" genre:romance',
        ),
      );
      names.hold = null;
      held.complete();
      await Future.wait([first, second]);

      expect(sites.asked, [ffnSection('cartoon'), romance]);
      expect(titles(), ['Lantern 981']);
    });

    test('a search changed while the fandom’s page is read for its codes: '
        'what it offers is remembered all the same, and nothing more is '
        'asked for the first', () async {
      const romantic = BrowseQuery(
        filters: 'fandom:"The Lantern House (Cartoon)" genre:romance',
      );
      final found = paired('991', '2026-04-01');
      sites
        ..put(plain, listing([]))
        // (A page of it that offers none.)
        ..put(
          romance,
          ListingPage(site: 'ffn', fics: [Listed(idOf(found), found)]),
        )
        ..put(narrowed, listing([paired('992', '2026-03-01')]));
      // (Its page known already: looked for in an order it cannot be asked
      // in.)
      await discover.ask(
        BrowseQuery(filters: pairing.filters, sort: BrowseOrder.read),
      );
      sites.asked.clear();
      final held = sites.hold = Completer<void>();

      final first = discover.ask(pairing);
      await Future<void>.delayed(Duration.zero);
      expect(sites.asked, [plain]);
      sites.hold = null;
      await discover.ask(romantic);
      held.complete();
      await first;

      expect(sites.asked, [plain, romance]);
      expect(titles(), ['Lantern 991']);

      await discover.ask(pairing);
      expect(sites.asked, [plain, romance, narrowed]);
      expect(titles(), ['Lantern 992']);
    });

    test('in an order the fandom’s page cannot be asked in, it is not read '
        'for its codes either', () async {
      await discover.ask(
        BrowseQuery(filters: pairing.filters, sort: BrowseOrder.read),
      );

      expect(sites.asked, [ffnSection('cartoon')]);
      expect(run('ffn').why, NotAsked.never);
      expect(run('ffn').done, isTrue);
    });

    test('the fandom’s page not answering, or FanFiction.Net saying it is '
        'asked too often, while the page is read for its codes: said so, and '
        'read again when the reader says; a page that is no list: asked '
        'without them', () async {
      sites.put(plain, null);

      await discover.ask(pairing);

      expect(sites.asked, [ffnSection('cartoon'), plain]);
      expect(run('ffn').noAnswer, isTrue);
      expect(run('ffn').tooOften, isFalse);
      expect(run('ffn').stopped, isTrue);
      expect(titles(), isEmpty);

      sites
        ..asked.clear()
        ..put(plain, const TooOften());
      await discover.retryPlace('ffn');

      expect(sites.asked, [plain]);
      expect(run('ffn').tooOften, isTrue);
      expect(run('ffn').noAnswer, isFalse);
      expect(run('ffn').stopped, isTrue);
      expect(titles(), isEmpty);

      // Not a list of fics this time (the site asking something first):
      // asked for what every fandom's form takes alike, the app keeping
      // to the rest.
      sites
        ..asked.clear()
        ..put(plain, const OtherPage())
        ..put(
          romance,
          listing([
            paired('971', '2026-04-01'),
            {
              ...paired('972', '2026-03-01'),
              'relationships': ['Ash B./Eda'],
            },
          ]),
        );
      await discover.retryPlace('ffn');
      expect(sites.asked, [plain, romance]);
      expect(run('ffn').tooOften, isFalse);
      expect(titles(), ['Lantern 971']);
    });
  });

  test('FanFiction.Net saying it is asked too often while a fandom’s own '
      'page is looked for: said so, not as no answer, and nothing is '
      'remembered of the fandom', () async {
    final house = Uri.parse(
      'https://www.fanfiction.net/cartoon/Lantern-House/',
    );
    sites.put(ffnSection('cartoon'), const TooOften());
    await discover.searchOnly({'ffn'});
    await discover.visit(_browse);
    sites.asked.clear();
    const query = BrowseQuery(
      filters: 'fandom:"The Lantern House (Cartoon)"',
      sort: BrowseOrder.liked,
    );

    await discover.ask(query);

    expect(sites.asked, [ffnSection('cartoon')]);
    expect(run('ffn').tooOften, isTrue);
    expect(run('ffn').noAnswer, isFalse);
    expect(run('ffn').stopped, isTrue);

    // Asked again when the reader says: its list of fandoms is read now.
    sites
      ..put(
        ffnSection('cartoon'),
        FandomsPage(
          site: 'ffn',
          fandoms: [(name: 'Lantern House', address: house)],
        ),
      )
      ..put(
        house.replace(query: '&srt=4&r=10'),
        listingOf([
          _lantern('ffn', '931', '2026-01-01', fandoms: ['Lantern House']),
        ]),
      );
    await discover.retryPlace('ffn');

    expect(run('ffn').tooOften, isFalse);
    expect(titles(), ['Lantern 931']);
  });

  test('a fandom FanFiction.Net has no list for: sorted by its counts, it '
      'says so; by newest update, its fics just updated are read', () async {
    for (final section in ffnSections('Nowhere')) {
      sites.put(ffnSection(section), otherFandoms(section));
    }
    await discover.searchOnly({'ffn'});
    await discover.visit(_browse);
    sites.asked.clear();

    await discover.ask(
      const BrowseQuery(filters: 'fandom:Nowhere', sort: BrowseOrder.liked),
    );
    expect(run('ffn').why, NotAsked.noSuchFandom);
    expect(sites.asked, hasLength(9));

    sites.asked.clear();
    await discover.ask(const BrowseQuery(filters: 'fandom:Nowhere'));
    // (Looked for once: what was not found is remembered too.)
    expect(sites.asked, [Uri.parse('https://www.fanfiction.net/j/0/0/0/')]);
    expect(run('ffn').why, isNull);

    // And with no fandom at all, a count's order is a fandom's alone there.
    await discover.ask(const BrowseQuery(sort: BrowseOrder.followed));
    expect(run('ffn').why, NotAsked.fandomFirst);
  });

  test('the places that cannot be asked for an order', () {
    expect(
      listingIn('ffn', '', order: BrowseOrder.longest).why,
      NotAsked.never,
    );
    expect(
      listingIn('sb', 'x', order: BrowseOrder.liked).address!.queryParameters,
      {'order': 'first_post_reaction_score', 'direction': 'desc'},
    );
    expect(
      listingIn(
        'ao3',
        '',
        order: BrowseOrder.shortest,
      ).address!.queryParameters['work_search[sort_direction]'],
      'asc',
    );
    expect(
      listingIn(
        'ffn',
        'kites',
        order: BrowseOrder.published,
      ).address!.queryParameters['sort'],
      'datesubmit',
    );
  });
}
