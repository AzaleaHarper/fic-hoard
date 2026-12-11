import { writeFileSync } from 'node:fs';
import { fandomKey, firstTitleKey, fold, pairingKey, personKey } from '../../src/names.ts';
const names = [
  '  Pokémon: Sword & Shield!  ', 'Harry Potter - J. K. Rowling', 'Harry Potter', 'Avatar: The Last Airbender (Cartoon)', 'Avatar: Last Airbender',
  'Les Misérables - Victor Hugo', 'Les Misérables (2012)', 'Marvel Cinematic Universe', 'Sherlock Holmes & Related Fandoms', 'Witcher - All Media Types',
  'Discworld Series', 'Hunger Games Series - All Media Types', 'Hunger Games Trilogy - Suzanne Collins', 'The Owl House (Cartoon)', 'Spider-Man - All Media Types',
  '僕のヒーローアカデミア | My Hero Academia', 'マリアビートル - 伊坂幸太郎 | Bullet Train - Isaka Kotaro', 'Bullet Train (2022)',
  'A Very Long Fandom Name (Animated Series 2005) - All Media Types & Related Fandoms', 'Rizzoli & Isles', 'The',
  'Hermione Granger', 'Hermione G.', 'Hermione Granger (Harry Potter)', 'Original Female Character(s)', 'Luz',
  'Hermione Granger/Draco Malfoy', 'Draco M./Hermione G.', 'Ladybug/Tangerine (Bullet Train)', 'Luz Noceda & Willow Park',
  'Ørn Æsir straße', 'STRASSE', 'Đặng Thái Sơn', 'Łódź', 'Þórr Óðinsson', 'Œuvre', 'İstanbul', 'Ħamrun',
  'Overlord/オーバーロード', 'Gundam Wing/AC', '/AC', 'Reincarnation/リー\u3000インカネーション', 'Fate/stay night', 'X/1999', '22/7', '銀魂/ぎんたま', 'Fate/Zero/フェイト',
  '機動戦士ガンダム', '방탄소년단', 'ﬁve Ｈａｒｒｙ', 'Ｍｙ　Ｈｅｒｏ　Ａｃａｄｅｍｉａ', 'Ñandú', 'Мастер и Маргарита', 'Ελληνικά Έπη',
];
const rows = names.map((name) => ({ name, fold: fold(name), fandom: fandomKey(name), first: firstTitleKey(name), person: personKey(name), pairing: pairingKey(name) }));
// Run from the repository's top: node packages/core/test/fixtures/make-names.ts
const json = JSON.stringify({ about: 'What each name comes to by the rules of packages/core/src/names.ts, which the app (apps/app/lib/domain/work/names.dart) keeps too: both test suites check every row.', rows }, null, 2) + '\n';
writeFileSync('packages/core/test/fixtures/names.json', json);
// The app's tests run in a browser too, which cannot read files: the same text, as Dart.
writeFileSync(
  'apps/app/test/domain/work/names_fixture.dart',
  `// Made by packages/core/test/fixtures/make-names.ts from names.json: do not edit.\n\nconst namesFixture = '''\n${json.replace(/[\\$']/g, (c) => `\\${c}`)}''';\n`,
);
