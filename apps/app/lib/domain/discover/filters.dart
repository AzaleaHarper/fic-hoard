import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/work/names.dart';

/// What a Browse search is narrowed by, chosen in a form or typed: one
/// line of the server's own search words (`rating:teen genre:romance
/// fandom:"The Owl House"`), so that what is ticked and what is typed are
/// the same thing. Words the form has no place for (`author:someone`,
/// `-genre:angst`) are kept as they were typed.
final class Filters {
  const new _({
    this.ratings = const {},
    this.genres = const [],
    this.fandom,
    this.characters = const [],
    this.relationships = const [],
    this.tagsIn = const [],
    this.tagsOut = const [],
    this.categories = const [],
    this.warningsOut = const [],
    this.minWords,
    this.maxWords,
    this.complete = false,
    this.language,
    this.rest = const [],
  });

  /// The line taken apart. Never fails: what is not understood is kept.
  factory parse(String line) {
    final ratings = <Rating>{};
    final genres = <String>[];
    String? fandom;
    final characters = <String>[];
    final relationships = <String>[];
    final tagsIn = <String>[];
    final tagsOut = <String>[];
    final categories = <String>[];
    final warningsOut = <Warning>[];
    int? minWords;
    int? maxWords;
    var complete = false;
    String? language;
    final rest = <String>[];
    for (final m in _word.allMatches(line)) {
      final written = m.group(0)!;
      final not = m.group(1) == '-';
      final key = m.group(2)?.toLowerCase();
      final op = m.group(3);
      final value = (m.group(4) ?? m.group(5) ?? '').trim();
      bool took() {
        if (value.isEmpty) return false;
        if (key == 'words' && op != ':' && op != null && !not) {
          final size = _amount(value);
          if (size == null) return false;
          if (op.startsWith('>')) {
            minWords = size;
          } else {
            maxWords = size;
          }
          return true;
        }
        if (op != ':') return false;
        switch ((key, not)) {
          case ('rating', false):
            final each = [for (final one in value.split(',')) Rating.of(one)];
            if (each.contains(null)) return false;
            ratings.addAll(each.nonNulls);
          case ('genre', false):
            final genre = genreNamed(value);
            if (genre == null || genres.contains(genre)) return false;
            genres.add(genre);
          case ('fandom', false) when fandom == null:
            fandom = value;
          case ('character' || 'char', false):
            characters.add(value);
          case ('pairing' || 'ship' || 'relationship', false):
            relationships.add(value);
          case ('tag', false):
            tagsIn.add(value);
          case ('tag', true):
            tagsOut.add(value);
          case ('category', false):
            final category = categoryNamed(value);
            if (category == null || categories.contains(category)) {
              return false;
            }
            categories.add(category);
          case ('warning', true):
            final warning = Warning.of(value);
            if (warning == null || warningsOut.contains(warning)) return false;
            warningsOut.add(warning);
          case ('complete', false) when _yes.hasMatch(value):
            complete = true;
          case ('language' || 'lang', false) when language == null:
            language = value;
          default:
            return false;
        }
        return true;
      }

      if (!took()) rest.add(written);
    }
    return Filters._(
      ratings: ratings,
      genres: genres,
      fandom: fandom,
      characters: characters,
      relationships: relationships,
      tagsIn: tagsIn,
      tagsOut: tagsOut,
      categories: categories,
      warningsOut: warningsOut,
      minWords: minWords,
      maxWords: maxWords,
      complete: complete,
      language: language,
      rest: rest,
    );
  }

  /// Nothing chosen.
  static const none = Filters._();

  /// Any of these ratings (none: any rating).
  final Set<Rating> ratings;

  /// Each of these genres (FanFiction.Net's; tags of the same name on
  /// Archive of Our Own).
  final List<String> genres;

  /// The fandom, as its name was chosen or typed.
  final String? fandom;

  /// Each of these characters, and each of these pairings.
  final List<String> characters;
  final List<String> relationships;

  /// Each of these tags, and none of those.
  final List<String> tagsIn;
  final List<String> tagsOut;

  /// Archive of Our Own's categories (`F/M`, `Gen`): each of these.
  final List<String> categories;

  /// Archive of Our Own's warnings that a fic must not have.
  final List<Warning> warningsOut;

  final int? minWords;
  final int? maxWords;

  /// Only fics that are finished.
  final bool complete;
  final String? language;

  /// What the form has no place for, as it was typed.
  final List<String> rest;

  /// How many things are chosen (what the form's title counts).
  int get count =>
      (ratings.isEmpty ? 0 : 1) +
      genres.length +
      (fandom == null ? 0 : 1) +
      characters.length +
      relationships.length +
      tagsIn.length +
      tagsOut.length +
      categories.length +
      warningsOut.length +
      (minWords == null ? 0 : 1) +
      (maxWords == null ? 0 : 1) +
      (complete ? 1 : 0) +
      (language == null ? 0 : 1) +
      rest.length;

  bool get isEmpty => count == 0;

  /// The line: what is chosen, always in the same order, then what the
  /// form has no place for.
  String get line => [
    if (fandom case final fandom?) 'fandom:${_quoted(fandom)}',
    if (ratings.isNotEmpty)
      'rating:${[for (final rating in Rating.values)
        if (ratings.contains(rating)) rating.name].join(',')}',
    for (final genre in genres) 'genre:${_quoted(genre.toLowerCase())}',
    for (final category in categories) 'category:${category.toLowerCase()}',
    for (final character in characters) 'character:${_quoted(character)}',
    for (final pairing in relationships) 'pairing:${_quoted(pairing)}',
    for (final tag in tagsIn) 'tag:${_quoted(tag)}',
    for (final tag in tagsOut) '-tag:${_quoted(tag)}',
    for (final warning in warningsOut) '-warning:${_quoted(warning.word)}',
    if (minWords case final n?) 'words>${_size(n)}',
    if (maxWords case final n?) 'words<${_size(n)}',
    if (complete) 'complete:yes',
    if (language case final language?) 'language:${_quoted(language)}',
    ...rest,
  ].join(' ');

  Filters withRatings(Set<Rating> to) => _with(ratings: to);
  Filters withGenres(List<String> to) => _with(genres: to);

  /// Another fandom: the characters and pairings chosen were that
  /// fandom's, and go with it.
  Filters withFandom(String? to) => Filters._(
    ratings: ratings,
    genres: genres,
    fandom: to,
    tagsIn: tagsIn,
    tagsOut: tagsOut,
    categories: categories,
    warningsOut: warningsOut,
    minWords: minWords,
    maxWords: maxWords,
    complete: complete,
    language: language,
    rest: rest,
  );
  Filters withCharacters(List<String> to) => _with(characters: to);
  Filters withRelationships(List<String> to) => _with(relationships: to);
  Filters withTagsIn(List<String> to) => _with(tagsIn: to);
  Filters withTagsOut(List<String> to) => _with(tagsOut: to);
  Filters withCategories(List<String> to) => _with(categories: to);
  Filters withWarningsOut(List<Warning> to) => _with(warningsOut: to);
  Filters withWords({required int? min, required int? max}) => Filters._(
    ratings: ratings,
    genres: genres,
    fandom: fandom,
    characters: characters,
    relationships: relationships,
    tagsIn: tagsIn,
    tagsOut: tagsOut,
    categories: categories,
    warningsOut: warningsOut,
    minWords: min,
    maxWords: max,
    complete: complete,
    language: language,
    rest: rest,
  );
  Filters withComplete(bool to) => _with(complete: to);
  Filters withLanguage(String? to) => Filters._(
    ratings: ratings,
    genres: genres,
    fandom: fandom,
    characters: characters,
    relationships: relationships,
    tagsIn: tagsIn,
    tagsOut: tagsOut,
    categories: categories,
    warningsOut: warningsOut,
    minWords: minWords,
    maxWords: maxWords,
    complete: complete,
    language: to,
    rest: rest,
  );

  Filters _with({
    Set<Rating>? ratings,
    List<String>? genres,
    List<String>? characters,
    List<String>? relationships,
    List<String>? tagsIn,
    List<String>? tagsOut,
    List<String>? categories,
    List<Warning>? warningsOut,
    bool? complete,
  }) => Filters._(
    ratings: ratings ?? this.ratings,
    genres: genres ?? this.genres,
    fandom: fandom,
    characters: characters ?? this.characters,
    relationships: relationships ?? this.relationships,
    tagsIn: tagsIn ?? this.tagsIn,
    tagsOut: tagsOut ?? this.tagsOut,
    categories: categories ?? this.categories,
    warningsOut: warningsOut ?? this.warningsOut,
    minWords: minWords,
    maxWords: maxWords,
    complete: complete ?? this.complete,
    language: language,
    rest: rest,
  );

  /// Whether a fic a site listed is one these filters let through: as the
  /// server decides for its catalogue (a name matches when it is in the
  /// fic's, whatever the accents and punctuation; a pairing when one of the
  /// fic's has everyone in it). What the form has no place for is the
  /// server's to decide, and lets everything through here.
  bool accepts(Found work) {
    final details = work.details;
    bool hasIn(
      List<String> names,
      String wanted, [
      String Function(String) key = fold,
    ]) => names.any((name) => namedAs(name, wanted, key));

    final rating = Rating.ofSite(details.rating);
    return (ratings.isEmpty || (rating != null && ratings.contains(rating))) &&
        genres.every((genre) => hasIn(details.tags, genre)) &&
        (fandom == null || hasIn(details.fandoms, fandom!, fandomKey)) &&
        characters.every(
          (name) => hasIn(details.characters, name, personKey),
        ) &&
        relationships.every(
          (pairing) => details.relationships.any(
            (theirs) => pairing
                .split(RegExp(r'/|\s&\s'))
                .map((person) => person.trim())
                .where((person) => person.isNotEmpty)
                .every(
                  (person) =>
                      _inside(fold(theirs), fold(person)) ||
                      _inside(
                        fold(pairingKey(theirs)),
                        fold(personKey(person)),
                      ),
                ),
          ),
        ) &&
        tagsIn.every((tag) => hasIn(details.tags, tag)) &&
        !tagsOut.any((tag) => hasIn(details.tags, tag)) &&
        categories.every((category) => hasIn(details.categories, category)) &&
        !warningsOut.any((warning) => hasIn(details.warnings, warning.word)) &&
        (minWords == null || (work.words ?? -1) >= minWords!) &&
        (maxWords == null ||
            (work.words != null && work.words! <= maxWords!)) &&
        (!complete || work.complete) &&
        (language == null || _inLanguage(details.language, language!));
  }

  @override
  String toString() => 'Filters($line)';
}

/// True when [written], a name as a site wrote it, is the one [wanted]
/// names: in whole words, as written or by the name's [key]. The server's
/// own rule ("character:eda" is Eda Clawthorne, and not Luz Noceda).
bool namedAs(
  String written,
  String wanted, [
  String Function(String) key = fold,
]) {
  final asWritten = fold(wanted);
  final asKey = fold(key(wanted));
  return _inside(fold(written), asWritten) ||
      _inside(fold(key(written)), asKey.isEmpty ? asWritten : asKey);
}

bool _inside(String value, String wanted) =>
    wanted.isNotEmpty && ' $value '.contains(' $wanted ');

/// A rating, the same on both sites.
enum Rating {
  general(['General Audiences', 'K', 'K+']),
  teen(['Teen And Up Audiences', 'T']),
  mature(['Mature', 'M']),
  explicit(['Explicit', 'MA']),
  unrated(['Not Rated']);

  new(this.onSites);

  /// How each site writes it.
  final List<String> onSites;

  /// A rating word as the server takes it (`teen`, `t`, `Not Rated`).
  static Rating? of(String word) {
    final w = word.trim().toLowerCase();
    for (final rating in values) {
      if (rating.name == w) return rating;
    }
    final short = {
      'g': general,
      't': teen,
      'm': mature,
      'e': explicit,
      'not rated': unrated,
      'notrated': unrated,
      'none': unrated,
    }[w];
    return short ?? ofSite(word);
  }

  /// The rating a site wrote.
  static Rating? ofSite(String? written) {
    if (written == null) return null;
    final w = written.trim().toLowerCase();
    for (final rating in values) {
      if (rating.onSites.any((name) => name.toLowerCase() == w)) return rating;
    }
    return null;
  }
}

/// FanFiction.Net's genres, most used first.
const genreNames = [
  'Romance',
  'Angst',
  'Humor',
  'Hurt/Comfort',
  'Drama',
  'Adventure',
  'Friendship',
  'Family',
  'Fantasy',
  'Tragedy',
  'General',
  'Supernatural',
  'Mystery',
  'Horror',
  'Parody',
  'Poetry',
  'Sci-Fi',
  'Spiritual',
  'Suspense',
  'Crime',
  'Western',
];

String? genreNamed(String word) {
  final w = word.trim().toLowerCase();
  for (final genre in genreNames) {
    if (genre.toLowerCase() == w) return genre;
  }
  return null;
}

/// Archive of Our Own's categories.
const categoryNames = ['F/F', 'F/M', 'Gen', 'M/M', 'Multi', 'Other'];

String? categoryNamed(String word) {
  final w = word.trim().toLowerCase();
  for (final category in categoryNames) {
    if (category.toLowerCase() == w) return category;
  }
  return null;
}

/// The languages offered, as the line writes them, and how each site
/// writes them: Archive of Our Own in the language's own words,
/// FanFiction.Net in English. The server's own list
/// (apps/server/src/discover.ts, `LANGUAGES`).
const languageNames = {
  'english': ['English'],
  'spanish': ['Español', 'Spanish'],
  'french': ['Français', 'French'],
  'german': ['Deutsch', 'German'],
  'portuguese': ['Português brasileiro', 'Português europeu', 'Portuguese'],
  'italian': ['Italiano', 'Italian'],
  'russian': ['Русский', 'Russian'],
  'chinese': [
    '中文-普通话 國語',
    '中文-广东话 粵語',
    '中文-客家话',
    '中文-吴语',
    '中文-闽南话 臺語',
    'Chinese',
  ],
  'japanese': ['日本語', 'Japanese'],
  'polish': ['Polski', 'Polish'],
  'indonesian': ['Bahasa Indonesia', 'Indonesian'],
  'vietnamese': ['Tiếng Việt', 'Vietnamese'],
};

bool _inLanguage(String? written, String wanted) {
  final names = languageNames[wanted.toLowerCase()];
  if (names != null) return names.contains(written);
  return fold(written ?? '').contains(fold(wanted));
}

/// Archive of Our Own's warnings that can be left out. [word] is what
/// the line says: a part of the warning's name that the server finds in
/// it (AO3 has renamed some).
enum Warning {
  violence('violence', 'Graphic Depictions Of Violence'),
  death('character death', 'Major Character Death'),
  nonCon('non-con', 'Rape/Non-Con'),
  underage('underage', 'Underage Sex'),
  chose('chose not to', 'Creator Chose Not To Use Archive Warnings');

  new(this.word, this.onSite);

  final String word;

  /// How Archive of Our Own writes it.
  final String onSite;

  static Warning? of(String said) {
    final w = fold(said);
    for (final warning in values) {
      if (fold(warning.word) == w || fold(warning.onSite) == w) return warning;
    }
    return null;
  }
}

// The server's own way of taking a search apart (apps/server/src/discover.ts).
final _word = RegExp(r'''(-?)(?:([A-Za-z]+)(:|[<>]=?))?(?:"([^"]*)"|(\S+))''');
final _yes = RegExp(r'^(yes|true)$', caseSensitive: false);

int? _amount(String value) {
  final m = RegExp(r'^([\d,]+)(k)?$', caseSensitive: false).firstMatch(value);
  if (m == null) return null;
  final n = int.tryParse(m.group(1)!.replaceAll(',', ''));
  if (n == null) return null;
  return m.group(2) == null ? n : n * 1000;
}

String _size(int n) => n % 1000 == 0 && n > 0 ? '${n ~/ 1000}k' : '$n';

String _quoted(String value) {
  final clean = value.replaceAll('"', '').trim();
  return RegExp(r'[\s,]').hasMatch(clean) ? '"$clean"' : clean;
}
