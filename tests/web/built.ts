import { existsSync } from 'node:fs';
import { webDir } from './served.ts';

/** These tests are of the built app: without a build there is nothing to test, and that is said. */
export default function built(): void {
  if (!existsSync(`${webDir}/flutter_bootstrap.js`)) {
    throw new Error(`no web build at ${webDir}: run "flutter build web --no-web-resources-cdn" in apps/app first`);
  }
}
