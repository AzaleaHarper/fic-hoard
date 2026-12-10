// A fic shown as its site lists it: the squares say what the site's do,
// the chapters are counted the site's way, and the tags come in its order.

import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/site_look.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/told.dart';

final AppLocalizations _words = lookupAppLocalizations(const Locale('en'));

const _title = 'The Long Way Round';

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

  group('the squares and the reader’s print', () {
    final fic = _fic(
      meta: {
        'rating': 'Teen And Up Audiences',
        'categories': ['F/M'],
        'warnings': ['Major Character Death'],
      },
    );

    Future<void> show(WidgetTester tester, double print) async {
      tester.platformDispatcher.textScaleFactorTestValue = print;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: Center(child: SiteSquares(fic))),
        ),
      );
    }

    /// How large the letter of the first square is drawn.
    double letter(WidgetTester tester) => tester.getSize(find.text('T')).height;
    Size square(WidgetTester tester) => tester.getSize(
      find.ancestor(of: find.text('T'), matching: find.byType(Container)).first,
    );

    testWidgets('at the usual size a square is 30 across', (tester) async {
      await show(tester, 1);

      expect(square(tester), const Size.square(30));
    });

    testWidgets('grow with larger print, letter and square alike, so the '
        'letter stays inside it', (tester) async {
      await show(tester, 1);
      final usual = letter(tester);

      await show(tester, 1.5);

      expect(square(tester), const Size.square(45));
      expect(letter(tester), closeTo(usual * 1.5, 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('no more than twice the size, however large the print: the '
        'title beside them keeps its room', (tester) async {
      await show(tester, 3);

      expect(square(tester), const Size.square(60));
    });

    testWidgets('and no smaller with small print', (tester) async {
      await show(tester, 0.85);

      expect(square(tester), const Size.square(30));
    });

    Future<void> head(
      WidgetTester tester, {
      required double width,
      required double print,
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 640);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = print;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SingleChildScrollView(
              // (As far in from the screen's edge as a card's inside is.)
              padding: const EdgeInsets.all(30),
              child: SiteHead(
                work: _fic(
                  complete: true,
                  meta: {
                    'rating': 'Teen And Up Audiences',
                    'categories': ['F/M'],
                    'warnings': ['Major Character Death'],
                    'authors': [
                      {'name': 'quillfeather'},
                    ],
                    'fandoms': ['Sherlock Holmes - Arthur Conan Doyle'],
                  },
                ),
                title: const Text(_title),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(Container), findsNWidgets(4));
    }

    testWidgets('at the usual print the squares are beside the title, two '
        'to a row, on the narrowest phone too', (tester) async {
      await head(tester, width: 320, print: 1);

      final squares = tester.getRect(find.byType(SiteSquares));
      final words = tester.getRect(find.text(_title));
      expect(squares.size, const Size(63, 63));
      expect(words.left, greaterThan(squares.right));
      expect(words.top, lessThan(squares.bottom));
    });

    testWidgets('in somewhat larger print they are still beside it, on '
        'the narrowest phone too', (tester) async {
      await head(tester, width: 320, print: 1.3);

      final squares = tester.getRect(find.byType(SiteSquares));
      final words = tester.getRect(find.text(_title));
      expect(squares.size, const Size(81, 81));
      expect(words.left, greaterThan(squares.right));
      // Seven letters of its own print across, at the least.
      expect(words.right - words.left, greaterThan(7 * 16 * 1.3));
    });

    testWidgets('from one and a half times the usual print they are over '
        'it, in one row', (tester) async {
      await head(tester, width: 412, print: 1.5);

      final squares = tester.getRect(find.byType(SiteSquares));
      final words = tester.getRect(find.text(_title));
      expect(squares.size, const Size(4 * 45 + 3 * 3, 45));
      expect(words.top, greaterThan(squares.bottom));
      expect(words.left, squares.left);
    });

    testWidgets('in the largest print on the narrowest phone too, and the '
        'title has the card’s width', (tester) async {
      await head(tester, width: 320, print: 2);

      final squares = tester.getRect(find.byType(SiteSquares));
      final words = tester.getRect(find.text(_title));
      expect(squares.size, const Size(4 * 60 + 3 * 3, 60));
      expect(words.top, greaterThan(squares.bottom));
      expect(words.left, squares.left);
      expect(words.right, lessThanOrEqualTo(320 - 30));
      // (Its whole width, not what the squares left of it.)
      final by = tester.getRect(find.text('by quillfeather'));
      expect(by.left, squares.left);
    });
  });

  group('what a screen reader is told of a fic’s head', () {
    const squaresSaid =
        'Rating: Teen And Up Audiences; Category: F/M; '
        'Archive Warnings: Major Character Death; Complete work';

    Widget headOf(String title, {bool category = true, Widget? beside}) =>
        SiteHead(
          work: _fic(
            complete: true,
            meta: {
              'rating': 'Teen And Up Audiences',
              if (category) 'categories': ['F/M'],
              'warnings': ['Major Character Death'],
              'authors': [
                {'name': 'quillfeather'},
              ],
              'fandoms': ['Sherlock Holmes - Arthur Conan Doyle'],
            },
          ),
          title: Text(title),
          beside: beside,
        );

    Future<List<String>> toldOf(
      WidgetTester tester,
      Widget heads, {
      double print = 1,
      double width = 412,
    }) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 914);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = print;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: heads,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final all = told(tester);
      handle.dispose();
      return all;
    }

    // Left to where each thing lies, the squares were told first (down
    // the left of them, then down the right: "Rating", "Archive Warnings",
    // "Category", "Complete work"), and only then the title that says
    // which fic they are of. Someone who goes from title to title heard
    // each fic's squares with the fic before.
    testWidgets('its title first, who wrote it and its fandoms, then what '
        'the squares show: as one thing, in the order they are drawn', (
      tester,
    ) async {
      expect(await toldOf(tester, headOf(_title)), [
        _title,
        'by quillfeather',
        'Sherlock Holmes - Arthur Conan Doyle',
        squaresSaid,
      ]);
    });

    testWidgets('with three squares, one of them alone on its row', (
      tester,
    ) async {
      expect(await toldOf(tester, headOf(_title, category: false)), [
        _title,
        'by quillfeather',
        'Sherlock Holmes - Arthur Conan Doyle',
        squaresSaid.replaceFirst('Category: F/M; ', ''),
      ]);
    });

    testWidgets('in large print, where the squares are drawn over the '
        'title: the title first all the same', (tester) async {
      expect(await toldOf(tester, headOf(_title), print: 1.5), [
        _title,
        'by quillfeather',
        'Sherlock Holmes - Arthur Conan Doyle',
        squaresSaid,
      ]);
    });

    // (With squares beside the title, the button at its far edge was told
    // before the title: "Hoard it" of a fic not yet named.)
    testWidgets('what is at the far edge of the title is told straight '
        'after it', (tester) async {
      expect(
        await toldOf(
          tester,
          headOf(
            _title,
            beside: FilledButton(onPressed: () {}, child: const Text('Keep')),
          ),
        ),
        [
          _title,
          'Keep',
          'by quillfeather',
          'Sherlock Holmes - Arthur Conan Doyle',
          squaresSaid,
        ],
      );
    });

    testWidgets('of two fics side by side, all of one before the other', (
      tester,
    ) async {
      expect(
        await toldOf(
          tester,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: headOf('Rain')),
              const SizedBox(width: 20),
              Expanded(child: headOf('Whitby')),
            ],
          ),
          width: 900,
        ),
        [
          'Rain',
          'by quillfeather',
          'Sherlock Holmes - Arthur Conan Doyle',
          squaresSaid,
          'Whitby',
          'by quillfeather',
          'Sherlock Holmes - Arthur Conan Doyle',
          squaresSaid,
        ],
      );
    });

    testWidgets('a fic with no squares (a story forum’s, unfinished) has '
        'nothing told in their place', (tester) async {
      expect(
        await toldOf(
          tester,
          SiteHead(
            work: _fic(
              site: 'sb',
              meta: {
                'authors': [
                  {'name': 'quillfeather'},
                ],
              },
            ),
            title: const Text(_title),
          ),
        ),
        [_title, 'by quillfeather'],
      );
    });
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
