// What is counted out of the reading log, and what is said to be missing.

import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/reading_log.dart';
import 'package:fic_hoard/domain/hoard/reading_numbers.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

const _long = '1';
const _short = '2';

Entry _entry(
  String id, {
  Shelf status = Shelf.reading,
  String added = '2026-01-05T10:00:00.000Z',
  String? finished,
  int? words = 1000,
  List<String> fandoms = const [],
  List<String> pairings = const [],
  List<String> tags = const [],
}) => Entry(
  work: Work(
    site: 'ao3',
    siteWorkId: id,
    url: '',
    readUrl: '',
    title: 'Fic $id',
    complete: true,
    words: words,
    meta: {'fandoms': fandoms, 'relationships': pairings, 'tags': tags},
  ),
  status: status,
  lastChapter: 0,
  unreadChapters: 0,
  newChapters: 0,
  newlyComplete: false,
  addedAt: added,
  finishedAt: finished,
);

Move _move(String id, String at, int from, int to, {String client = 'app'}) =>
    Move(
      site: 'ao3',
      siteWorkId: id,
      at: at,
      fromChapter: from,
      toChapter: to,
      client: client,
    );

ReadingNumbers _count(
  List<Entry> hoard,
  List<Move> moves, {
  String since = '2026-01-02T00:00:00.000Z',
  Duration ahead = Duration.zero,
}) => ReadingNumbers(
  hoard,
  ReadingLog(since: since, moves: moves),
  now: DateTime.utc(2026, 6, 15),
  local: (at) => at.toUtc().add(ahead),
);

/// Each month as "2026-06: finished, words, chapters".
List<String> _months(ReadingNumbers numbers) => [
  for (final ReadingMonth(:first, :last, :count) in numbers.months)
    [
      '${first.year}-${first.month}',
      if (last != first) ' to ${last.year}-${last.month}',
      ': ${count.finished}, ${count.words}, ${count.chapters}',
    ].join(),
];

List<String> _named(List<ReadingOf> found) => [
  for (final each in found)
    '${each.name}: ${each.count.finished}, ${each.count.chapters}',
];

void main() {
  test('nothing written down is nothing', () {
    final numbers = _count([_entry(_long)], []);

    expect(numbers.isEmpty, isTrue);
    expect(numbers.longest, isNull);
    expect(numbers.fandoms, isEmpty);
  });

  test('chapters are counted in the month they were read, fics and their '
      'words in the month they were finished; months without are one', () {
    final numbers = _count(
      [
        _entry(
          _long,
          status: Shelf.finished,
          finished: '2026-06-02T10:00:00.000Z',
          words: 9000,
        ),
        _entry(_short),
      ],
      [
        _move(_long, '2026-02-10T10:00:00.000Z', 0, 3),
        _move(_short, '2026-02-11T10:00:00.000Z', 0, 1),
        _move(_long, '2026-06-02T10:00:00.000Z', 3, 5),
      ],
    );

    expect(_months(numbers), [
      '2026-6: 1, 9000, 2',
      '2026-3 to 2026-5: 0, 0, 0',
      '2026-2: 0, 0, 4',
      '2026-1: 0, 0, 0',
    ]);
    expect(numbers.all.finished, 1);
    expect(numbers.all.chapters, 6);
    expect(numbers.all.words, 9000);
    expect(numbers.longest!.work.siteWorkId, _long);
  });

  test("a month is the reader's own, not the server's", () {
    final numbers = _count(
      [_entry(_long)],
      [_move(_long, '2026-05-31T23:30:00.000Z', 0, 1)],
      since: '2026-05-31T23:00:00.000Z',
      ahead: const Duration(hours: 1),
    );

    expect(_months(numbers), ['2026-6: 0, 0, 1']);
  });

  group('a step back', () {
    test('soon after takes back what was marked read', () {
      final numbers = _count(
        [_entry(_long)],
        [
          _move(_long, '2026-06-02T10:00:00.000Z', 0, 30),
          _move(_long, '2026-06-02T10:00:20.000Z', 30, 29),
          _move(_long, '2026-06-02T10:00:40.000Z', 29, 28),
          _move(_long, '2026-06-03T10:00:00.000Z', 28, 29),
          _move(_long, '2026-06-03T10:01:00.000Z', 29, 28),
        ],
      );

      expect(numbers.all.chapters, 28);
    });

    test('later is the reader reading it again: both are counted', () {
      final numbers = _count(
        [_entry(_long)],
        [
          _move(_long, '2026-05-02T10:00:00.000Z', 0, 5),
          _move(_long, '2026-06-02T10:00:00.000Z', 5, 0),
          _move(_long, '2026-06-02T10:30:00.000Z', 0, 2),
        ],
      );

      expect(numbers.all.chapters, 7);
    });

    test("in one fic leaves another's chapters alone", () {
      final numbers = _count(
        [_entry(_long), _entry(_short)],
        [
          _move(_long, '2026-06-02T10:00:00.000Z', 0, 5),
          _move(_short, '2026-06-02T10:01:00.000Z', 0, 5),
          _move(_long, '2026-06-02T10:02:00.000Z', 5, 4),
        ],
      );

      expect(numbers.all.chapters, 9);
    });
  });

  group('a fic that arrived finished', () {
    test('has no month, and is in the total', () {
      const at = '2026-06-02T10:00:00.000Z';
      final numbers = _count(
        [
          _entry(_long, status: Shelf.finished, added: at, finished: at),
          _entry(_short, status: Shelf.finished, added: at, finished: at),
        ],
        [_move(_short, at, 0, 4, client: 'import')],
      );

      expect(numbers.all.finished, 2);
      expect(numbers.undated.finished, 2);
      expect(numbers.undated.words, 2000);
      expect(numbers.all.chapters, 0);
      expect(numbers.importedChapters, 4);
      expect(_months(numbers), ['2026-1 to 2026-6: 0, 0, 0']);
    });

    test('by being read to its end here has one', () {
      const at = '2026-06-02T10:00:00.000Z';
      final numbers = _count(
        [_entry(_long, status: Shelf.finished, added: at, finished: at)],
        [_move(_long, at, 0, 1)],
      );

      expect(numbers.undated.finished, 0);
      expect(_months(numbers).first, '2026-6: 1, 1000, 1');
    });
  });

  test('a length nobody knows is said to be missing', () {
    final numbers = _count([
      _entry(
        _long,
        status: Shelf.finished,
        finished: '2026-06-02T10:00:00.000Z',
        words: null,
      ),
    ], []);

    expect(numbers.unmeasured, 1);
    expect(numbers.all.words, 0);
    expect(numbers.longest, isNull);
  });

  group('by name', () {
    test('one fandom under the names two sites have for it is one, and a '
        'fic counts once under each it has; the most finished first', () {
      const at = '2026-06-02T10:00:00.000Z';
      final numbers = _count(
        [
          _entry(
            _long,
            status: Shelf.finished,
            finished: at,
            fandoms: ['Avatar: The Last Airbender (Cartoon)', 'Overlord'],
          ),
          _entry(
            _short,
            added: '2026-02-05T10:00:00.000Z',
            fandoms: ['Avatar: The Last Airbender', 'Avatar: Last Airbender'],
          ),
          _entry('3', fandoms: ['Never opened']),
        ],
        [_move(_long, at, 0, 2), _move(_short, at, 0, 7)],
      );

      expect(_named(numbers.fandoms), [
        'Avatar: The Last Airbender: 1, 9',
        'Overlord: 1, 2',
      ]);
    });

    test('one with a fic finished is before one with more chapters read', () {
      const at = '2026-06-02T10:00:00.000Z';
      final numbers = _count(
        [
          _entry(_long, fandoms: ['Overlord']),
          _entry(
            _short,
            status: Shelf.finished,
            finished: at,
            fandoms: ['The Owl House'],
          ),
        ],
        [_move(_long, at, 0, 40), _move(_short, at, 0, 1)],
      );

      expect(_named(numbers.fandoms), [
        'The Owl House: 1, 1',
        'Overlord: 0, 40',
      ]);
    });

    test('a pairing is one in any order, and two people who share a first '
        'name and an initial are two', () {
      const at = '2026-06-02T10:00:00.000Z';
      final numbers = _count(
        [
          _entry(_long, pairings: ['John Watson/Mary Watson']),
          _entry(_short, pairings: ['Mary Watson/John Watson']),
          _entry('3', pairings: ['John Winchester/Mary Winchester']),
        ],
        [_move(_long, at, 0, 1), _move(_short, at, 0, 1), _move('3', at, 0, 1)],
      );

      expect(numbers.pairings.map((each) => each.count.chapters), [2, 1]);
    });
  });
}
