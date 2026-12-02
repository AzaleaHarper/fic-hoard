/**
 * Stand-ins for the fic sites, at the sites' own addresses.
 *
 * A userscript manager runs the script only on the addresses its header names
 * (https://archiveofourown.org/...). So the sample pages are served over HTTPS
 * under those names, by a server on this machine, and the browser under test
 * is given a proxy that sends every fic-site name there and refuses everything
 * else: no test here can reach the real sites, or anything on the internet.
 *
 * The certificate is made for the run and signed by nobody. The browser is
 * started to accept it (it is a test browser with a throwaway profile).
 */
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync } from 'node:fs';
import { createServer as createHttp, type Server } from 'node:http';
import { createServer as createHttps } from 'node:https';
import { connect, type AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

/** For each site name, which sample page answers which path. */
export type Pages = Record<string, Record<string, string>>;

export interface Sites {
  /** `host:port` of the proxy to give the browser. */
  proxy: string;
  /** Every request the stand-ins answered, as `name path`. */
  seen: string[];
  /** Names that were asked for and refused: a test that goes elsewhere is found out here. */
  refused: string[];
  close(): void;
}

const listening = (server: Server) => new Promise<number>((resolve) => server.listen(0, '127.0.0.1', () => resolve((server.address() as AddressInfo).port)));

export async function startSites(fixtures: string, pages: Pages): Promise<Sites> {
  const dir = mkdtempSync(join(tmpdir(), 'fic-sites-'));
  const names = Object.keys(pages);
  execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '2', '-subj', '/CN=fic-hoard-test-sites',
    '-addext', `subjectAltName=${names.map((n) => `DNS:${n}`).join(',')}`, '-keyout', join(dir, 'key.pem'), '-out', join(dir, 'cert.pem')], { stdio: 'ignore' });

  const seen: string[] = [];
  const refused: string[] = [];
  const site = createHttps({ key: readFileSync(join(dir, 'key.pem')), cert: readFileSync(join(dir, 'cert.pem')) }, (req, res) => {
    const name = (req.headers.host ?? '').split(':')[0] ?? '';
    const path = new URL(req.url ?? '/', 'https://x').pathname;
    const file = pages[name]?.[path];
    seen.push(`${name} ${path}`);
    if (!file) {
      res.writeHead(404, { 'content-type': 'text/plain; charset=utf-8' }).end('This page is not one of the sample pages.');
      return;
    }
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' }).end(readFileSync(join(fixtures, file)));
  });
  const sitePort = await listening(site);

  // The proxy. A browser asks it for a tunnel to "archiveofourown.org:443"; it gets one to the stand-in.
  const proxy = createHttp((req, res) => {
    refused.push(req.url ?? '');
    res.writeHead(502, { 'content-type': 'text/plain; charset=utf-8' }).end('Tests do not go to the internet.');
  });
  proxy.on('connect', (req, client) => {
    const [name = '', port] = (req.url ?? '').split(':');
    if (port !== '443' || !names.includes(name)) {
      refused.push(req.url ?? '');
      client.end('HTTP/1.1 502 Bad Gateway\r\n\r\n');
      return;
    }
    const onward = connect(sitePort, '127.0.0.1', () => {
      client.write('HTTP/1.1 200 Connection Established\r\n\r\n');
      onward.pipe(client);
      client.pipe(onward);
    });
    onward.on('error', () => client.destroy());
    client.on('error', () => onward.destroy());
  });
  const proxyPort = await listening(proxy);

  return {
    proxy: `127.0.0.1:${proxyPort}`,
    seen,
    refused,
    close() {
      site.close();
      proxy.close();
      site.closeAllConnections();
      proxy.closeAllConnections();
    },
  };
}
