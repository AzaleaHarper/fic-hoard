import 'dart:convert';
import 'dart:io';

import 'package:fic_hoard/domain/work/names.dart';
import 'package:flutter_test/flutter_test.dart';

import 'names_fixture.dart';

void main() {
  test('the cases here are the ones the server is checked against', () {
    expect(
      namesFixture,
      File('../../packages/core/test/fixtures/names.json').readAsStringSync(),
    );
  }, testOn: 'vm');

  test("every name comes to the server's key for it: the cases both are "
      'checked against', () {
    final fixture = jsonDecode(namesFixture) as Map<String, dynamic>;
    final rows = (fixture['rows'] as List).cast<Map<String, dynamic>>();
    expect(rows, isNotEmpty);
    for (final row in rows) {
      final name = row['name'] as String;
      expect(fold(name), row['fold'], reason: 'fold($name)');
      expect(fandomKey(name), row['fandom'], reason: 'fandomKey($name)');
      expect(firstTitleKey(name), row['first'], reason: 'firstTitleKey($name)');
      expect(personKey(name), row['person'], reason: 'personKey($name)');
      expect(pairingKey(name), row['pairing'], reason: 'pairingKey($name)');
    }
  });

  test('the same fandom comes out the same from each site', () {
    for (final names in [
      ['Harry Potter - J. K. Rowling', 'Harry Potter'],
      [
        'Hunger Games Series - All Media Types',
        'Hunger Games Trilogy - Suzanne Collins',
        'Hunger Games',
      ],
      ['The Owl House (Cartoon)', 'Owl House'],
      [
        'マリアビートル - 伊坂幸太郎 | Bullet Train - Isaka Kotaro',
        'Bullet Train (2022)',
        'Bullet Train',
      ],
      ['僕のヒーローアカデミア | My Hero Academia', 'Ｍｙ　Ｈｅｒｏ　Ａｃａｄｅｍｉａ'],
    ]) {
      expect(names.map(fandomKey).toSet(), hasLength(1), reason: '$names');
    }
    expect(fandomKey('Harry Potter'), isNot(fandomKey('Percy Jackson')));
    expect(fandomKey('機動戦士ガンダム'), isNot(fandomKey('機動戦士カンタム')));
  });
}
