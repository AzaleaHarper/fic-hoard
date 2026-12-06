// A fic shown as its site lists it: the squares say what the site's do,
// the chapters are counted the site's way, and the tags come in its order.

import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/site_look.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final AppLocalizations _words = lookupAppLocalizations(const Locale('en'));

ListedFic _fic({
  String site = 'ao3',
  bool complete = false,
  int? posted = 9,
  int? planned,
  Map<String, dynamic> meta = const {},
}) => (
  site: site,
  complete: complete,
  chaptersPosted: posted,
  chaptersPlanned: planned,
  words: null,
  known: true,
  details: Details(meta),
);

/// What each square shows, in the site's order.
String _sign(SiteSquare square) {
  if (square.icon == Icons.check) return '✓';
  if (square.icon == Icons.more_horiz) return '…';
  return square.sign;
}

List<String> _signs(ListedFic fic) => [
  for (final square in siteSquares(_words, fic)) _sign(square),
];

void main() {
  test('Archive of Our Own: rating, category, warnings and complete', () {
    expect(
      _signs(
        _fic(
          meta: {
            'rating': 'Teen And Up Audiences',
            'categories': ['F/M'],
            'warnings': ['Major Character Death'],
          },
        ),
      ),
      ['T', 'F/M', '!', '…'],
    );
    expect(
      _signs(
        _fic(
          complete: true,
          meta: {
            'rating': 'Explicit',
            'categories': ['M/M', 'Gen'],
            'warnings': ['Creator Chose Not To Use Archive Warnings'],
          },
        ),
      ),
      ['E', 'Multi', '?', '✓'],
    );
    // Only the squares the site gives: "no warnings apply" is one (empty,
    // as the site's is); a rating or category it does not give is none.
    expect(
      _signs(
        _fic(
          meta: {
            'warnings': ['No Archive Warnings Apply'],
          },
        ),
      ),
      ['', '…'],
    );
    expect(_signs(_fic()), ['…']);
    expect(
      [for (final square in siteSquares(_words, _fic())) square.said],
      ['Work in progress'],
    );
    for (final (rating, sign) in [
      ('General Audiences', 'G'),
      ('Mature', 'M'),
      ('Not Rated', ''),
    ]) {
      expect(_signs(_fic(meta: {'rating': rating})).first, sign);
    }
  });

  test('each square says in words what it shows', () {
    expect(
      [
        for (final square in siteSquares(
          _words,
          _fic(
            meta: {
              'rating': 'Mature',
              'categories': ['F/F'],
              'warnings': ['Graphic Depictions Of Violence'],
            },
          ),
        ))
          square.said,
      ],
      [
        'Rating: Mature',
        'Category: F/F',
        'Archive Warnings: Graphic Depictions Of Violence',
        'Work in progress',
      ],
    );
  });

  test('FanFiction.Net: its own rating letter, and complete', () {
    for (final (rating, sign) in [
      ('K', 'K'),
      ('K+', 'K+'),
      ('T', 'T'),
      ('M', 'M'),
    ]) {
      expect(_signs(_fic(site: 'ffn', meta: {'rating': rating})), [sign, '…']);
    }
    expect(_signs(_fic(site: 'ffn')), ['…']);
    expect(
      siteSquares(_words, _fic(site: 'ffn', meta: {'rating': 'K+'})).first.said,
      'Rated: K+',
    );
  });

  test('chapters, counted as each site counts them', () {
    expect(chaptersMark(_fic()), '9/?');
    expect(chaptersMark(_fic(planned: 12)), '9/12');
    expect(chaptersMark(_fic(complete: true)), '9/9');
    expect(chaptersMark(_fic(site: 'ffn', planned: 12)), '9');
  });

  test('tags in the site’s order, warnings first, "no warnings" left out, '
      'as many as fit', () {
    final (:spans, :left) = tagLine(
      const Details({
        'warnings': ['No Archive Warnings Apply'],
        'relationships': ['A/B'],
        'characters': ['A', 'B'],
        'tags': ['Fluff', 'Angst'],
      }),
    );
    expect(
      TextSpan(children: spans).toPlainText(),
      'A/B · A · B · Fluff · Angst',
    );
    expect(left, 0);

    final long = tagLine(
      Details({
        'warnings': ['Major Character Death'],
        'tags': [for (var n = 1; n <= 40; n++) 'Tag number $n'],
      }),
      room: 40,
    );
    final shown = TextSpan(children: long.spans).toPlainText();
    expect(shown, startsWith('Major Character Death · '));
    expect(shown.length, lessThanOrEqualTo(60));
    expect(long.left, 41 - shown.split(' · ').length);
    // The warning is the loud one.
    expect((long.spans.first as TextSpan).style?.fontWeight, FontWeight.w700);
  });
}
