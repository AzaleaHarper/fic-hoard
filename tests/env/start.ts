// `npm run env`: the test environment, for looking at the app by hand. A server of its own with
// an invented hoard, serving the app built for the browser if it has been built. Ctrl-C ends it
// and nothing remains.
//   npm run env                    this machine only, any free port
//   npm run env -- --port 8799     a port to remember
//   npm run env -- --lan           also reachable from the network (a phone, an emulator at 10.0.2.2)
//   npm run env -- --empty         no fics: the account of someone who has just arrived
import { isBuilt, reader, readWeb, startHoard } from './hoard.ts';
import { seed } from './seed.ts';

const args = process.argv.slice(2);
const after = (flag: string) => (args.includes(flag) ? args[args.indexOf(flag) + 1] : undefined);
const port = Number(after('--port') ?? 0);
if (!Number.isInteger(port) || port < 0 || port > 65535) throw new Error('--port needs a port number');

const hoard = await startHoard({ port, host: args.includes('--lan') ? '0.0.0.0' : '127.0.0.1', web: isBuilt() ? readWeb() : undefined });
if (!args.includes('--empty')) await seed(hoard);

console.log(`Fic Hoard test environment at ${hoard.origin}${args.includes('--lan') ? ' (and at this machine’s address on the network)' : ''}`);
console.log(`  sign in as "${reader.username}", password "${reader.password}"`);
console.log(isBuilt() ? '  serving the app built for the browser (apps/app/build/web)' : '  API only: build the app for the browser to have its pages too (flutter build web --no-web-resources-cdn in apps/app)');
console.log('  everything here is invented and kept in memory. Ctrl-C ends it.');

for (const signal of ['SIGINT', 'SIGTERM'] as const) process.once(signal, () => void hoard.close().then(() => process.exit(0)));
