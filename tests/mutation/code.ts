// What each tool mutates, and the app's files with the test files that judge them: the same for
// `npm run mutate` (mutate.ts) and for the run over the whole codebase (full-run.ts).
import { readdirSync, readFileSync } from 'node:fs';
import { nearestTests } from './app-tests.ts';

export const root = new URL('../../', import.meta.url).pathname;
/** What is mutated: the code the tap runner's test files run (stryker.config.json), and the app's. */
export const server = ['apps/server/src', 'packages/core/src', 'apps/server/tool/base-images.ts', 'apps/server/tool/release-notes.ts'];
export const appCode = 'apps/app/lib';
export const app = `${root}apps/app/`;

export const isServer = (file: string) => file.endsWith('.ts') && !file.endsWith('.test.ts') && server.some((c) => file === c || file.startsWith(`${c}/`));
// (Not what a generator writes: lib/generated, *.g.dart, *.freezed.dart.)
export const isApp = (file: string) => file.startsWith(`${appCode}/`) && file.endsWith('.dart') && !/\.(g|freezed)\.dart$/.test(file) && !file.startsWith(`${appCode}/generated/`);

/** The text of every Dart file of the app's lib and test, by its path in the package (lib/…, test/…). */
export function packageTexts(): Map<string, string> {
  const texts = new Map<string, string>();
  for (const dir of ['lib', 'test']) {
    for (const name of readdirSync(`${app}${dir}`, { recursive: true, encoding: 'utf8' })) {
      if (name.endsWith('.dart')) texts.set(`${dir}/${name}`, readFileSync(`${app}${dir}/${name}`, 'utf8'));
    }
  }
  return texts;
}

/** A file of the app, as a path in the package, and the test files that judge its mutants. */
export interface Target {
  file: string;
  tests: string[];
}

/** [files] of the app (paths in the repository), each with its nearest test files (app-tests.ts). */
export function targetsOf(files: string[], texts: Map<string, string>): Target[] {
  return files.map((file) => {
    const inApp = file.slice('apps/app/'.length);
    return { file: inApp, tests: nearestTests(inApp, texts) };
  });
}
