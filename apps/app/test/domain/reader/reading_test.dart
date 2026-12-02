// When a chapter counts as read, and when the reader's place in one is
// worth telling the server. Time here is whatever the test says it is.

import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/reader/reading.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _start = DateTime.utc(2026, 3, 1, 12);

DateTime _after(double seconds) =>
    _start.add(Duration(milliseconds: (seconds * 1000).round()));

Place _kept(int chapter, double fraction) =>
    Place(chapter: chapter, fraction: fraction, at: '2026-03-01T11:00:00Z');

void main() {
  group('a chapter counts as read', () {
    test('when its end is on screen and it has been there to read for four '
        'seconds', () {
      final watch = EndWatch(_start);

      expect(watch.look(atEnd: true, now: _after(1)), isFalse);
      expect(watch.look(atEnd: true, now: _after(3.9)), isFalse);
      expect(watch.look(atEnd: true, now: _after(4)), isTrue);
    });

    test('at once when the reader reaches the end of one they have been '
        'in a while', () {
      final watch = EndWatch(_start);

      expect(watch.look(atEnd: false, now: _after(1)), isFalse);
      expect(watch.look(atEnd: false, now: _after(120)), isFalse);
      expect(watch.look(atEnd: true, now: _after(121)), isTrue);
    });

    test('not by its end having been on screen and gone again', () {
      final watch = EndWatch(_start);

      expect(watch.look(atEnd: true, now: _after(1)), isFalse);
      expect(watch.look(atEnd: false, now: _after(2)), isFalse);
      expect(watch.look(atEnd: false, now: _after(10)), isFalse);
    });

    test('four seconds after it could first be read, not after the page '
        'began to load', () {
      final watch = EndWatch(_start)..restart(_after(30));

      expect(watch.look(atEnd: true, now: _after(31)), isFalse);
      expect(watch.look(atEnd: true, now: _after(33.9)), isFalse);
      expect(watch.look(atEnd: true, now: _after(34)), isTrue);
    });

    test('four seconds after the fic was hoarded, however long the end had '
        'been on screen', () {
      final watch = EndWatch(_start);
      expect(watch.look(atEnd: true, now: _after(3)), isFalse);

      watch.restart(_after(3.5));

      expect(watch.look(atEnd: true, now: _after(4)), isFalse);
      expect(watch.look(atEnd: true, now: _after(7.5)), isTrue);
    });
  });

  group("the reader's place in a chapter", () {
    test('opens where they stopped, when that was in this chapter and they '
        'have not moved', () {
      final watch = PlaceWatch();
      expect(watch.begun, isFalse);

      expect(
        watch.begin(through: 0, here: 3, kept: _kept(3, 0.42), now: _start),
        0.42,
      );
      expect(watch.begun, isTrue);
      expect(watch.told, 0.42);
    });

    test('stays where it is when nothing was kept, or it was another '
        'chapter, or hardly any way in', () {
      for (final kept in [null, _kept(2, 0.42), _kept(3, 0.01)]) {
        final watch = PlaceWatch();

        expect(
          watch.begin(through: 0, here: 3, kept: kept, now: _start),
          isNull,
          reason: '$kept',
        );
        expect(watch.begun, isTrue);
      }
    });

    test('stays where the reader has already scrolled to', () {
      final watch = PlaceWatch();

      expect(
        watch.begin(through: 0.3, here: 3, kept: _kept(3, 0.42), now: _start),
        isNull,
      );
    });

    test('is told once the page has rested two seconds somewhere new', () {
      final watch = PlaceWatch()
        ..begin(through: 0, here: 3, kept: null, now: _start);

      expect(watch.look(through: 0.2, now: _after(1)), isNull);
      expect(watch.look(through: 0.2, now: _after(2)), isNull);
      expect(watch.look(through: 0.2, now: _after(3)), 0.2);
      expect(watch.told, 0.2);
    });

    test('is not told while the page is still moving', () {
      final watch = PlaceWatch()
        ..begin(through: 0, here: 3, kept: null, now: _start);

      for (var second = 1; second <= 20; second++) {
        expect(
          watch.look(through: second * 0.01, now: _after(second.toDouble())),
          isNull,
          reason: 'second $second',
        );
      }
      expect(watch.look(through: 0.2, now: _after(22)), 0.2);
    });

    test('is not told again where the server already has it, or as good '
        'as', () {
      final watch = PlaceWatch()
        ..begin(through: 0, here: 3, kept: null, now: _start);
      expect(watch.look(through: 0.2, now: _after(1)), isNull);
      expect(watch.look(through: 0.2, now: _after(3)), 0.2);

      expect(watch.look(through: 0.2, now: _after(10)), isNull);
      expect(watch.look(through: 0.2015, now: _after(20)), isNull);
      expect(watch.look(through: 0.205, now: _after(30)), isNull);
      expect(watch.look(through: 0.205, now: _after(33)), isNull);
      expect(watch.look(through: 0.25, now: _after(40)), isNull);
      expect(watch.look(through: 0.25, now: _after(42)), 0.25);
    });

    test('is told to a thousandth, no finer', () {
      final watch = PlaceWatch()
        ..begin(through: 0, here: 3, kept: null, now: _start)
        ..look(through: 0.123456, now: _after(1));

      expect(watch.look(through: 0.123456, now: _after(3)), 0.123);
    });

    test('is told on leaving, if it has moved at all since it was last '
        'told', () {
      final watch = PlaceWatch()
        ..begin(through: 0, here: 3, kept: _kept(3, 0.42), now: _start);

      expect(watch.leave(0.42), isNull);
      expect(watch.leave(0.423), isNull);
      expect(watch.leave(0.5), 0.5);
      expect(watch.leave(0.5), isNull);
    });

    test('is not told on leaving a chapter that was never looked at', () {
      expect(PlaceWatch().leave(0.5), isNull);
      expect(PlaceWatch().look(through: 0.5, now: _start), isNull);
    });

    test('that the reader was taken to is where they are, with nothing new '
        'to tell', () {
      final watch = PlaceWatch()
        ..begin(through: 0, here: 3, kept: _kept(3, 0.42), now: _start)
        ..moved(0.42, _start);

      expect(watch.look(through: 0.42, now: _after(5)), isNull);
    });

    test('that could not be told is told again at the next rest', () {
      final watch = PlaceWatch()
        ..begin(through: 0, here: 3, kept: null, now: _start)
        ..look(through: 0.2, now: _after(1));
      final before = watch.told;
      final place = watch.look(through: 0.2, now: _after(3))!;

      watch.untold(place, before);

      expect(watch.told, 0);
      expect(watch.look(through: 0.2, now: _after(4)), 0.2);
    });

    test('a failure that comes back late does not undo a newer place', () {
      final watch = PlaceWatch()
        ..begin(through: 0, here: 3, kept: null, now: _start)
        ..look(through: 0.2, now: _after(1));
      final first = watch.look(through: 0.2, now: _after(3))!;
      watch.look(through: 0.6, now: _after(4));
      expect(watch.look(through: 0.6, now: _after(6)), 0.6);

      watch.untold(first, 0);

      expect(watch.told, 0.6);
    });
  });
}
