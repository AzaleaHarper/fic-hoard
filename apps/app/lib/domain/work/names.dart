import 'package:unorm_dart/unorm_dart.dart' as unorm;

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
  // "Overlord/オーバーロード" (FanFiction.Net): a title in another alphabet
  // after the last stroke goes too. ("Fate/stay night", "X/1999" and "22/7"
  // stay whole.)
  final titles = s.split('/');
  final after = titles.removeLast();
  final before = titles.join('/');
  if (_latin.hasMatch(before) &&
      _letter.hasMatch(after) &&
      !_latin.hasMatch(after)) {
    s = before;
  }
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

/// "Gundam Wing/AC" -> "gundam wing": a fandom written with a second title
/// after a stroke (as FanFiction.Net writes some) may be known elsewhere by
/// its first alone. The key of that first title, where it is not the whole
/// name's; otherwise null. The server's own rule (`firstTitleKey` in
/// names.ts), checked against the same cases.
String? firstTitleKey(String name) {
  final first = fandomKey(name.split('/').first);
  return first.isNotEmpty && first != fandomKey(name) ? first : null;
}

final _letter = RegExp(r'\p{L}', unicode: true);
final _latin = RegExp(r'\p{Script=Latin}', unicode: true);

/// Lower case, no accents, no punctuation, single spaces; "&" reads as
/// "and". The server's own rule (`fold` in names.ts), checked against the
/// same cases (packages/core/test/fixtures/names.json): only the accents
/// of Latin letters go, so the marks of kana and the parts of a Hangul
/// syllable stay; ligatures and full-width letters become plain ones.
String fold(String s) => unorm
    .nfc(unorm.nfkd(s).replaceAll(_latinAccents, ''))
    .toLowerCase()
    .replaceAllMapped(_unsplit, (m) => _plain[m[0]]!)
    .replaceAll('&', ' and ')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

final _latinAccents = RegExp('[\u0300-\u036f]');

/// Latin letters that are not a letter and an accent, so not split by NFKD.
const _plain = {
  'ø': 'o',
  'æ': 'ae',
  'œ': 'oe',
  'ß': 'ss',
  'đ': 'd',
  'ł': 'l',
  'þ': 'th',
  'ð': 'd',
  'ı': 'i',
  'ħ': 'h',
};
final _unsplit = RegExp('[${_plain.keys.join()}]');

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
