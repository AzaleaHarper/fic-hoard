// A fic's place in its series, read out of what a client reported.

import 'package:fic_hoard/domain/work/series.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<SeriesPart> of(Object? series) => Details({'series': series}).series;

  test('is its name, its number and which part', () {
    expect(
      of([
        {
          'name': ' Lamps ',
          'url': 'https://archiveofourown.org/series/55',
          'position': 2,
        },
        {
          'name': 'Exchange',
          'url': 'http://archiveofourown.org/series/57?page=2',
          'position': 104,
        },
      ]),
      [
        (name: 'Lamps', id: '55', position: 2),
        (name: 'Exchange', id: '57', position: 104),
      ],
    );
  });

  test('one with no name or no address is none; its part may not be known', () {
    expect(
      of([
        {'name': 'No address'},
        {'name': 'Nor this', 'url': 7, 'position': 1},
        {'name': 'A tag', 'url': 'https://archiveofourown.org/tags/1984/works'},
        {'name': 'Asked', 'url': 'https://archiveofourown.org/?a=/series/55'},
        {'name': ' ', 'url': 'https://archiveofourown.org/series/55'},
        {'url': 'https://archiveofourown.org/series/55'},
        'a word',
        {'name': 'Lamps', 'url': '/series/55', 'position': 0},
      ]),
      [(name: 'Lamps', id: '55', position: null)],
    );
    expect(of(null), isEmpty);
    expect(of('Lamps'), isEmpty);
  });

  test('its page is on the site itself, wherever a report said', () {
    final [part] = of([
      {'name': 'Lamps', 'url': 'https://elsewhere.example/series/55'},
    ]);

    expect(
      seriesAddress(part.id),
      Uri.parse('https://archiveofourown.org/series/55'),
    );
  });
}
