import { builtWeb, isBuilt } from '../env/hoard.ts';

/** These tests are of the built app: without a build there is nothing to test, and that is said. */
export default function built(): void {
  if (!isBuilt()) throw new Error(`no web build at ${builtWeb}: run "flutter build web --no-web-resources-cdn" in apps/app first`);
}
