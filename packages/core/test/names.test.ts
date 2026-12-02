import assert from 'node:assert/strict';
import { test } from 'node:test';
import { fandomKey, fold, nameKey, pairingKey, personKey } from '../src/index.ts';

test('fold: lower case, no accents or punctuation', () => {
  assert.equal(fold('  Pokémon: Sword & Shield!  '), 'pokemon sword and shield');
});

test('fandoms: the same fandom comes out the same from each site', () => {
  const same = (...names: string[]) => assert.equal(new Set(names.map(fandomKey)).size, 1, `${names.join(' | ')} -> ${names.map(fandomKey).join(' | ')}`);
  same('Harry Potter - J. K. Rowling', 'Harry Potter');
  same('Hunger Games Series - All Media Types', 'Hunger Games Trilogy - Suzanne Collins', 'Hunger Games');
  same('Avatar: The Last Airbender', 'Avatar: Last Airbender');
  same('The Owl House (Cartoon)', 'Owl House');
  same('マリアビートル - 伊坂幸太郎 | Bullet Train - Isaka Kotaro', 'Bullet Train (2022)', 'Bullet Train');
  same('A Very Long Fandom Name (Animated Series 2005) - All Media Types & Related Fandoms', 'A Very Long Fandom Name');
  assert.notEqual(fandomKey('Harry Potter'), fandomKey('Percy Jackson'));
  assert.equal(fandomKey('Spider-Man - All Media Types'), 'spider man', 'a hyphen inside a name is not the title-author dash');
});

test('characters: a full name and an abbreviated surname are the same person', () => {
  assert.equal(personKey('Hermione Granger'), personKey('Hermione G.'));
  assert.equal(personKey('Hermione Granger (Harry Potter)'), 'hermione g');
  assert.equal(personKey('Luz'), 'luz');
  assert.notEqual(personKey('Harry Potter'), personKey('James Potter'));
  assert.equal(personKey('Original Female Character(s)'), 'original female character');
});

test('pairings: order and spelling do not matter; a friendship is not a romance', () => {
  assert.equal(pairingKey('Hermione Granger/Draco Malfoy'), pairingKey('Draco M./Hermione G.'));
  assert.equal(pairingKey('Ladybug/Tangerine (Bullet Train)'), 'ladybug/tangerine');
  assert.equal(pairingKey('Ada Example & Bea Sample'), 'ada e & bea s');
  assert.notEqual(pairingKey('Ada Example & Bea Sample'), pairingKey('Ada Example/Bea Sample'));
});

test('nameKey picks the rule for the kind of tag', () => {
  assert.equal(nameKey('fandom', 'The Owl House (Cartoon)'), 'owl house');
  assert.equal(nameKey('relationship', 'B Two/A One'), 'a o/b t');
  assert.equal(nameKey('character', 'Ada Example'), 'ada e');
  assert.equal(nameKey('tag', 'Slow Burn!'), 'slow burn');
});
