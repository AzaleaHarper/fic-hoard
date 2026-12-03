import 'package:fic_hoard/domain/work/names.dart';
import 'package:flutter_test/flutter_test.dart';

const _veryLong =
    'A Very Long Fandom Name (Animated Series 2005) - All Media Types '
    '& Related Fandoms';

void main() {
  test("a fandom comes to the server's key for it, whatever the site "
      'calls it', () {
    // (The server's own cases: packages/core/test/names.test.ts.)
    for (final (name, key) in [
      ('Harry Potter - J. K. Rowling', 'harry potter'),
      ('Harry Potter', 'harry potter'),
      ('Avatar: The Last Airbender (Cartoon)', 'avatar last airbender'),
      ('Avatar: Last Airbender', 'avatar last airbender'),
      ('Les Misérables - Victor Hugo', 'les miserables'),
      ('Les Misérables (2012)', 'les miserables'),
      ('Marvel Cinematic Universe', 'marvel cinematic universe'),
      ('Sherlock Holmes & Related Fandoms', 'sherlock holmes'),
      ('Witcher - All Media Types', 'witcher'),
      ('Discworld Series', 'discworld'),
      ('僕のヒーローアカデミア | My Hero Academia', 'my hero academia'),
      ('Rizzoli & Isles', 'rizzoli and isles'),
      ('The', 'the'),
    ]) {
      expect(fandomKey(name), key, reason: name);
    }
  });

  test('the same fandom comes out the same from each site, as on the '
      'server', () {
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
      [_veryLong, 'A Very Long Fandom Name'],
    ]) {
      expect(names.map(fandomKey).toSet(), hasLength(1), reason: '$names');
    }
    expect(fandomKey('Harry Potter'), isNot(fandomKey('Percy Jackson')));
    expect(fandomKey('Spider-Man - All Media Types'), 'spider man');
    expect(fold('  Pokémon: Sword & Shield!  '), 'pokemon sword and shield');
  });

  test('one name for one person, and for one pairing in any order: the '
      "server's own rules", () {
    for (final name in [
      'Hermione Granger',
      'Hermione G.',
      'Hermione Granger (Harry Potter)',
    ]) {
      expect(personKey(name), 'hermione g', reason: name);
    }
    expect(personKey('Original Female Character'), 'original female character');
    expect(personKey('Luz'), 'luz');
    expect(pairingKey('Hermione Granger/Draco Malfoy'), 'draco m/hermione g');
    expect(pairingKey('Draco M./Hermione G.'), 'draco m/hermione g');
    expect(pairingKey('Luz Noceda & Willow Park'), 'luz n & willow p');
  });
}
