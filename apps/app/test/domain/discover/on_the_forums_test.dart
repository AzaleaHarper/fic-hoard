// Browse on the story forums: their story library, kept to the words by
// the app, because a guest's search there is of every thread.

import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("a forum's list for Browse is its story library, by fandom", () {
    expect(
      siteListing('sb', 'lantern'),
      Uri.parse('https://forums.spacebattles.com/library/stories/'),
      reason: 'the library cannot be asked for words',
    );
    expect(
      siteListing('sv', '', filters: Filters.parse('fandom:Worm')),
      Uri.https('forums.sufficientvelocity.com', '/library/stories/', {
        'tags[0]': 'worm',
      }),
      reason: "the forum's tags are lower case",
    );
    expect(siteSearchesWords('sb'), isFalse);
    expect(siteSearchesWords('ao3'), isTrue);
    expect(siteSearchesWords('ffn'), isTrue);
  });

  test("a forum's own search button: its library, or its title search", () {
    expect(
      siteSearch('sb', ''),
      Uri.parse('https://forums.spacebattles.com/library/stories/'),
    );
    expect(
      siteSearch('sv', 'lantern keeper'),
      Uri.https('forums.sufficientvelocity.com', '/search/search', {
        'keywords': 'lantern keeper',
        'c[title_only]': '1',
        'o': 'date',
      }),
    );
  });

  test('the words are kept to by every word, whatever case and accents', () {
    const fic = 'The Lantern Keeper Quillfeather lighthouse world mira vell';
    expect(mentionsAll(fic, 'lantern'), isTrue);
    expect(mentionsAll(fic, 'LANTERN  keeper'), isTrue);
    expect(mentionsAll(fic, 'lantérn'), isTrue);
    expect(mentionsAll(fic, 'lantern dragon'), isFalse);
    expect(mentionsAll(fic, ''), isTrue, reason: 'nothing typed: all of it');
  });
}
