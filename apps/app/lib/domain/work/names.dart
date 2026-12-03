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
