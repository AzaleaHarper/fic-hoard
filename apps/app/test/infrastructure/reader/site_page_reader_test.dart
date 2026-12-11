// What a fic site's page says of itself, and how much of it is believed:
// the page's own scripts can make it say anything.

import 'dart:convert';

import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/reader/site_page_reader.dart';
import 'package:flutter_test/flutter_test.dart';

final Uri _chapter = Uri.parse(
  'https://archiveofourown.org/works/1234567/chapters/40',
);
final Uri _search = Uri.parse(
  'https://archiveofourown.org/works/search?q=rain',
);

Map<String, dynamic> _work({String site = 'ao3', Object? id = '1234567'}) => {
  'site': site,
  'siteWorkId': id,
  'title': 'The Long Way Round',
  'chaptersPosted': 7,
};

SitePage? _read(Map<String, dynamic> said, {Uri? at}) =>
    sitePageFrom(jsonEncode(said), address: at ?? _chapter);

Map<String, dynamic> _story({
  Map<String, dynamic>? work,
  Object? here = 4,
  Object? whole = false,
  Object? end = false,
  Object? at = 0.25,
}) => {
  'kind': 'story',
  'site': 'ao3',
  'work': work ?? _work(),
  'here': here,
  'whole': whole,
  'end': end,
  'at': at,
};

void main() {
  group('a chapter’s page', () {
    test('is the fic its address says, at the chapter and the place the '
        'page says', () {
      final page = _read(_story()) as StoryPage?;

      expect(page?.fic, const WorkId(site: 'ao3', siteWorkId: '1234567'));
      expect(page?.here, 4);
      expect(page?.whole, isFalse);
      expect(page?.atEnd, isFalse);
      expect(page?.through, 0.25);
      expect(page?.meta['title'], 'The Long Way Round');
      expect(page?.posted, 7);
    });

    test('says when its end is on screen, and when it is a whole fic', () {
      final page = _read(_story(end: true, whole: true, here: 7))! as StoryPage;

      expect(page.atEnd, isTrue);
      expect(page.whole, isTrue);
      expect(page.here, 7);
    });

    test('has no place when the page cannot tell one', () {
      for (final at in [-1, 1.5, 'half', null, double.nan.toString()]) {
        final page = _read(_story(at: at))! as StoryPage;

        expect(page.through, isNull, reason: '$at');
        expect(page.fic, isNotNull);
      }
      expect((_read(_story(at: 1))! as StoryPage).through, 1);
      expect((_read(_story(at: 0))! as StoryPage).through, 0);
    });

    test('that claims another fic, another site or no chapter is a story '
        'of no fic: nothing will be kept about it', () {
      for (final said in [
        _story(work: _work(id: '777')),
        _story(work: _work(site: 'ffn')),
        _story(work: _work(id: 1234567)),
        _story(here: 0),
        _story(here: 100001),
        _story(here: '4'),
        _story(here: 4.5),
        {'kind': 'story', 'work': 'The Long Way Round', 'here': 4},
        {'kind': 'story'},
      ]) {
        final page = _read(said)! as StoryPage;

        expect(page.fic, isNull, reason: '$said');
        expect(page.meta, isEmpty);
        expect(page.atEnd, isFalse);
        expect(page.through, isNull);
      }
    });

    test('at an address that names no fic is a story of no fic', () {
      final page = _read(
        _story(),
        at: Uri.parse('https://archiveofourown.org/chapters/40'),
      );

      expect((page! as StoryPage).fic, isNull);
    });

    test('on the other site is told by its own address', () {
      final page = _read(
        _story(
          work: _work(site: 'ffn', id: '555'),
          here: 2,
        ),
        at: Uri.parse('https://www.fanfiction.net/s/555/2/Paper-Boats'),
      );

      expect(
        (page! as StoryPage).fic,
        const WorkId(site: 'ffn', siteWorkId: '555'),
      );
    });
  });

  group('a list of fics', () {
    Map<String, dynamic> listing({
      List<Object?>? works,
      Object? wanted = const <String>[],
      Object? next,
    }) => {
      'kind': 'listing',
      'site': 'ao3',
      'works': works ?? [_work(), _work(id: '2')],
      'wanted': wanted,
      'next': next,
    };

    test('is the fics on it, with what the page says of each', () {
      final page = _read(listing(), at: _search)! as ListingPage;

      expect(page.site, 'ao3');
      expect(page.fics.map((listed) => listed.fic.siteWorkId), [
        '1234567',
        '2',
      ]);
      expect(page.fics.first.meta['chaptersPosted'], 7);
      expect(page.wanted, isEmpty);
      expect(page.next, isNull);
    });

    test('keeps only fics of its own site, each once, with ids that are '
        'ids', () {
      final page =
          _read(
                listing(
                  works: [
                    _work(),
                    _work(),
                    _work(site: 'ffn', id: '9'),
                    _work(id: '12a'),
                    _work(id: '1234567890123'),
                    _work(id: 5),
                    'a fic',
                    null,
                    _work(id: '3'),
                  ],
                ),
                at: _search,
              )!
              as ListingPage;

      expect(page.fics.map((listed) => listed.fic.siteWorkId), [
        '1234567',
        '3',
      ]);
      expect(page.fics.every((listed) => listed.fic.site == 'ao3'), isTrue);
    });

    test('is no longer than 500 fics', () {
      final page =
          _read(
                listing(
                  works: [for (var at = 1; at <= 620; at++) _work(id: '$at')],
                ),
                at: _search,
              )!
              as ListingPage;

      expect(page.fics, hasLength(mostListed));
      expect(page.fics.last.fic.siteWorkId, '500');
    });

    test('says which “+ Hoard” were pressed: fics that are on it', () {
      final page =
          _read(listing(wanted: ['2', '999', 7, '2']), at: _search)!
              as ListingPage;

      expect(page.wanted, ['2', '2']);
      expect(
        (_read(listing(wanted: 'all of them'), at: _search)! as ListingPage)
            .wanted,
        isEmpty,
      );
    });

    test('has a next page only on its own site', () {
      ListingPage read(Object? next) =>
          _read(listing(next: next), at: _search)! as ListingPage;

      expect(
        read('https://archiveofourown.org/works/search?page=2&q=rain').next,
        Uri.parse('https://archiveofourown.org/works/search?page=2&q=rain'),
      );
      for (final elsewhere in [
        'https://example.org/works/search?page=2',
        'https://www.fanfiction.net/book/',
        'http://archiveofourown.org/works/search?page=2',
        'javascript:alert(1)',
        '/works/search?page=2',
        7,
      ]) {
        expect(read(elsewhere).next, isNull, reason: '$elsewhere');
      }
    });

    test('goes on by itself only where its address is that of a list a '
        'reader keeps on the site, whatever the page says of itself', () {
      final history = Uri.parse(
        'https://archiveofourown.org/users/wren/readings',
      );
      const second = 'https://archiveofourown.org/users/wren/readings?page=2';
      ListingPage read(Map<String, dynamic> said, Uri at) =>
          _read(said, at: at)! as ListingPage;

      expect(read(listing(next: second), history).onward, Uri.parse(second));
      expect(read(listing(next: second), history).next, Uri.parse(second));
      // Its last page.
      expect(read(listing(), history).onward, isNull);
      // A search has a next page, for its reader to go to.
      const more = 'https://archiveofourown.org/works/search?page=2&q=rain';
      expect(read(listing(next: more), _search).onward, isNull);
      expect(read(listing(next: more), _search).next, Uri.parse(more));
      // A page that says it is such a list, and is not.
      for (final lie in [
        {'onward': more},
        {'onward': second},
        {'theirs': true},
        {'readersList': true},
      ]) {
        final said = {...listing(next: more), ...lie};
        expect(read(said, _search).onward, isNull, reason: '$lie');
      }
      expect(read(listing(next: second), _search).onward, isNull);
      // A reader's list whose page names a next page off the list.
      expect(read(listing(next: more), history).onward, isNull);
    });

    test('ends here where its page says so and names no next page; one '
        'with no fic on it is a list all the same', () {
      final history = Uri.parse(
        'https://archiveofourown.org/users/wren/readings?page=3',
      );
      ListingPage read(Map<String, dynamic> said) =>
          _read(said, at: history)! as ListingPage;

      expect(read({...listing(), 'end': true}).ended, isTrue);
      // A page that does not say so: a list one page long, with no way on
      // drawn at all.
      expect(read(listing()).ended, isFalse);
      expect(read({...listing(), 'end': false}).ended, isFalse);
      // Nothing but a plain yes is one.
      for (final said in <Object?>['true', 1, 'yes', <String>[], null]) {
        expect(
          read({...listing(), 'end': said}).ended,
          isFalse,
          reason: '$said',
        );
      }
      // A page that names a next page has not ended, whatever else it says.
      const fourth = 'https://archiveofourown.org/users/wren/readings?page=4';
      final both = read({...listing(next: fourth), 'end': true});
      expect(both.ended, isFalse);
      expect(both.onward, Uri.parse(fourth));

      // No fic on it (bookmarks of series only, say): its last page, and
      // one before it.
      final last = read({...listing(works: []), 'end': true});
      expect(last.fics, isEmpty);
      expect(last.onward, isNull);
      expect(last.ended, isTrue);
      final before = read({...listing(works: [], next: fourth), 'end': false});
      expect(before.fics, isEmpty);
      expect(before.onward, Uri.parse(fourth));
      expect(before.ended, isFalse);
    });

    test('says what its own form narrows it by, each choice a name with a '
        'code: what is not is left out', () {
      final page =
          _read({
                ...listing(),
                'choices': {
                  'languages': [
                    {'name': 'English', 'code': '1'},
                    {'name': 'Español', 'code': '2'},
                  ],
                  'characters': [
                    {'name': 'Luz N.', 'code': '176858'},
                    {'name': 'Amity B.', 'code': '176860'},
                    {'name': 'No code', 'code': ''},
                    {'name': 'Zero', 'code': '0'},
                    {'name': 'Words', 'code': '12a'},
                    {'name': 'Too long a code', 'code': '1234567890123'},
                    {'name': '', 'code': '5'},
                    {'name': 'x' * 101, 'code': '6'},
                    {'name': 'y' * 100, 'code': '8'},
                    {'name': 'Code a number', 'code': 7},
                    'Eda',
                    null,
                  ],
                },
              }, at: _search)!
              as ListingPage;

      expect(page.choices.languages, {'English': '1', 'Español': '2'});
      expect(page.choices.characters, {
        'Luz N.': '176858',
        'Amity B.': '176860',
        'y' * 100: '8',
      });
      // Five thousand of each at most: the first.
      final many =
          _read({
                ...listing(),
                'choices': {
                  'characters': [
                    for (var at = 1; at <= 5001; at++)
                      {'name': 'Someone $at', 'code': '$at'},
                  ],
                },
              }, at: _search)!
              as ListingPage;
      expect(many.choices.characters, hasLength(5000));
      expect(many.choices.characters.keys.last, 'Someone 5000');
      // What a page's form offers is kept on the device as it was said.
      expect(
        ListChoices.fromJson(jsonDecode(jsonEncode(page.choices.toJson())))
            .characters,
        page.choices.characters,
      );

      // A page without a form, or with one that is not a form, offers none.
      for (final none in [
        null,
        'a form',
        <Object?>[],
        {'languages': 'English'},
      ]) {
        final read = _read({...listing(), 'choices': none}, at: _search)!;
        expect((read as ListingPage).choices.isEmpty, isTrue, reason: '$none');
      }
      expect(
        (_read(listing(), at: _search)! as ListingPage).choices.isEmpty,
        isTrue,
      );
    });
  });

  group('a list of fandoms', () {
    final section = Uri.parse('https://www.fanfiction.net/cartoon/');
    Map<String, dynamic> listed(String name, String url) => {
      'name': name,
      'url': url,
    };
    FandomsPage fandoms(List<Object?> said, {Uri? at}) =>
        _read({
              'kind': 'fandoms',
              'site': 'ffn',
              'fandoms': said,
            }, at: at ?? section)!
            as FandomsPage;

    test('is each fandom by its name, with where its fics are listed', () {
      final page = fandoms([
        listed(
          'Lantern House',
          'https://www.fanfiction.net/cartoon/Lantern-House/',
        ),
        listed(
          'Example Toon',
          'https://www.fanfiction.net/cartoon/Example-Toon/',
        ),
      ]);

      expect(page.site, 'ffn');
      expect(page.fandoms, [
        (
          name: 'Lantern House',
          address: Uri.parse(
            'https://www.fanfiction.net/cartoon/Lantern-House/',
          ),
        ),
        (
          name: 'Example Toon',
          address: Uri.parse(
            'https://www.fanfiction.net/cartoon/Example-Toon/',
          ),
        ),
      ]);
    });

    test('keeps a fandom of the same site on any of the site’s hosts: the '
        'page script gives each one’s on www.fanfiction.net', () {
      final page = fandoms([
        listed(
          'Lantern House',
          'https://www.fanfiction.net/cartoon/Lantern-House/',
        ),
        listed(
          'Example Toon',
          'https://m.fanfiction.net/cartoon/Example-Toon/',
        ),
      ], at: Uri.parse('https://m.fanfiction.net/cartoon/'));

      expect(page.fandoms.map((fandom) => fandom.name), [
        'Lantern House',
        'Example Toon',
      ]);
    });

    test('keeps only a list of fics on its own site, at a fandom’s own '
        'address of up to 2000 characters, under a name of 1 to 300', () {
      // (An address of 2000 characters in all, and of 2001.)
      final at2000 = 'https://www.fanfiction.net/cartoon/${'b' * 1964}/';
      final page = fandoms([
        listed('Kept', 'https://www.fanfiction.net/cartoon/Kept/'),
        listed('', 'https://www.fanfiction.net/cartoon/Nameless/'),
        listed('a' * 300, 'https://www.fanfiction.net/cartoon/Long/'),
        listed('a' * 301, 'https://www.fanfiction.net/cartoon/Longer/'),
        listed('Far', at2000),
        listed('Too far', '${at2000.substring(0, 1999)}c/'),
        listed('Elsewhere', 'https://elsewhere.example/cartoon/Elsewhere/'),
        listed('Archive', 'https://archiveofourown.org/tags/Lantern/works'),
        listed('Plain', 'http://www.fanfiction.net/cartoon/Plain/'),
        listed('Port', 'https://www.fanfiction.net:8443/cartoon/Port/'),
        listed('User', 'https://someone@www.fanfiction.net/cartoon/User/'),
        listed('Deeper', 'https://www.fanfiction.net/cartoon/Kept/more/'),
        listed('Shallow', 'https://www.fanfiction.net/cartoon/'),
        listed('No address', 'not an address at all ::'),
        {'name': 'No address'},
        {'name': 7, 'url': 'https://www.fanfiction.net/cartoon/Seven/'},
        {'name': 'Seven', 'url': 7},
        'Not one',
        null,
      ]);

      expect(page.fandoms.map((fandom) => fandom.name), [
        'Kept',
        'a' * 300,
        'Far',
      ]);
    });

    test(
      'is no longer than 50,000 fandoms; a list that is not one is none',
      () {
        final many = fandoms([
          for (var n = 0; n <= mostFandoms; n++)
            listed('F$n', 'https://www.fanfiction.net/book/F$n/'),
        ]);
        expect(many.fandoms, hasLength(mostFandoms));
        expect(many.fandoms.last.name, 'F${mostFandoms - 1}');

        for (final said in [null, 'fandoms', <String, Object?>{}]) {
          final page =
              _read({'kind': 'fandoms', 'fandoms': said}, at: section)!
                  as FandomsPage;
          expect(page.fandoms, isEmpty, reason: '$said');
        }
      },
    );
  });

  group('any other page', () {
    test('says whether a fic was meant, and where a chapter list leads', () {
      final plain = _read({'kind': 'other', 'fic': false, 'forward': null});
      expect((plain! as OtherPage).ofFic, isFalse);
      expect((plain as OtherPage).forward, isNull);

      final asked = _read({
        'kind': 'other',
        'fic': true,
        'forward': 'https://archiveofourown.org/works/1234567/chapters/40',
      });
      expect((asked! as OtherPage).ofFic, isTrue);
      expect((asked as OtherPage).forward, _chapter);
    });

    test('takes a forward that is no address as none', () {
      for (final forward in [7, 'x' * 3000, true]) {
        final page = _read({'kind': 'other', 'fic': 'yes', 'forward': forward});

        expect((page! as OtherPage).forward, isNull);
        expect((page as OtherPage).ofFic, isFalse);
      }
    });
  });

  test('nothing is made of no answer, of what is not an answer, or of a '
      'page that is not a fic site’s', () {
    for (final answer in [
      '',
      'null',
      '[]',
      '"story"',
      '{"kind":"story"',
      '{"kind":"novel"}',
      '{}',
      '7',
    ]) {
      expect(sitePageFrom(answer, address: _chapter), isNull, reason: answer);
    }
    for (final elsewhere in [
      'https://example.org/works/1234567',
      'http://archiveofourown.org/works/1234567',
      'https://archiveofourown.org.example.org/works/1234567',
      'about:blank',
    ]) {
      expect(
        sitePageFrom(jsonEncode(_story()), address: Uri.parse(elsewhere)),
        isNull,
        reason: elsewhere,
      );
    }
  });

  test('an answer too long to be one is not read', () {
    final long = jsonEncode({
      'kind': 'other',
      'fic': true,
      'padding': 'x' * (4 * 1024 * 1024),
    });

    expect(sitePageFrom(long, address: _chapter), isNull);
  });
}
