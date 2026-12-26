// The pages asked of a fic site out of the reader's sight are kept apart,
// whoever asks for them: a download and Browse wait for one another, a
// page no longer wanted is not waited for, and each site is by itself.

import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime clock;
  late List<Duration> paused;
  late SitePacer pacer;

  const short = Duration(seconds: 1);
  const long = Duration(seconds: 3);

  setUp(() {
    clock = DateTime.utc(2026, 12, 9, 12);
    paused = [];
    // (A pause is the clock moved on by it.)
    pacer = SitePacer(
      now: () => clock,
      pause: (gap) async {
        paused.add(gap);
        clock = clock.add(gap);
      },
    );
  });

  test('a site not asked before is asked at once', () async {
    expect(await pacer.turn('ao3', long), isTrue);
    expect(paused, isEmpty);
  });

  test('the next page waits what is left of its asker’s time since the '
      'last, whoever asked for that', () async {
    await pacer.turn('ao3', long);
    clock = clock.add(const Duration(milliseconds: 400));

    // (Browse, in a hurry; then a download, in none.)
    expect(await pacer.turn('ao3', short), isTrue);
    expect(paused, [const Duration(milliseconds: 600)]);

    paused.clear();
    expect(await pacer.turn('ao3', long), isTrue);
    expect(paused, [long]);
  });

  test('a page asked for long after the last waits for nothing', () async {
    await pacer.turn('ao3', long);
    clock = clock.add(const Duration(seconds: 3));

    await pacer.turn('ao3', long);

    expect(paused, isEmpty);
  });

  test('each site is by itself', () async {
    await pacer.turn('ao3', long);

    await pacer.turn('ffn', long);

    expect(paused, isEmpty);
  });

  test('two asking at the same moment do not both go: one waits its whole '
      'time again after the other', () async {
    await pacer.turn('ao3', long);
    paused.clear();

    final went = await Future.wait([
      pacer.turn('ao3', long),
      pacer.turn('ao3', long),
    ]);

    expect(went, [isTrue, isTrue]);
    // (One went three seconds after the first page, the other at six: had
    // both gone at three, there would be one wait here, or two of them
    // ending together.)
    expect(paused, [long, long]);
    expect(clock, DateTime.utc(2026, 12, 9, 12, 0, 6));
  });

  test('a page no longer wanted when its turn comes is not waited for, '
      'and is not counted as asked', () async {
    await pacer.turn('ao3', long);
    var wanted = true;

    final turn = pacer.turn('ao3', long, still: () => wanted);
    wanted = false;

    expect(await turn, isFalse);
    // (The next waits from the first page: nothing was asked since.)
    paused.clear();
    expect(await pacer.turn('ao3', long), isTrue);
    expect(paused, isEmpty);

    // One not wanted from the start waits for nothing at all.
    expect(await pacer.turn('ao3', long, still: () => false), isFalse);
  });

  test('a clock set back does not make the wait longer than was asked '
      'for', () async {
    await pacer.turn('ao3', long);
    clock = clock.subtract(const Duration(hours: 2));

    expect(await pacer.turn('ao3', long), isTrue);

    expect(paused, [long]);
  });

  group('a site that said it is being asked too often', () {
    const fiveMinutes = Duration(minutes: 5);

    test('is left alone for five minutes: no page of it gets a turn, '
        'whoever asks, and none waits for one; then it is asked as '
        'before', () async {
      await pacer.turn('ao3', long);
      expect(pacer.leftAloneUntil('ao3'), isNull);

      final until = pacer.tooOften('ao3');

      expect(until, clock.add(fiveMinutes));
      expect(pacer.leftAloneUntil('ao3'), until);
      expect(await pacer.turn('ao3', short), isFalse);
      expect(await pacer.turn('ao3', long), isFalse);
      expect(paused, isEmpty, reason: 'said at once: not waited for');

      clock = until.subtract(const Duration(seconds: 1));
      expect(pacer.leftAloneUntil('ao3'), until);
      expect(await pacer.turn('ao3', short), isFalse);

      clock = until;
      expect(pacer.leftAloneUntil('ao3'), isNull);
      expect(await pacer.turn('ao3', short), isTrue);
      expect(paused, isEmpty);
    });

    test('said while a page waits its turn: that page is not asked for '
        'either', () async {
      late final SitePacer told;
      told = SitePacer(
        now: () => clock,
        pause: (gap) async {
          clock = clock.add(gap);
          // (Another asker's page came back meanwhile.)
          told.tooOften('ao3');
        },
      );
      await told.turn('ao3', long);

      expect(await told.turn('ao3', long), isFalse);
    });

    test('each site is by itself', () async {
      pacer.tooOften('ao3');

      expect(pacer.leftAloneUntil('ffn'), isNull);
      expect(await pacer.turn('ffn', long), isTrue);
    });

    test('said again, it is left alone five minutes from then', () async {
      pacer.tooOften('ao3');
      clock = clock.add(const Duration(minutes: 2));

      final until = pacer.tooOften('ao3');

      expect(until, clock.add(fiveMinutes));
      expect(pacer.leftAloneUntil('ao3'), until);
    });

    test('that says how long to wait is left alone for that long, where it '
        'is longer, and for a day at most', () async {
      Duration alone(Duration wait) =>
          pacer.tooOften('ao3', wait: wait).difference(clock);
      expect(alone(const Duration(minutes: 1)), fiveMinutes);
      expect(alone(const Duration(days: 30)), const Duration(days: 1));
      expect(alone(const Duration(hours: 1)), const Duration(hours: 1));

      clock = clock.subtract(const Duration(days: 9));
      expect(
        pacer.leftAloneUntil('ao3'),
        clock.add(const Duration(hours: 1)),
        reason: 'a clock set back makes it no longer',
      );
    });

    test('a clock set back does not make it longer than five '
        'minutes', () async {
      pacer.tooOften('ao3');
      clock = clock.subtract(const Duration(hours: 2));

      expect(pacer.leftAloneUntil('ao3'), clock.add(fiveMinutes));
      clock = clock.add(fiveMinutes);
      expect(await pacer.turn('ao3', long), isTrue);
    });
  });
}
