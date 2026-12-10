// Which test files judge a file of the app: the nearest to it among its importers. The test files
// that import it; where none does, those that import a file that imports it (a part of a screen is
// reached through the screen); and so on.
import { posix } from 'node:path';

/**
 * The app's own files a file imports or exports, as paths in the package (lib/…, test/…): each
 * a conditional import names too (`import 'a.dart' if (dart.library.js_interop) 'b.dart';`).
 */
export function importsOf(file: string, text: string): string[] {
  const named = [...text.matchAll(/^(?:import|export)\s[^;]*;/gm)].flatMap(([statement]) => [...statement.matchAll(/'([^']+)'/g)].map(([, uri]) => uri));
  return named.flatMap((uri = '') => {
    if (uri.startsWith('package:fic_hoard/')) return [`lib/${uri.slice('package:fic_hoard/'.length)}`];
    if (/^[a-z]+:/.test(uri)) return [];
    return [posix.normalize(posix.join(posix.dirname(file), uri))];
  });
}

/** The test files nearest to [file], given the text of every file of the package. */
export function nearestTests(file: string, texts: Map<string, string>): string[] {
  const importers = new Map<string, string[]>();
  for (const [from, text] of texts) for (const to of importsOf(from, text)) importers.set(to, [...(importers.get(to) ?? []), from]);
  const seen = new Set([file]);
  let frontier = [file];
  while (frontier.length) {
    const next = [...new Set(frontier.flatMap((f) => importers.get(f) ?? []))].filter((f) => !seen.has(f));
    const tests = next.filter((f) => f.endsWith('_test.dart'));
    if (tests.length) return tests.sort();
    for (const f of next) seen.add(f);
    frontier = next;
  }
  return [];
}
