import { createServer } from 'node:http';
import type { IncomingMessage, Server, ServerResponse } from 'node:http';

interface App {
  handle(req: Request, ip?: string): Promise<Response>;
}

const METHODS = new Set(['GET', 'HEAD', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS']);
const MAX_BYTES = 300 * 1024;

const refuse = (res: ServerResponse, status: number, code: string, message: string): void => {
  if (res.headersSent) return void res.destroy();
  res.writeHead(status, { 'content-type': 'application/json; charset=utf-8', connection: 'close' }).end(JSON.stringify({ error: { code, message } }));
};

/**
 * The client's address, for rate limits. Behind reverse proxies it is in X-Forwarded-For, and
 * only the entries the trusted proxies wrote can be believed: each proxy adds the address it
 * saw at the END of the list, and everything before those is whatever the client chose to send.
 * So with `hops` trusted proxies the address is the `hops`-th from the right.
 */
export function clientAddress(forwardedFor: string | undefined, socketAddress: string, hops: number): string {
  if (hops <= 0 || !forwardedFor) return socketAddress;
  const seen = forwardedFor.split(',').map((a) => a.trim()).filter(Boolean);
  return seen[Math.max(0, seen.length - hops)] ?? socketAddress;
}

/**
 * Serve an app over HTTP. Resolves once the server is listening (port 0 = any free port).
 * `trustProxy` is how many reverse proxies sit in front (true = one).
 */
export function listen(app: App, port: number, host: string, trustProxy: boolean | number = false): Promise<Server> {
  const hops = trustProxy === true ? 1 : Math.max(0, Math.floor(Number(trustProxy) || 0));

  const serve = async (req: IncomingMessage, res: ServerResponse): Promise<void> => {
    const method = req.method ?? 'GET';
    if (!METHODS.has(method)) return refuse(res, 405, 'method_not_allowed', 'Method not allowed.');
    const chunks: Buffer[] = [];
    let size = 0;
    for await (const c of req) {
      size += (c as Buffer).length;
      if (size > MAX_BYTES) return refuse(res, 413, 'too_large', 'Request body is too large.');
      chunks.push(c as Buffer);
    }
    const headers = new Headers();
    for (const [k, v] of Object.entries(req.headers)) if (typeof v === 'string') headers.set(k, v);
    const ip = clientAddress(headers.get('x-forwarded-for') ?? undefined, req.socket.remoteAddress ?? '', hops);
    // The Host header is the client's to choose and need not be a host at all; routing never uses it.
    const request = new Request(new URL(req.url ?? '/', 'http://server.invalid'), {
      method,
      headers,
      body: method === 'GET' || method === 'HEAD' ? undefined : Buffer.concat(chunks),
    });
    const response = await app.handle(request, ip);
    res.writeHead(response.status, Object.fromEntries(response.headers));
    res.end(Buffer.from(await response.arrayBuffer()));
  };

  const server = createServer((req, res) => {
    // Whatever arrives (a request cut off half way, a method or an address that is not HTTP as
    // this server knows it), the answer is a refusal for that one request. An error left to
    // escape here would end the whole process, for everyone.
    serve(req, res).catch((e: unknown) => {
      if ((e as { code?: string } | null)?.code !== 'ECONNRESET' && (e as Error | null)?.message !== 'aborted') console.error(e);
      refuse(res, 400, 'invalid', 'That request could not be read.');
    });
  });
  return new Promise((resolve) => server.listen(port, host, () => resolve(server)));
}
