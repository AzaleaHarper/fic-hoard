import { createServer } from 'node:http';
import type { Server } from 'node:http';

interface App {
  handle(req: Request, ip?: string): Promise<Response>;
}

/** Serve an app over HTTP. Resolves once the server is listening (port 0 = any free port). */
export function listen(app: App, port: number, host: string, trustProxy = false): Promise<Server> {
  const server = createServer(async (req, res) => {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const c of req) {
    size += (c as Buffer).length;
    if (size > 300 * 1024) {
      res.writeHead(413).end();
      return;
    }
    chunks.push(c as Buffer);
  }
  const headers = new Headers();
  for (const [k, v] of Object.entries(req.headers)) if (typeof v === 'string') headers.set(k, v);
  const forwarded = trustProxy ? headers.get('x-forwarded-for')?.split(',')[0]?.trim() : undefined;
  const ip = forwarded || req.socket.remoteAddress || '';
  const method = req.method ?? 'GET';
  const request = new Request(`http://${req.headers.host ?? 'localhost'}${req.url ?? '/'}`, {
    method,
    headers,
    body: method === 'GET' || method === 'HEAD' ? undefined : Buffer.concat(chunks),
  });
  const response = await app.handle(request, ip);
  res.writeHead(response.status, Object.fromEntries(response.headers));
  res.end(Buffer.from(await response.arrayBuffer()));
});
  return new Promise((resolve) => server.listen(port, host, () => resolve(server)));
}
