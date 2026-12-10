// Which lists the app goes through by itself, a page after a page, and
// where each goes on: told from the address alone, never from the page.
// The cases are the ones the page script is checked against too.

import 'dart:convert';
import 'dart:io';

import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lists_fixture.dart';

void main() {
  test('the cases here are the ones the page script is checked against', () {
    expect(
      listsFixture,
      File('../../packages/core/test/fixtures/lists.json').readAsStringSync(),
    );
  }, testOn: 'vm');

  test('a list a reader keeps on the site goes on by itself, to the next '
      'page of that same list; no other list does: the cases both are '
      'checked against', () {
    final fixture = jsonDecode(listsFixture) as Map<String, dynamic>;
    final rows = (fixture['rows'] as List).cast<Map<String, dynamic>>();
    expect(rows.where((row) => row['onward'] != null), isNotEmpty);
    expect(
      rows.where((row) => row['list'] == true && row['onward'] == null),
      isNotEmpty,
    );
    expect(rows.where((row) => row['list'] == false), isNotEmpty);
    for (final row in rows) {
      final at = Uri.tryParse(row['at'] as String);
      final next = switch (row['next']) {
        final String next => Uri.tryParse(next),
        _ => null,
      };
      expect(
        at != null && readersList(at),
        row['list'],
        reason: 'a list: ${row['at']}',
      );
      expect(
        at == null ? null : onward(at, next)?.toString(),
        row['onward'],
        reason: '${row['at']} -> ${row['next']}',
      );
    }
  });
}
