/// Where something looked for is found on the fic sites themselves: their
/// own search, and a fandom's own list of fics.
library;

import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/work/names.dart';

/// The story forums (SpaceBattles, Sufficient Velocity) and where they are.
const _forums = {
  'sb': 'forums.spacebattles.com',
  'sv': 'forums.sufficientvelocity.com',
};

/// Whether the site itself can be asked for words. A forum's story library
/// cannot (a guest's search there is of every thread, stories or not):
/// what it lists is kept to the words by the app.
bool siteSearchesWords(String site) => !_forums.containsKey(site);

/// The site's own search for [words] (`ao3`, `ffn`, `sb`, `sv`); with no
/// words, the site's search page, to be filled in there.
Uri siteSearch(String site, String words) {
  final typed = words.trim();
  final forum = _forums[site];
  if (forum != null) {
    // Its story library to browse; with words, its own search (of titles,
    // newest first), as its search box would.
    return typed.isEmpty
        ? Uri.https(forum, '/library/stories/')
        : Uri.https(forum, '/search/search', {
            'keywords': typed,
            'c[title_only]': '1',
            'o': 'date',
          });
  }
  // (No words, no query at all: not even an empty one.)
  return site == 'ao3'
      ? Uri.https(
          'archiveofourown.org',
          '/works/search',
          typed.isEmpty ? null : {'work_search[query]': typed},
        )
      : Uri.https(
          'www.fanfiction.net',
          '/search/',
          // (As the site's own search form asks: `ready` says it was sent.)
          typed.isEmpty
              ? null
              : {'keywords': typed, 'ready': '1', 'type': 'story'},
        );
}

/// The site's own search for [words], newest update first: what is read
/// out of sight to search the sites with the reader's catalogue.
/// Archive of Our Own is asked for what of [filters] its search form
/// takes; the rest, and all of them on FanFiction.Net, is kept to after.
Uri siteListing(String site, String words, {Filters filters = Filters.none}) {
  final typed = words.trim();
  // Archive of Our Own's search form takes names; what it cannot be asked
  // for (ratings, genres, what to leave out) is kept to by the app, as it
  // is for everything on FanFiction.Net, whose search takes only words.
  String? names(List<String> each) => each.isEmpty ? null : each.join(',');
  final min = filters.minWords;
  final max = filters.maxWords;
  final forum = _forums[site];
  if (forum != null) {
    // The forum's story library, which takes a fandom as one of its tags
    // (`tags[0]=worm`). Everything else, the words too, the app keeps to.
    final fandom = filters.fandom?.toLowerCase();
    // (No fandom, no query at all: not even an empty one.)
    return Uri.https(
      forum,
      '/library/stories/',
      fandom == null ? null : {'tags[0]': fandom},
    );
  }
  return site == 'ao3'
      ? Uri.https('archiveofourown.org', '/works/search', {
          'work_search[query]': typed,
          'work_search[sort_column]': 'revised_at',
          'work_search[sort_direction]': 'desc',
          if (filters.complete) 'work_search[complete]': 'T',
          'work_search[fandom_names]': ?filters.fandom,
          'work_search[character_names]': ?names(filters.characters),
          'work_search[relationship_names]': ?names(filters.relationships),
          'work_search[freeform_names]': ?names([
            ...filters.genres,
            ...filters.tagsIn,
          ]),
          if (min != null || max != null)
            'work_search[word_count]': switch ((min, max)) {
              (final min?, final max?) => '$min-$max',
              (final min?, null) => '>$min',
              (null, final max?) => '<$max',
              _ => '',
            },
        })
      : Uri.https('www.fanfiction.net', '/search/', {
          'keywords': typed,
          'ready': '1',
          'type': 'story',
          'sort': 'dateupdate',
        });
}

/// The fics of [fandom] on Archive of Our Own, as the site lists a tag's
/// works: the most recently updated first.
Uri ao3Fandom(String fandom) =>
    Uri.https('archiveofourown.org', '/tags/${ao3TagInAddress(fandom)}/works');

/// A tag's name as Archive of Our Own writes it in an address: the five
/// characters an address would take another way are written as `*s*`
/// (`/`), `*a*` (`&`), `*d*` (`.`), `*q*` (`?`) and `*h*` (`#`). The rest
/// is left for the address to encode.
String ao3TagInAddress(String tag) => tag
    .replaceAll('/', '*s*')
    .replaceAll('&', '*a*')
    .replaceAll('.', '*d*')
    .replaceAll('?', '*q*')
    .replaceAll('#', '*h*');

/// Whether [text] has every word of [words] in it, whatever the case and
/// accents: how the app keeps a forum's library to the words typed.
bool mentionsAll(String text, String words) {
  final within = ' ${fold(text)} ';
  return fold(words)
      .split(' ')
      .where((word) => word.isNotEmpty)
      .every(within.contains);
}
