import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

export const contentScript = fileURLToPath(new URL('../../packages/content/dist/content.test.js', import.meta.url));
/** What the app carries to read a fic site's page with: built from the same sources, and committed. */
export const pageReader = fileURLToPath(new URL('../../apps/app/assets/reader-page.js', import.meta.url));

/** These tests are of the built scripts: without a build there is nothing to test, and that is said. */
export default function built(): void {
  for (const file of [contentScript, pageReader]) {
    if (!existsSync(file)) throw new Error(`${file} is not built: run "npm run build" first`);
  }
}
