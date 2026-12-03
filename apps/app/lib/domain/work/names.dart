import 'package:diacritic/diacritic.dart';

/// One name for one fandom, whatever a site calls it: the server's own
/// rule (`packages/core/src/names.ts`, `fandomKey`), so that a fandom
/// chosen from the catalogue is known again in what a site lists.
///
/// "Avatar: The Last Airbender (Cartoon)" and "Avatar: Last Airbender"
/// both come to "avatar last airbender".
String fandomKey(String name) {
  var s = name;
  // "原題 | English Title - Author": the last part is the one other sites
  // use.
  if (s.contains(' | ')) s = s.split(' | ').last;
  s = s
      .replaceAll(RegExp(r'\([^)]*\)'), ' ')
      .replaceAll(
        RegExp(r'\s+-\s+All Media Types.*$', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(r'\s*&\s*Related Fandoms.*$', caseSensitive: false),
        '',
      );
  // "Title - Author": the author goes.
  final dash = s.lastIndexOf(' - ');
  if (dash > 0) s = s.substring(0, dash);
  final key = fold(s)
      .split(' ')
      .where((word) => word != 'the')
      .join(' ')
      .replaceAll(RegExp(r' (series|trilogy|saga)$'), '');
  return key.isEmpty ? fold(name) : key;
}

/// Lower case, no accents, no punctuation, single spaces; "&" reads as
/// "and".
String fold(String s) =>
    removeDiacritics(s)
        .toLowerCase()
        .replaceAll('&', ' and ')
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .trim();

/// One name for one person, however a site writes it: the server's own
/// rule (`personKey`). "Hermione Granger", "Hermione G." and "Hermione
/// Granger (Harry Potter)" all come to "hermione g".
String personKey(String name) {
  final key = fold(
    name
        .replaceAll(RegExp(r'\([^)]*\)'), ' ')
        .replaceAll(RegExp(r'\s\|.*$'), ''),
  );
  final parts = key.split(' ').where((part) => part.isNotEmpty).toList();
  // One name, or a description rather than a name ("Original Female
  // Character"): kept whole.
  if (parts.length < 2 || parts.first == 'original') return key;
  return '${parts.first} ${parts.last[0]}';
}

/// One name for one pairing, in any order (the server's `pairingKey`):
/// "Hermione Granger/Draco Malfoy" and "Draco M./Hermione G." both come to
/// "draco m/hermione g". "A & B" stays a friendship.
String pairingKey(String name) {
  final friends = !name.contains('/') && RegExp(r'\s&\s').hasMatch(name);
  final people =
      name
          .split(friends ? RegExp(r'\s&\s') : RegExp('/'))
          .map(personKey)
          .where((person) => person.isNotEmpty)
          .toList()
        ..sort();
  return people.join(friends ? ' & ' : '/');
}
