// What a test on a device cannot do from inside the app, done for it from outside: something
// shared to the app from another app, a link opened with it, and a look at a file of settings
// the app before this one kept. A test of the app asks here (`POST /share`, `POST /open`,
// `POST /kept`, with the text, the link or the file's name as the body), and then waits for what
// the app shows, or reads the answer. Asked through adb, of the one device adb sees; this machine only.
//
// And one thing asked of the environment itself: which pages of a fic site's stand-in were asked
// for by a browser signed in there (`POST /signed-in`, with the site's host), as JSON.
import { execFile } from 'node:child_process';
import { createServer } from 'node:http';
import type { AddressInfo } from 'node:net';

/** The app, and the one screen of it that other apps reach. */
const app = 'app.fichoard/.MainActivity';

/** [said] as one word of a command typed on the device: adb hands what it is given to a shell there. */
const quoted = (said: string): string => `'${said.replaceAll("'", `'\\''`)}'`;

/** What adb is asked, for [what] to happen with [said]. Null: nothing here does that, or not with that. */
export function asked(what: string, said: string): string[] | null {
  // (A line, of the letters a link or a share's words are written in.)
  if (said.length < 1 || said.length > 2000 || /[\u0000-\u001f\u007f]/.test(said)) return null;
  switch (what) {
    case 'share':
      return ['shell', 'am', 'start', '-W', '-n', app, '-a', 'android.intent.action.SEND', '-t', 'text/plain', '--es', 'android.intent.extra.TEXT', quoted(said)];
    case 'open':
      if (!/^https:\/\/\S+$/.test(said)) return null;
      return ['shell', 'am', 'start', '-W', '-n', app, '-a', 'android.intent.action.VIEW', '-d', quoted(said)];
    case 'kept':
      // (Only in a build made for testing does Android let anything but the app read these.)
      if (!/^[a-z]{1,40}$/.test(said)) return null;
      return ['shell', 'run-as', 'app.fichoard', 'cat', `shared_prefs/${said}.xml`];
    default:
      return null;
  }
}

export interface Hand {
  origin: string;
  close(): Promise<void>;
}

/** Starts it. [run] is what runs adb (a test gives its own); [sites] are the fic sites' stand-ins, where there are any. */
export async function startHand({ port = 0, run = adb, sites }: { port?: number; run?: (args: string[]) => Promise<string>; sites?: { signedIn: string[] } } = {}): Promise<Hand> {
  const server = createServer((request, response) => {
    const chunks: Buffer[] = [];
    request.on('data', (chunk: Buffer) => chunks.push(chunk));
    request.on('end', () => {
      const said = Buffer.concat(chunks).toString('utf8');
      if (request.method === 'POST' && request.url === '/signed-in' && sites) {
        const paths = sites.signedIn.filter((page) => page.startsWith(`${said} `)).map((page) => page.slice(said.length + 1));
        response.writeHead(200, { 'content-type': 'application/json; charset=utf-8' }).end(JSON.stringify(paths));
        return;
      }
      const args = request.method === 'POST' ? asked((request.url ?? '').slice(1), said) : null;
      if (!args) {
        response.writeHead(400, { 'content-type': 'text/plain; charset=utf-8' }).end('Not something done here.');
        return;
      }
      run(args).then(
        (out) => response.writeHead(200, { 'content-type': 'text/plain; charset=utf-8' }).end(out),
        (error: unknown) => response.writeHead(500, { 'content-type': 'text/plain; charset=utf-8' }).end(String(error)),
      );
    });
  });
  await new Promise<void>((resolve, reject) => {
    server.once('error', reject);
    server.listen(port, '127.0.0.1', resolve);
  });
  return {
    origin: `http://127.0.0.1:${(server.address() as AddressInfo).port}`,
    close: () => new Promise<void>((resolve) => {
      server.close(() => resolve());
      server.closeAllConnections();
    }),
  };
}

function adb(args: string[]): Promise<string> {
  return new Promise((resolve, reject) => {
    execFile('adb', args, { timeout: 30_000 }, (error, stdout, stderr) => {
      // (`am start` says what went wrong and still ends well.)
      if (error || /^Error/m.test(stdout + stderr)) reject(new Error(`adb ${args.join(' ')}: ${error?.message ?? ''} ${stdout} ${stderr}`));
      else resolve(stdout);
    });
  });
}
