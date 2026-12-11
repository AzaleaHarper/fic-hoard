import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { fandomKey, firstTitleKey, fold, nameKey, pairingKey, personKey } from '../src/index.ts';

test('every name comes to its key: the cases the app is checked against too (fixtures/names.json)', () => {
  const { rows } = JSON.parse(readFileSync(new URL('./fixtures/names.json', import.meta.url), 'utf8')) as {
    rows: { name: string; fold: string; fandom: string; first: string | null; person: string; pairing: string }[];
  };
  assert.ok(rows.length > 0);
  for (const row of rows) {
    assert.deepEqual(
      { name: row.name, fold: fold(row.name), fandom: fandomKey(row.name), first: firstTitleKey(row.name), person: personKey(row.name), pairing: pairingKey(row.name) },
      row,
    );
  }
  assert.notEqual(fandomKey('機動戦士ガンダム'), fandomKey('機動戦士カンタム'), 'the marks of kana are kept');
});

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
  same('Overlord/オーバーロード', 'オーバーロード | Overlord', 'Overlord (Anime)');
  assert.equal(fandomKey('Fate/stay night'), 'fate stay night', 'a stroke inside a title is not the start of another');
  assert.equal(fandomKey('X/1999'), 'x 1999', 'numbers are no other alphabet');
  assert.equal(fandomKey('銀魂/ぎんたま'), '銀魂 ぎんたま', 'a title with no Latin letters keeps both parts');
  assert.equal(fandomKey('Fate/Zero/フェイト'), 'fate zero', 'only the part after the last stroke goes');
});

test('fandoms: a second title after a stroke, by which the first alone may be known elsewhere', () => {
  assert.equal(firstTitleKey('Gundam Wing/AC'), 'gundam wing');
  assert.equal(firstTitleKey('Fate/stay night'), 'fate');
  assert.equal(firstTitleKey('Overlord/オーバーロード'), null, 'one in another alphabet is no second title: the name is the first already');
  assert.equal(firstTitleKey('Owl House'), null, 'no stroke');
  assert.equal(firstTitleKey('/AC'), null, 'nothing before it');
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
