// `npm run env`: the test environment, for looking at the app by hand. A server of its own with
// an invented hoard, serving the app built for the browser if it has been built. Ctrl-C ends it
// and nothing remains.
//   npm run env                    this machine only, any free port
//   npm run env -- --port 8799     a port to remember
//   npm run env -- --lan           also reachable from the network (a phone, an emulator at 10.0.2.2)
//   npm run env -- --empty         no fics: the account of someone who has just arrived
//   npm run env -- --api-only      the server alone, even where the app has been built for the browser
//   npm run env -- --sites 8790    also invented pages standing in for the fic sites, at that port and
//                                  the two after it, for a test build of the app on a device (sites.ts)
//   npm run env -- --behind        with --sites: a server that has not heard of a new chapter those pages have
//   npm run env -- --hand 8799     also what a test on a device asks to have shared to the app, or
//                                  opened with it, from outside it (device.ts: through adb)
import { startHand } from './device.ts';
import { isBuilt, reader, readWeb, startHoard } from './hoard.ts';
import { seed, seedBehind, seedSample } from './seed.ts';
import { startSites } from './sites.ts';

const args = process.argv.slice(2);
const after = (flag: string) => (args.includes(flag) ? args[args.indexOf(flag) + 1] : undefined);
const port = Number(after('--port') ?? 0);
if (!Number.isInteger(port) || port < 0 || port > 65535) throw new Error('--port needs a port number');

// (With --behind, the server is one that last heard of any fic eight days ago: long enough for a phone to check the oldest.)
let daysBack = args.includes('--behind') ? 8 : 0;
const hoard = await startHoard({ now: () => new Date(Date.now() - daysBack * 86_400_000), port, host: args.includes('--lan') ? '0.0.0.0' : '127.0.0.1', web: isBuilt() && !args.includes('--api-only') ? readWeb() : undefined });
if (!args.includes('--empty')) await seed(hoard);
const sitesPort = Number(after('--sites') ?? 0);
if (!Number.isInteger(sitesPort) || sitesPort < 0 || sitesPort > 65533) throw new Error('--sites needs a port number');
const sites = args.includes('--sites') ? await startSites({ host: args.includes('--lan') ? '0.0.0.0' : '127.0.0.1', port: sitesPort }) : undefined;
// The fic those pages are of is in the hoard, part read: the way to them is the app's own.
if (sites) await (args.includes('--behind') ? seedBehind(hoard) : seedSample(hoard));
daysBack = 0;

const handPort = Number(after('--hand') ?? 0);
if (!Number.isInteger(handPort) || handPort < 0 || handPort > 65535) throw new Error('--hand needs a port number');
const hand = args.includes('--hand') ? await startHand({ port: handPort, sites }) : undefined;

console.log(`Fic Hoard test environment at ${hoard.origin}${args.includes('--lan') ? ' (and at this machine’s address on the network)' : ''}`);
console.log(`  sign in as "${reader.username}", password "${reader.password}"`);
console.log(isBuilt() && !args.includes('--api-only') ? '  serving the app built for the browser (apps/app/build/web)' : '  API only: build the app for the browser to have its pages too (bash apps/app/tool/build-web.sh)');
if (sites) console.log(`  invented fic pages for a test build of the app (10.0.2.2 is this machine, from an emulator):\n    --dart-define=STAND_INS=${sites.standIns(args.includes('--lan') ? '10.0.2.2' : undefined)}`);
if (hand) console.log(`  shares to the app on the device adb sees, and links opened with it: ${hand.origin}`);
console.log('  everything here is invented and kept in memory. Ctrl-C ends it.');

for (const signal of ['SIGINT', 'SIGTERM'] as const) process.once(signal, () => void Promise.all([hoard.close(), sites?.close(), hand?.close()]).then(() => process.exit(0)));
