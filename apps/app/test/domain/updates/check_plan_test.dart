import 'dart:convert';

import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/updates/check_memory.dart';
import 'package:fic_hoard/domain/updates/check_plan.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 6, 15, 12);

Entry _entry(
  String id, {
  Shelf shelf = Shelf.reading,
  bool complete = false,
  Duration? heard = const Duration(days: 1),
  Duration updated = const Duration(days: 10),
  int posted = 5,
  int fresh = 0,
  bool newlyComplete = false,
}) => Entry(
  work: Work(
    site: 'ao3',
    siteWorkId: id,
    url: 'https://archiveofourown.org/works/$id',
    readUrl: 'https://archiveofourown.org/works/$id',
    title: 'Fic $id',
    complete: complete,
    chaptersPosted: posted,
    updatedAt: _now.subtract(updated).toIso8601String(),
    observedAt: heard == null ? null : _now.subtract(heard).toIso8601String(),
  ),
  status: shelf,
  lastChapter: 0,
  unreadChapters: 0,
  newChapters: fresh,
  newlyComplete: newlyComplete,
  addedAt: '2026-01-01',
);

void main() {
  List<String> due(
    List<Entry> entries, {
    Map<String, DateTime> asked = const {},
  }) => [
    for (final e in dueNow(entries, asked: (key) => asked[key], now: _now))
      e.work.siteWorkId,
  ];

  group('what is due', () {
    test('Reading and To read, unfinished; no other shelf', () {
      expect(
        due([
          for (final shelf in Shelf.values) _entry(shelf.name, shelf: shelf),
          _entry('whole', complete: true),
        ]),
        ['toRead', 'reading'],
      );
    });

    test('about a day after its server was last told of it', () {
      expect(
        due([
          _entry('day', heard: const Duration(hours: 20)),
          _entry('less', heard: const Duration(hours: 19, minutes: 59)),
        ]),
        ['day'],
      );
    });

    test('about a week after, with nothing new for six months', () {
      const old = Duration(days: 184);
      expect(
        due([
          _entry('days', updated: old, heard: const Duration(days: 6)),
          _entry('week', updated: old, heard: const Duration(days: 7)),
          _entry(
            'newer',
            updated: const Duration(days: 182),
            heard: const Duration(days: 6),
          ),
        ]),
        ['week', 'newer'],
      );
    });

    test('longest unheard of first, one never heard of before any', () {
      expect(
        due([
          _entry('1'),
          _entry('3', heard: const Duration(days: 3)),
          _entry('never', heard: null),
          _entry('2', heard: const Duration(days: 2)),
        ]),
        ['never', '3', '2', '1'],
      );
    });

    test('not where this phone asked for its page today, whatever came', () {
      final fics = [_entry('1', heard: const Duration(days: 3))];
      expect(
        due(fics, asked: {'ao3:1': _now.subtract(const Duration(hours: 2))}),
        isEmpty,
      );
      expect(
        due(fics, asked: {'ao3:1': _now.subtract(const Duration(days: 1))}),
        ['1'],
      );
    });

    test('a time still to come says nothing: a clock was set back', () {
      final ahead = _entry('1', heard: const Duration(days: -400));
      expect(due([ahead]), ['1']);
      expect(
        due([ahead], asked: {'ao3:1': _now.add(const Duration(days: 9))}),
        ['1'],
      );
      expect(
        due([ahead], asked: {'ao3:1': _now}),
        isEmpty,
        reason: 'asked for just now, by the clock as it is',
      );
    });
  });

  group('what is still to be told', () {
    List<(String, int, bool)> untold(Told told, List<Entry> entries) => [
      for (final n in told.untold(entries)) (n.key, n.chapters, n.complete),
    ];
    const nothing = Told({});

    test('new chapters and newly complete, on the shelves checked', () {
      expect(
        untold(nothing, [
          _entry('1', fresh: 2),
          _entry('2', shelf: Shelf.toRead, newlyComplete: true, complete: true),
          _entry('3'),
          _entry('4', shelf: Shelf.waiting, fresh: 1),
          _entry('5', shelf: Shelf.dropped, fresh: 1),
        ]),
        [('ao3:1', 2, false), ('ao3:2', 0, true)],
      );
    });

    test('told is told, kept and read back; only what came since is news', () {
      final told = Told.fromJson(
        Told.of([_entry('1', posted: 7, fresh: 2)]).toJson(),
      )!;
      expect(untold(told, [_entry('1', posted: 7, fresh: 2)]), isEmpty);
      expect(untold(told, [_entry('1', posted: 8, fresh: 3)]), [
        ('ao3:1', 1, false),
      ]);
      expect(
        untold(told, [_entry('1', posted: 7, fresh: 2, newlyComplete: true)]),
        [('ao3:1', 0, true)],
      );
      expect(untold(told, [_entry('1', posted: 8, fresh: 1)]), [
        ('ao3:1', 1, false),
      ], reason: 'read up to the seventh meanwhile');
    });

    test('newly complete is told once', () {
      final whole = [_entry('1', posted: 7, fresh: 2, newlyComplete: true)];
      expect(untold(Told.of(whole), whole), isEmpty);
    });

    test('a chapter its writer took down is not news, nor is what is left', () {
      final told = Told.of([_entry('1', posted: 7, fresh: 2)]);
      expect(untold(told, [_entry('1', posted: 6, fresh: 1)]), isEmpty);
    });

    test('told here and told there is told: the most of each', () {
      final one = Told.of([
        _entry('1', posted: 7, fresh: 2),
        _entry('2', fresh: 1, newlyComplete: true),
      ]);
      final other = Told.of([
        _entry('1', posted: 6, fresh: 1, newlyComplete: true),
        _entry('3', fresh: 1),
      ]);
      expect(jsonDecode(one.and(other).toJson()), {
        'ao3:1': [7, true],
        'ao3:2': [5, true],
        'ao3:3': [5, false],
      });
      expect(jsonDecode(other.and(one).toJson()), {
        'ao3:1': [7, true],
        'ao3:2': [5, true],
        'ao3:3': [5, false],
      });
    });

    test('nothing kept, or nothing readable, is not "all was told"', () {
      expect(Told.fromJson(null), isNull);
      expect(Told.fromJson('[1]'), isNull);
      expect(Told.fromJson('{"ao3:1":[1]}'), isNull);
    });
  });

  group('what is remembered', () {
    test('is read back as it was kept', () {
      final memory = CheckMemory()
        ..ask('ao3:1', _now, Asked.asks)
        ..ask('ao3:2', _now)
        ..leaveAlone('ffn', _now, const Duration(hours: 12));
      final again = CheckMemory.fromJson(memory.toJson())..keepOnly({'ao3:1'});
      expect(again.askedAt('ao3:1'), _now);
      expect(again.was('ao3:1'), Asked.asks);
      expect(again.askedAt('ao3:2'), isNull);
      expect(again.leftAlone('ffn', _now), isTrue);
      expect(again.leftAlone('ao3', _now), isFalse);
    });

    test('a site is left alone for as long as was said, and no longer '
        'where the clock is set back', () {
      const long = Duration(hours: 12);
      final memory = CheckMemory()..leaveAlone('ao3', _now, long);
      expect(
        memory.leftAlone('ao3', _now.add(const Duration(hours: 11))),
        isTrue,
      );
      final back = _now.subtract(const Duration(days: 400));
      expect(memory.leftAlone('ao3', back), isTrue);
      expect(memory.leftAlone('ao3', back.add(long)), isFalse);
    });

    test('anything unreadable is nothing', () {
      for (final kept in [null, '', '[]', '{"asked":{"a":[1]}}']) {
        expect(CheckMemory.fromJson(kept).toJson(), CheckMemory().toJson());
      }
    });
  });
}
