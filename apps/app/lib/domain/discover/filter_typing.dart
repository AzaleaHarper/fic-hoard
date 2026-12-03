/// What is being typed in a filter string, where the typing is, and what
/// could finish it: as a site's own search box does (GitHub's issue search
/// is the model). In a word with no key yet, the keys (`fandom:`,
/// `rating:`, …); after a key, that key's values. Choosing one writes it
/// in place of the word, and nothing else in the line changes.
library;

import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/work/names.dart';

/// A key a filter string knows, as it is written in the line.
enum FilterKey {
  fandom('fandom:'),
  rating('rating:'),
  genre('genre:'),
  character('character:'),
  pairing('pairing:'),
  tag('tag:'),
  category('category:'),
  warning('warning:'),
  wordsOver('words>'),
  wordsUnder('words<'),
  complete('complete:'),
  language('language:'),
  author('author:'),
  site('site:');

  new(this.written);

  /// As it is written in the line, its `:` (or `>`, `<`) included.
  final String written;

  /// Keys whose value can be several, with commas between.
  bool get listed => this == rating;

  static FilterKey? of(String key, String op) {
    final w = key.toLowerCase();
    for (final each in values) {
      if (each.written == '$w$op') return each;
    }
    // (Written other ways the server understands too.)
    return switch ((w, op)) {
      ('relationship' || 'ship', ':') => pairing,
      ('freeform', ':') => tag,
      ('lang', ':') => language,
      ('words', '>=') => wordsOver,
      ('words', '<=') => wordsUnder,
      _ => null,
    };
  }
}

/// The word the cursor is in, in a filter string.
final class FilterTyping {
  const new _({
    required this.line,
    required this.start,
    required this.end,
    required this.negated,
    required this.key,
    required this.head,
    required this.typed,
  });

  /// Where the cursor is in [line]; null when it is inside a quoted
  /// value no key began (nothing could be offered there).
  static FilterTyping? at(String line, int cursor) {
    final at = cursor.clamp(0, line.length);
    var start = 0;
    var quoted = false;
    for (var i = 0; i < at; i++) {
      final c = line[i];
      if (c == '"') quoted = !quoted;
      if (!quoted && _gap.hasMatch(c)) start = i + 1;
    }
    var end = at;
    var stillQuoted = quoted;
    while (end < line.length) {
      final c = line[end];
      if (!stillQuoted && _gap.hasMatch(c)) break;
      if (c == '"') stillQuoted = !stillQuoted;
      end++;
    }
    var word = line.substring(start, at);
    final negated = word.startsWith('-');
    if (negated) word = word.substring(1);
    final keyed = _keyed.firstMatch(word);
    if (keyed == null) {
      // A key being typed: letters only, or nothing yet.
      if (!_letters.hasMatch(word)) return null;
      return FilterTyping._(
        line: line,
        start: start,
        end: end,
        negated: negated,
        key: null,
        head: '',
        typed: word,
      );
    }
    final key = FilterKey.of(keyed.group(1)!, keyed.group(2)!);
    if (key == null) return null;
    var value = keyed.group(3)!;
    if (value.startsWith('"')) value = value.substring(1);
    var head = '';
    if (key.listed) {
      final comma = value.lastIndexOf(',');
      if (comma >= 0) {
        head = value.substring(0, comma + 1);
        value = value.substring(comma + 1);
      }
    }
    return FilterTyping._(
      line: line,
      start: start,
      end: end,
      negated: negated,
      key: key,
      head: head,
      typed: value,
    );
  }

  static final _gap = RegExp(r'\s');
  static final _letters = RegExp(r'^[A-Za-z]*$');
  static final _keyed = RegExp(r'^([A-Za-z]+)(:|[<>]=?)(.*)$', dotAll: true);

  final String line;

  /// The word: from [start] up to [end] (the cursor is in it).
  final int start;
  final int end;

  /// Written with `-` before it: left out.
  final bool negated;

  /// Its key, once one is typed; null while the key itself is typed.
  final FilterKey? key;

  /// The values before the one being typed, in a key that can have
  /// several (`teen,` in `rating:teen,ma`).
  final String head;

  /// What of the key, or of the value, is typed so far, up to the cursor.
  final String typed;

  /// The keys that begin with what is typed.
  List<FilterKey> get keys {
    if (key != null) return const [];
    final want = typed.toLowerCase();
    return [
      for (final each in FilterKey.values)
        if (each.written.startsWith(want)) each,
    ];
  }

  /// [key] written in place of the word, and where the cursor goes: just
  /// after it, for its value to be typed.
  (String, int) withKey(FilterKey key) {
    final word = '${negated ? '-' : ''}${key.written}';
    return (line.replaceRange(start, end, word), start + word.length);
  }

  /// [value] written as this word's value, then a space, and where the
  /// cursor goes: after the space, ready for the next word.
  (String, int) withValue(String value) {
    final word = '${negated ? '-' : ''}${key!.written}$head${_quoted(value)}';
    final rest = line.substring(end);
    final gap = rest.startsWith(' ') ? '' : ' ';
    return (
      '${line.substring(0, start)}$word$gap$rest',
      start + word.length + 1,
    );
  }

  /// Values this key always has (ratings, genres, languages, …), those
  /// that have what is typed in them, those that begin with it first. Empty
  /// for a key whose values are names in the catalogue (fandoms,
  /// characters, pairings, tags) or anything at all (an author).
  List<String> get fixedValues {
    final all = switch (key) {
      FilterKey.rating => [for (final rating in Rating.values) rating.name],
      FilterKey.genre => [for (final genre in genreNames) genre.toLowerCase()],
      FilterKey.category => [
        for (final category in categoryNames) category.toLowerCase(),
      ],
      FilterKey.warning => [for (final warning in Warning.values) warning.word],
      FilterKey.complete => const ['yes', 'no'],
      FilterKey.language => languageNames.keys.toList(),
      FilterKey.site => const ['ao3', 'ffn'],
      FilterKey.wordsOver ||
      FilterKey.wordsUnder => const ['1k', '5k', '10k', '50k', '100k'],
      _ => const <String>[],
    };
    final already = {
      for (final each in head.split(',')) each.trim().toLowerCase(),
    };
    return matching([
      for (final each in all)
        if (!already.contains(each)) each,
    ], typed);
  }
}

/// [names] with a word that begins with [typed] (letters folded: case
/// and accents do not count), those that begin with it first, otherwise
/// in their order.
List<String> matching(Iterable<String> names, String typed) {
  final want = fold(typed);
  if (want.isEmpty) return names.toList();
  final starts = <String>[];
  final within = <String>[];
  for (final name in names) {
    final has = fold(name);
    if (has.startsWith(want)) {
      starts.add(name);
    } else if (has.contains(' $want')) {
      // (Folded, every gap between words is one space.)
      within.add(name);
    }
  }
  return [...starts, ...within];
}

String _quoted(String value) {
  final clean = value.replaceAll('"', '').trim();
  return RegExp(r'[\s,]').hasMatch(clean) ? '"$clean"' : clean;
}
