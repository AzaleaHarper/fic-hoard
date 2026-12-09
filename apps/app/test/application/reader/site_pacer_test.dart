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
}
