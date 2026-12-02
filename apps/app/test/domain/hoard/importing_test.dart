import 'dart:convert';

import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/hoard/importing.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _links(FoundWorks found) => [
  for (final item in found.works) (item.work as WorkUrl).url,
];

void main() {
  test('links are found whatever they stand in, each once, in their order', () {
    final found = worksIn('''
Reading list
1. https://archiveofourown.org/works/1 (so good)
"https://www.fanfiction.net/s/22/1/A-Title",dropped,3
<a href="https://archiveofourown.org/works/333/chapters/4">Third</a>
[again](https://archiveofourown.org/works/1) {"url":"http://example.org/x"}
''');

    expect(found.export, isFalse);
    expect(found.over, 0);
    expect(_links(found), [
      'https://archiveofourown.org/works/1',
      'https://www.fanfiction.net/s/22/1/A-Title',
      'https://archiveofourown.org/works/333/chapters/4',
      'http://example.org/x',
    ]);
  });

  test('text without a link has no fics in it', () {
    expect(worksIn('nothing here, not even www.example.org').works, isEmpty);
    expect(worksIn('').works, isEmpty);
    expect(worksIn('{"library": []}').works, isEmpty);
  });

  test('only so many links are looked at, and the rest are counted', () {
    final found = worksIn(
      [
        for (var i = 0; i < importMost + 7; i++)
          'https://archiveofourown.org/works/$i',
      ].join('\n'),
    );

    expect(found.works, hasLength(importMost));
    expect(found.over, 7);
  });

  test('a Fic Hoard export brings what was kept about each fic', () {
    final found = worksIn(
      jsonEncode({
        'exportedAt': '2026-06-15T10:00:00.000Z',
        'library': [
          {
            'work': {
              'site': 'ao3',
              'siteWorkId': '31',
              'url': 'https://archiveofourown.org/works/31',
              'meta': {'site': 'ao3', 'siteWorkId': '31', 'title': 'Old Roads'},
            },
            'status': 'dropped',
            'lastChapter': 6,
            'rating': 2,
            'note': 'Lost the thread.',
          },
          {
            'work': {'site': 'ffn', 'siteWorkId': '555'},
            'status': 'to_read',
            'lastChapter': 0,
            'rating': null,
            'note': null,
          },
        ],
      }),
    );

    expect(found.export, isTrue);
    expect(found.works, [
      const ImportWork(
        work: WorkId(site: 'ao3', siteWorkId: '31'),
        status: Shelf.dropped,
        chapter: 6,
        rating: 2,
        note: 'Lost the thread.',
        meta: {'site': 'ao3', 'siteWorkId': '31', 'title': 'Old Roads'},
      ),
      const ImportWork(
        work: WorkId(site: 'ffn', siteWorkId: '555'),
        status: Shelf.toRead,
      ),
    ]);
  });

  test('JSON that is not such an export is searched for links', () {
    final backup = jsonEncode({
      'library': [
        {'title': 'A', 'link': 'https://archiveofourown.org/works/9'},
      ],
    });

    final found = worksIn(backup);

    expect(found.export, isFalse);
    expect(_links(found), ['https://archiveofourown.org/works/9']);
  });

  test('a list goes to the server in pieces it accepts', () {
    final list = worksIn(
      [for (var i = 0; i < 1201; i++) 'https://archiveofourown.org/works/$i']
          .join(' '),
    );
    final export = FoundWorks(
      works: [
        for (var i = 0; i < 60; i++)
          ImportWork(
            work: WorkId(site: 'ao3', siteWorkId: '$i'),
          ),
      ],
      export: true,
    );

    expect(list.parts.map((part) => part.length), [500, 500, 201]);
    expect(export.parts.map((part) => part.length), [25, 25, 10]);
    expect(list.parts.expand((part) => part), list.works);
    expect(const FoundWorks(works: []).parts, isEmpty);
  });
}
