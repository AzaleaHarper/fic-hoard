/// Where something looked for is found on the fic sites themselves: their
/// own search, and a fandom's own list of fics.
library;

/// The site's own search for [words] (`ao3` or `ffn`); with no words, the
/// site's search page, to be filled in there.
Uri siteSearch(String site, String words) {
  final typed = words.trim();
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
          typed.isEmpty ? null : {'keywords': typed, 'type': 'fic'},
        );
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
