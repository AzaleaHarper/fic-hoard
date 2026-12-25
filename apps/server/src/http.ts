/** A tiny router over the web-standard Request / Response, so the app is testable without sockets. */

export class HttpError extends Error {
  status: number;
  code: string;
  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

export const bad = (message: string) => new HttpError(400, 'invalid', message);
export const notFound = (what = 'Not found') => new HttpError(404, 'not_found', what);

export interface Ctx<U> {
  req: Request;
  url: URL;
  params: Record<string, string>;
  /** Parsed JSON body ({} when there is none). */
  body: Record<string, unknown>;
  /** Client address, for rate limits. Never stored as it is: after a sign-in, a scrambled note of it is kept for a while (places.ts). */
  ip: string;
  /** Present on routes registered with auth. */
  user: U;
}

type Handler<U> = (ctx: Ctx<U>) => unknown;

interface Route<U> {
  method: string;
  parts: string[];
  auth: boolean;
  handler: Handler<U>;
}

/** The longest request body taken, in characters. (docs/API.md says it too: a test holds the two together.) */
export const MAX_BODY = 256 * 1024;

const CORS = {
  // The API is authenticated by bearer token only (no cookies), so any origin may call it.
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, content-type',
  'access-control-allow-methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'access-control-max-age': '86400',
};

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', ...CORS },
  });
}

export class Router<U> {
  private routes: Route<U>[] = [];
  private authenticate: (req: Request) => U | null;

  constructor(authenticate: (req: Request) => U | null) {
    this.authenticate = authenticate;
  }

  /** Register a route. `path` segments starting with ":" are parameters. */
  on(method: string, path: string, handler: Handler<U>, opts: { auth?: boolean } = {}): void {
    this.routes.push({ method, parts: path.split('/').filter(Boolean), auth: opts.auth ?? true, handler });
  }

  async handle(req: Request, ip = ''): Promise<Response> {
    try {
      if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
      const url = new URL(req.url);
      const parts = url.pathname.split('/').filter(Boolean);
      let pathMatched = false;
      for (const r of this.routes) {
        const params = match(r.parts, parts);
        if (!params) continue;
        pathMatched = true;
        if (r.method !== req.method) continue;
        const user = r.auth ? this.authenticate(req) : null;
        if (r.auth && !user) throw new HttpError(401, 'unauthorized', 'Sign in, or send a valid API token.');
        const body = await readBody(req);
        const out = await r.handler({ req, url, params, body, ip, user: user as U });
        if (out instanceof Response) return out;
        return out === undefined ? new Response(null, { status: 204, headers: CORS }) : json(out);
      }
      throw pathMatched ? new HttpError(405, 'method_not_allowed', 'Method not allowed.') : notFound();
    } catch (e) {
      if (e instanceof HttpError) return json({ error: { code: e.code, message: e.message } }, e.status);
      console.error(e);
      return json({ error: { code: 'internal', message: 'Something went wrong.' } }, 500);
    }
  }
}

function match(pattern: string[], actual: string[]): Record<string, string> | null {
  if (pattern.length !== actual.length) return null;
  const params: Record<string, string> = {};
  for (let i = 0; i < pattern.length; i++) {
    const p = pattern[i]!;
    const a = actual[i]!;
    if (p.startsWith(':')) {
      try {
        params[p.slice(1)] = decodeURIComponent(a);
      } catch {
        return null;
      }
    } else if (p !== a) return null;
  }
  return params;
}

async function readBody(req: Request): Promise<Record<string, unknown>> {
  if (req.method === 'GET' || req.method === 'HEAD') return {};
  const text = await req.text();
  if (text.length > MAX_BODY) throw new HttpError(413, 'too_large', 'Request body is too large.');
  if (!text.trim()) return {};
  let parsed: unknown;
  try {
    parsed = JSON.parse(text);
  } catch {
    throw bad('The request body is not valid JSON.');
  }
  if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) throw bad('The request body must be a JSON object.');
  return parsed as Record<string, unknown>;
}

/** Fixed-window limiter held in memory: enough to blunt password guessing and signup floods. */
export class RateLimiter {
  private hits = new Map<string, { count: number; resetAt: number }>();
  private limit: number;
  private windowMs: number;
  private said: string;

  constructor(limit: number, windowMs: number, said = 'Too many attempts. Try again later.') {
    this.limit = limit;
    this.windowMs = windowMs;
    this.said = said;
  }

  /** Count one attempt for `key`; throws 429 when over the limit. */
  hit(key: string, nowMs: number): void {
    const cur = this.hits.get(key);
    if (!cur || cur.resetAt <= nowMs) {
      if (this.hits.size >= RateLimiter.MAX_KEYS) this.makeRoom(nowMs);
      this.hits.delete(key); // so that the newest window is also the last in the map's order
      this.hits.set(key, { count: 1, resetAt: nowMs + this.windowMs });
      return;
    }
    if (++cur.count > this.limit) throw this.refusal();
  }

  /** Whether `key` has used its attempts up: one more counted would be refused. Counts nothing. */
  spent(key: string, nowMs: number): boolean {
    const cur = this.hits.get(key);
    return cur !== undefined && cur.resetAt > nowMs && cur.count >= this.limit;
  }

  /** What an attempt over the limit is refused with. */
  refusal(): HttpError {
    return new HttpError(429, 'rate_limited', this.said);
  }

  static MAX_KEYS = 50_000;

  /**
   * Bound memory under a flood without forgetting who is being limited: windows that have run
   * out go first, and only if that is not enough, the oldest tenth of the rest. (Emptying the
   * whole map, as this once did, let a flood of junk keys wipe a guesser's own count.)
   */
  private makeRoom(nowMs: number): void {
    for (const [k, v] of this.hits) if (v.resetAt <= nowMs) this.hits.delete(k);
    if (this.hits.size < RateLimiter.MAX_KEYS) return;
    let drop = Math.ceil(RateLimiter.MAX_KEYS / 10);
    for (const [k, v] of this.hits) {
      if (drop-- <= 0) break;
      if (v.count <= this.limit) this.hits.delete(k); // a key already over its limit stays limited
    }
  }
}
