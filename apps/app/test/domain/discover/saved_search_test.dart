import 'dart:convert';

import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const avatar = SavedSearch(
    name: 'Avatar h/c',
    query: BrowseQuery(
      q: 'found family',
      filters:
          'fandom:"Avatar: The Last Airbender" rating:teen '
          'genre:hurt/comfort',
      sort: BrowseOrder.liked,
    ),
    places: {'server', 'ao3'},
  );

  group('a saved search is what Browse asks for', () {
    test('when the words, the filters and the order are its own', () {
      expect(avatar.asks(avatar.query), isTrue);
    });

    test('whatever the case of the words and the spaces between them', () {
      expect(
        avatar.asks(avatar.query.copyWith(q: '  Found   FAMILY ')),
        isTrue,
      );
    });

    test('with its filters in another order, as the form writes them', () {
      expect(
        avatar.asks(
          avatar.query.copyWith(
            filters:
                'genre:hurt/comfort rating:teen '
                'fandom:"Avatar: The Last Airbender"',
          ),
        ),
        isTrue,
      );
    });

    test('and not with other words, another filter or another order', () {
      for (final other in [
        avatar.query.copyWith(q: 'found family au'),
        avatar.query.copyWith(q: ''),
        avatar.query.copyWith(filters: 'rating:teen genre:hurt/comfort'),
        avatar.query.copyWith(filters: '${avatar.query.filters} complete:yes'),
        avatar.query.copyWith(sort: BrowseOrder.updated),
      ]) {
        expect(avatar.asks(other), isFalse, reason: '$other');
      }
    });
  });

  test('a search is named by what it asks for until the reader names it', () {
    expect(
      SavedSearch.nameFor(avatar.query),
      'found family fandom:"Avatar: The Last Airbender" rating:teen '
      'genre:hurt/comfort',
    );
  });

  group('the searches kept', () {
    const wips = SavedSearch(
      name: 'Long WIPs',
      query: BrowseQuery(filters: 'words>100k'),
    );

    test('are kept in the order they were saved', () {
      final kept = const SavedSearches().keep(avatar).keep(wips);
      expect(kept.all, [avatar, wips]);
    });

    test('one saved under a name already kept takes its place (the case '
        'of the name aside), where it was', () {
      const again = SavedSearch(
        name: 'avatar H/C',
        query: BrowseQuery(q: 'zuko'),
      );
      final kept = const SavedSearches().keep(avatar).keep(wips).keep(again);
      expect(kept.all, [again, wips]);
      expect(kept.named('AVATAR h/c'), again);
    });

    test('one forgotten is gone; one not kept, forgotten, changes '
        'nothing', () {
      final kept = const SavedSearches().keep(avatar).keep(wips);
      expect(kept.without(avatar).all, [wips]);
      expect(kept.without(avatar).without(avatar).all, [wips]);
    });
  });

  group('kept on the device', () {
    test('a search is read back as it was written', () {
      final read = SavedSearches.fromJson(
        jsonDecode(jsonEncode(const SavedSearches([avatar]).toJson())),
      );
      final back = read.all.single;
      expect(back.name, avatar.name);
      expect(back.query, avatar.query);
      expect(back.places, avatar.places);
    });

    test('what is no saved search is left out, and the rest still read', () {
      final read = SavedSearches.fromJson([
        'a word',
        {'q': 'no name'},
        {'name': '   ', 'q': 'a blank name'},
        {'name': 'Only a name'},
        {
          'name': 'An order this app does not know',
          'sort': 'by-moon-phase',
          'places': ['ao3', 7],
        },
        avatar.toJson(),
      ]);
      expect(
        [for (final search in read.all) search.name],
        ['Only a name', 'An order this app does not know', 'Avatar h/c'],
      );
      expect(read.all[0].query, const BrowseQuery());
      expect(read.all[1].query.sort, BrowseOrder.updated);
      expect(read.all[1].places, {'ao3'});
    });

    test('what is not a list at all is no searches', () {
      for (final broken in [null, 'text', 3, <String, Object?>{}]) {
        expect(SavedSearches.fromJson(broken).isEmpty, isTrue);
      }
    });
  });
}
