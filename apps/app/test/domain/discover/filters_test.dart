// The filters of a Browse search and the line of words they are written
// as: what is ticked and what is typed are the same thing; what the form
// has no place for is kept as typed; and a fic a site lists is let
// through as the server would let it through its catalogue.

import 'dart:io';

import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:flutter_test/flutter_test.dart';

Found _fic({
  String? rating,
  List<String> fandoms = const ['The Owl House (Cartoon)'],
  List<String> characters = const [],
  List<String> relationships = const [],
  List<String> tags = const [],
  List<String> categories = const [],
  List<String> warnings = const [],
  String? language,
  int? words = 20000,
  bool complete = false,
}) => Found(
  site: 'ao3',
  siteWorkId: '1',
  url: 'https://archiveofourown.org/works/1',
  title: 'A Fic',
  complete: complete,
  words: words,
  meta: {
    'rating': ?rating,
    'fandoms': fandoms,
    'characters': characters,
    'relationships': relationships,
    'tags': tags,
    'categories': categories,
    'warnings': warnings,
    'language': ?language,
  },
);

/// One of the server's own lists of what a filter's word stands for on each
/// site (apps/server/src/discover.ts), read out of its source: the app keeps
/// a copy of each, to let through on the phone what the server would.
Map<String, List<String>> _theServers(String list) {
  final source = File('../server/src/discover.ts').readAsStringSync();
  final from = source.indexOf(
    'export const $list: Record<string, string[]> = {',
  );
  expect(from, isNot(-1), reason: '$list is not where it was');
  final rows = source
      .substring(source.indexOf('\n', from) + 1, source.indexOf('\n};', from))
      .split('\n');
  final row = RegExp(r'^\s*(\w+): \[(.*)\],$');
  final name = RegExp("'([^']*)'");
  final lists = <String, List<String>>{};
  for (final written in rows) {
    final found = row.firstMatch(written);
    if (found == null) fail('a row of $list that is not read: $written');
    lists[found[1]!] = [for (final one in name.allMatches(found[2]!)) one[1]!];
  }
  return lists;
}

void main() {
  test('the ratings and the languages are the server’s own lists, name for '
      'name', () {
    expect({
      for (final rating in Rating.values) rating.name: rating.onSites,
    }, _theServers('RATINGS'));
    expect(languageNames, _theServers('LANGUAGES'));
    // (Where there are files to read: not where these run in a browser.)
  }, testOn: 'vm');

  test('what is chosen is written in one order, whatever order it was '
      'typed in; what the form has no place for is kept', () {
    final chosen = Filters.parse(
      'author:someone complete:yes genre:ROMANCE rating:teen,general '
      'fandom:"The Owl House" -warning:"Major Character Death" '
      'words<100k -tag:angst character:"Luz Noceda" words>5000 '
      'pairing:"Amity/Luz" category:F/F language:spanish -genre:humor',
    );

    expect(
      chosen.line,
      'fandom:"The Owl House" rating:general,teen genre:romance '
      'category:f/f character:"Luz Noceda" pairing:Amity/Luz -tag:angst '
      '-warning:"character death" words>5k words<100k complete:yes '
      'language:spanish author:someone -genre:humor',
    );
    expect(chosen.ratings, {Rating.general, Rating.teen});
    expect(chosen.genres, ['Romance']);
    expect(chosen.warningsOut, [Warning.death]);
    expect(chosen.rest, ['author:someone', '-genre:humor']);
    expect(chosen.count, 14);
    // Written again, it is the same.
    expect(Filters.parse(chosen.line).line, chosen.line);
  });

  test('a rating, genre or category the form does not know is kept as '
      'typed, not lost', () {
    final chosen = Filters.parse('rating:soon genre:noir category:x/y');
    expect(chosen.ratings, isEmpty);
    expect(chosen.genres, isEmpty);
    expect(chosen.rest, ['rating:soon', 'genre:noir', 'category:x/y']);
    expect(chosen.line, 'rating:soon genre:noir category:x/y');
  });

  test('another fandom takes the characters and pairings chosen with it; '
      'clearing leaves nothing', () {
    final chosen = Filters.parse(
      'fandom:"The Owl House" character:Luz pairing:Amity/Luz rating:teen',
    );
    final other = chosen.withFandom('Gravity Falls');
    expect(other.line, 'fandom:"Gravity Falls" rating:teen');
    expect(Filters.none.line, '');
    expect(Filters.none.isEmpty, isTrue);
  });

  test('a rating is the same on both sites', () {
    final teen = Filters.parse('rating:teen');
    expect(teen.accepts(_fic(rating: 'Teen And Up Audiences')), isTrue);
    expect(teen.accepts(_fic(rating: 'T')), isTrue);
    expect(teen.accepts(_fic(rating: 'K+')), isFalse);
    expect(teen.accepts(_fic()), isFalse, reason: 'no rating said');
    expect(Filters.parse('rating:general').accepts(_fic(rating: 'K+')), isTrue);
  });

  test('a fic a site listed is let through as the catalogue would let it '
      'through', () {
    final fic = _fic(
      rating: 'Teen And Up Audiences',
      characters: ['Luz Noceda', 'Amity Blight'],
      relationships: ['Amity Blight/Luz Noceda'],
      tags: ['Romance', 'Slow Burn'],
      categories: ['F/F'],
      warnings: ['No Archive Warnings Apply'],
      language: 'Español',
      words: 48200,
      complete: true,
    );
    for (final (line, lets) in [
      ('fandom:"the owl house"', true),
      ('fandom:"Owl House"', true),
      ('fandom:"Gravity Falls"', false),
      ('character:luz character:"Amity Blight"', true),
      ('character:Eda', false),
      ('character:noceda', true),
      ('character:noce', false),
      // A name with no key of its own (all of it in brackets) is its own
      // key, as on the server.
      ('character:"(Luz N.)"', true),
      ('character:"(Luz B.)"', false),
      // A pairing in any order, by part of each name.
      ('pairing:luz/amity', true),
      ('pairing:luz/eda', false),
      ('genre:romance tag:"slow burn"', true),
      ('-tag:"slow burn"', false),
      ('category:f/f', true),
      ('category:m/m', false),
      ('-warning:"major character death"', true),
      ('words>40k words<50k', true),
      ('words>50k', false),
      ('complete:yes', true),
      ('language:spanish', true),
      ('language:french', false),
      // What the form has no place for is the server's to decide.
      ('author:someone', true),
    ]) {
      expect(Filters.parse(line).accepts(fic), lets, reason: line);
    }
    // Chinese is every kind of it that Archive of Our Own names.
    for (final kind in [
      '中文-普通话 國語',
      '中文-广东话 粵語',
      '中文-客家话',
      '中文-吴语',
      '中文-闽南话 臺語',
      'Chinese',
    ]) {
      expect(
        Filters.parse('language:chinese').accepts(_fic(language: kind)),
        isTrue,
        reason: kind,
      );
    }
    expect(
      Filters.parse('language:chinese').accepts(_fic(language: '日本語')),
      isFalse,
    );
    expect(
      Filters.parse('complete:yes').accepts(_fic()),
      isFalse,
      reason: 'not finished',
    );
    expect(
      Filters.parse('-warning:"character death"')
          .accepts(_fic(warnings: ['Major Character Death'])),
      isFalse,
    );
    expect(
      Filters.parse('words<5000').accepts(_fic(words: null)),
      isFalse,
      reason: 'a length not known is not short',
    );
  });
}
