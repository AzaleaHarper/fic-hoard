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
