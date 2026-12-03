// What the filter string offers where the cursor is: the keys while a key
// is typed, then the key's values; what choosing one writes, and that
// nothing else in the line changes.

import 'package:fic_hoard/domain/discover/filter_typing.dart';
import 'package:flutter_test/flutter_test.dart';

FilterTyping _at(String line, [int? cursor]) =>
    FilterTyping.at(line, cursor ?? line.length)!;

void main() {
  test('in an empty line, or after a space, every key is offered', () {
    expect(_at('').keys, FilterKey.values);
    expect(_at('rating:teen ').keys, FilterKey.values);
  });

  test('a key is offered by its first letters, with or without "-"', () {
    expect(_at('ra').keys, [FilterKey.rating]);
    expect(_at('words').keys, [FilterKey.wordsOver, FilterKey.wordsUnder]);
    expect(_at('-ta').keys, [FilterKey.tag]);
    expect(_at('-ta').negated, isTrue);
    expect(_at('zz').keys, isEmpty);
  });

  test('a key chosen is written in place of the word, the cursor after it', () {
    final typing = _at('rating:teen ta words>5k', 14);
    expect(typing.withKey(FilterKey.tag), ('rating:teen tag: words>5k', 16));
    expect(_at('-ta').withKey(FilterKey.tag), ('-tag:', 5));
  });

  test('after a key, its values; those beginning with what is typed first', () {
    expect(_at('rating:').fixedValues, [
      'general',
      'teen',
      'mature',
      'explicit',
      'unrated',
    ]);
    expect(_at('rating:t').fixedValues, ['teen']);
    expect(_at('complete:').fixedValues, ['yes', 'no']);
    expect(_at('genre:com').fixedValues.first, 'hurt/comfort');
    expect(_at('language:sp').fixedValues, ['spanish']);
    expect(_at('-warning:').fixedValues, contains('character death'));
    expect(_at('site:').fixedValues, ['ao3', 'ffn']);
    // Names in the catalogue are not fixed: the screen asks for them.
    expect(_at('fandom:').fixedValues, isEmpty);
    expect(_at('fandom:').key, FilterKey.fandom);
    expect(_at('ship:amity').key, FilterKey.pairing);
  });

  test('a value chosen is quoted when it must be and followed by a space; '
      'the rest of the line stays', () {
    expect(_at('fandom:ow').withValue('The Owl House (Cartoon)'), (
      'fandom:"The Owl House (Cartoon)" ',
      33,
    ));
    final typing = _at('-warning:ch words>5k', 11);
    expect(typing.withValue('character death'), (
      '-warning:"character death" words>5k',
      27,
    ));
  });

  test('ratings, several with commas: those already there are not offered '
      'again, and the next is added after them', () {
    final typing = _at('rating:teen,m');
    expect(typing.fixedValues, ['mature']);
    expect(typing.withValue('mature'), ('rating:teen,mature ', 19));
    expect(_at('rating:teen,').fixedValues, isNot(contains('teen')));
  });

  test('inside a quoted value, the word is all of it', () {
    final typing = _at('fandom:"The Owl');
    expect(typing.key, FilterKey.fandom);
    expect(typing.typed, 'The Owl');
    expect(typing.withValue('The Owl House (Cartoon)'), (
      'fandom:"The Owl House (Cartoon)" ',
      33,
    ));
  });

  test('a word that is no key offers nothing', () {
    expect(FilterTyping.at('slow-burn', 9), isNull);
    expect(FilterTyping.at('nope:x', 6), isNull);
  });

  test('matching: a word that begins with what is typed, whatever the case '
      'or accents; beginnings first', () {
    expect(matching(['Mature', 'Explicit'], 't'), isEmpty);
    expect(matching(['Les Misérables', 'Miserable Me', 'Avatar'], 'mise'), [
      'Miserable Me',
      'Les Misérables',
    ]);
  });
}
