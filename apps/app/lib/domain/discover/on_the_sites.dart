/// Where Browse reads the fic sites' own lists: their searches, and a
/// fandom's own list of fics.
library;

import 'package:fic_hoard/domain/discover/catalogue.dart';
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

/// The site's own search for [words], newest update first: what is read
/// out of sight to search the sites with the reader's catalogue. With no
/// words, the site's fics updated last. (See [listingIn] for the other
/// orders.)
Uri siteListing(String site, String words, {Filters filters = Filters.none}) =>
    listingIn(site, words, filters: filters).address!;

/// Why a site is not asked for its list in the order chosen.
enum NotAsked {
  /// Its search, asked for words, sorts by date alone (FanFiction.Net's).
  datesOnly,

  /// It lists fics in this order only within a fandom, and none is chosen
  /// (FanFiction.Net).
  fandomFirst,

  /// It has no list of its own for the fandom chosen (FanFiction.Net).
  noSuchFandom,

  /// It cannot sort by this at all (FanFiction.Net: by length, by title,
  /// by hits, which it does not show).
  never,
}

/// What a site is asked for: the address of its list, or why there is
/// none.
typedef SiteAsk = ({Uri? address, NotAsked? why});

/// The site's own list of fics for [words] (none: all of them), in
/// [order]: what is read out of sight to search the sites with the
/// reader's catalogue.
///
/// Archive of Our Own is asked for what of [filters] its search form
/// takes; the rest is kept to after. FanFiction.Net sorts by counts only
/// within a fandom, on the fandom's own page ([ffnFandom], found in its
/// lists of fandoms), which is asked for what of [filters] its form takes
/// (see [ffnLanguages]); its search, by date alone, for none of them.
///
/// [ffnLanguages] and [ffnCharacters] are what the fandom's page offers in
/// its form that is its own: the languages its fics are in and its
/// characters, each by its name there with the code its address takes.
SiteAsk listingIn(
  String site,
  String words, {
  Filters filters = Filters.none,
  BrowseOrder order = BrowseOrder.updated,
  Uri? ffnFandom,
  Map<String, String> ffnLanguages = const {},
  Map<String, String> ffnCharacters = const {},
}) {
  final typed = words.trim();
  SiteAsk at(Uri address) => (address: address, why: null);
  SiteAsk not(NotAsked why) => (address: null, why: why);
  // Archive of Our Own's search form takes names; what it cannot be asked
  // for (ratings, genres, what to leave out) is kept to by the app, as it
  // is for everything on FanFiction.Net's search, which takes only words.
  String? names(List<String> each) => each.isEmpty ? null : each.join(',');
  final min = filters.minWords;
  final max = filters.maxWords;
  final forum = _forums[site];
  if (forum != null) {
    // The forum's story library, which takes a fandom as one of its tags
    // (`tags[0]=worm`), and any of the orders. Everything else, the words
    // too, the app keeps to.
    final fandom = filters.fandom?.toLowerCase();
    final sorted = order != BrowseOrder.updated;
    // (No fandom and the usual order, no query at all: not even an empty
    // one.)
    return at(
      Uri.https(
        forum,
        '/library/stories/',
        fandom == null && !sorted
            ? null
            : {
                'tags[0]': ?fandom,
                if (sorted) ...{
                  'order': switch (order) {
                    .updated => 'last_threadmark',
                    .published => 'post_date',
                    .liked => 'first_post_reaction_score',
                    .followed => 'watchers',
                    .commented => 'reply_count',
                    .read => 'view_count',
                    .longest || .shortest => 'word_count',
                    .title => 'title',
                  },
                  'direction': order.descending ? 'desc' : 'asc',
                },
              },
      ),
    );
  }
  if (site == 'ao3') {
    return at(
      Uri.https('archiveofourown.org', '/works/search', {
        'work_search[query]': typed,
        'work_search[sort_column]': switch (order) {
          .updated => 'revised_at',
          .published => 'created_at',
          .liked => 'kudos_count',
          .followed => 'bookmarks_count',
          .commented => 'comments_count',
          .read => 'hits',
          .longest || .shortest => 'word_count',
          .title => 'title_to_sort_on',
        },
        'work_search[sort_direction]': order.descending ? 'desc' : 'asc',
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
      }),
    );
  }
  // FanFiction.Net. A fandom's own page sorts by date and by its counts
  // (`srt`), every rating shown (`r=10`: by itself it leaves out M).
  final srt = switch (order) {
    .updated => 1,
    .published => 2,
    .commented => 3,
    .liked => 4,
    .followed => 5,
    _ => null,
  };
  if (srt == null) return not(NotAsked.never);
  if (typed.isNotEmpty) {
    // Its search takes words, and sorts by date alone.
    return switch (order) {
      .updated || .published => at(
        Uri.https('www.fanfiction.net', '/search/', {
          'keywords': typed,
          'ready': '1',
          'type': 'story',
          'sort': order == .updated ? 'dateupdate' : 'datesubmit',
        }),
      ),
      _ => not(NotAsked.datesOnly),
    };
  }
  if (ffnFandom != null) {
    return at(
      ffnFandom.replace(
        query: _ffnNarrowed(srt, filters, ffnLanguages, ffnCharacters),
      ),
    );
  }
  // (With nothing typed and no fandom's page: the fics just updated, of
  // every fandom.)
  if (order == .updated) {
    return at(Uri.https('www.fanfiction.net', '/j/0/0/0/'));
  }
  return not(
    filters.fandom == null ? NotAsked.fandomFirst : NotAsked.noSuchFandom,
  );
}

/// True when [filters] names what only a fandom's own page on
/// FanFiction.Net has a code for: a language, a character, a pairing.
bool ffnWantsOwnCodes(Filters filters) =>
    filters.language != null ||
    filters.characters.isNotEmpty ||
    filters.relationships.isNotEmpty;

/// FanFiction.Net's genres, as a fandom's form asks for them: the same in
/// every fandom's. (Western, which its search still knows, is not there.)
const _ffnGenres = {
  'Adventure': 6,
  'Angst': 10,
  'Crime': 18,
  'Drama': 4,
  'Family': 19,
  'Fantasy': 14,
  'Friendship': 21,
  'General': 1,
  'Horror': 8,
  'Humor': 3,
  'Hurt/Comfort': 20,
  'Mystery': 7,
  'Parody': 9,
  'Poetry': 5,
  'Romance': 2,
  'Sci-Fi': 13,
  'Spiritual': 15,
  'Supernatural': 11,
  'Suspense': 12,
  'Tragedy': 16,
};

/// The query of a fandom's page on FanFiction.Net in the order [srt],
/// narrowed by what of [filters] its form takes, in the form's own order:
/// up to two genres, a language, the ratings, a length, finished fics, and
/// up to four characters (those of a pairing too). The app keeps to all of
/// [filters] after, as on every site: nothing is asked for that could
/// leave out a fic the app would keep. (So not its "Pairing" box: it keeps
/// only a pairing of just the two, where the app keeps them in a pairing
/// of three too.)
String _ffnNarrowed(
  int srt,
  Filters filters,
  Map<String, String> languages,
  Map<String, String> characters,
) {
  // (A fic there has two genres at most.)
  final genres = [for (final genre in filters.genres) ?_ffnGenres[genre]]
      .take(2);
  // The fandom's languages are named their own way ("Español"): the one
  // there named as asked, where only one is.
  final wanted = switch (filters.language) {
    final language? => languageNames[language.toLowerCase()] ?? [language],
    null => const <String>[],
  };
  final lan = [
    for (final MapEntry(key: name, value: code) in languages.entries)
      if (wanted.any((one) => fold(one) == fold(name))) code,
  ].singleOrNull;
  // K and K+ are general, T is teen, M is mature: `10` asks for every one,
  // `102` for K and K+, `103` for K to T. (It has no others.)
  final rated = filters.ratings.intersection(const {
    Rating.general,
    Rating.teen,
    Rating.mature,
  });
  bool only(Set<Rating> these) =>
      rated.length == these.length && rated.containsAll(these);
  final r = only(const {Rating.general})
      ? 102
      : only(const {Rating.general, Rating.teen})
      ? 103
      : only(const {Rating.teen})
      ? 3
      : only(const {Rating.mature})
      ? 4
      : 10;
  // Its lengths are "more than" (`len=5`: more than 5,000 words) and
  // "fewer than" (`len=51`: fewer than 5,000): one at most, and only one
  // that keeps every fic of the length asked for.
  final min = filters.minWords;
  final max = filters.maxWords;
  final len = min != null
      ? [
          for (final (words, code) in const [
            (100000, 100),
            (60000, 60),
            (40000, 40),
            (20000, 20),
            (10000, 10),
            (5000, 5),
            (1000, 1),
          ])
            if (words < min) code,
        ].firstOrNull
      : max != null
      ? [
          for (final (words, code) in const [(1000, 11), (5000, 51)])
            if (max < words) code,
        ].firstOrNull
      : null;
  // The fandom's characters are named its own way ("Luz N."): a name asked
  // for ("Luz Noceda") is the character there that the app keeps to for it,
  // where only one is ("Luz" is both "Luz N." and "Creepy Luz").
  String? codeOf(String name) {
    final named = [
      for (final MapEntry(key: theirs, value: code) in characters.entries)
        if (namedAs(theirs, name, personKey)) code,
    ];
    return named.length == 1 ? named.single : null;
  }

  // (A name is matched folded: spaces round it, or a name of nothing, are
  // no one's.)
  final people = [
    for (final pairing in filters.relationships)
      ...pairing.split(RegExp(r'/|\s&\s')),
    ...filters.characters,
  ];
  final codes = <String>{for (final person in people) ?codeOf(person)}.take(4);
  return [
    '&srt=$srt',
    for (final (at, code) in genres.indexed) '&g${at + 1}=$code',
    if (lan != null) '&lan=$lan',
    '&r=$r',
    if (len != null) '&len=$len',
    if (filters.complete) '&s=2',
    for (final (at, code) in codes.indexed) '&c${at + 1}=$code',
  ].join();
}

/// FanFiction.Net's sections, each with its own list of fandoms
/// (`/cartoon/`): the ones a fandom named like [fandom] is most likely in
/// first, as Archive of Our Own writes what it is ("(Cartoon)", "(TV)",
/// "- Author" for a book).
List<String> ffnSections(String fandom) {
  const all = [
    'anime',
    'book',
    'cartoon',
    'comic',
    'game',
    'misc',
    'movie',
    'play',
    'tv',
  ];
  final said = fandom.toLowerCase();
  final likely = [
    if (said.contains('anime') || said.contains('manga')) 'anime',
    if (said.contains('cartoon') || said.contains('animated')) 'cartoon',
    if (said.contains('(tv)') || said.contains('tv series')) 'tv',
    if (said.contains('video game') || said.contains('game')) 'game',
    if (said.contains('movie') || said.contains('film')) 'movie',
    if (said.contains('comic')) 'comic',
    if (said.contains('musical') || said.contains('theatre')) 'play',
    if (said.contains(' - ') || said.contains('book') || said.contains('novel'))
      'book',
  ];
  return [
    ...likely,
    for (final section in all)
      if (!likely.contains(section)) section,
  ];
}

/// The address of FanFiction.Net's list of the fandoms in [section].
Uri ffnSection(String section) => Uri.https('www.fanfiction.net', '/$section/');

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
