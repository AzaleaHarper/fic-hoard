// The images the server's image is built on (the `FROM` lines of the Dockerfile), held at what
// their tags are today. A tag is moved whenever its image is built again: named by tag alone, a
// build from one checkout is of something else from one week to the next, and of whatever the
// tag was last pointed at. Named with its digest too, a base is what it was when it was written
// in, until this is run again:
//
//   node apps/server/tool/base-images.ts            says which tags have moved on; ends badly if any has
//   node apps/server/tool/base-images.ts --write    writes what they are today into the Dockerfile
//
// (A path after the flags names another Dockerfile than the one at the top of the repository.)
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

/** An image a Dockerfile is built on, and the digest it is held at there (null: at none). */
export type Base = { image: string; tag: string; digest: string | null };

// `FROM [--platform=…] image[:tag][@digest] [AS stage]`
const from = /^(FROM\s+(?:--\S+\s+)*)([^\s:@]+)(?::([^\s@]+))?(?:@(sha256:[0-9a-f]{64}))?(\s+AS\s+(\S+))?\s*$/i;

type Line = { text: string; before?: string; base?: Base; after?: string };

/** Each line, and for a `FROM` of an image (not of a stage named earlier, nor `scratch`) what it names. */
function lines(dockerfile: string): Line[] {
  const stages = new Set<string>();
  return dockerfile.split('\n').map((text) => {
    const found = from.exec(text);
    if (!found) return { text };
    const [, before, image, tag, digest, after, stage] = found;
    const named = image !== 'scratch' && !stages.has(image!.toLowerCase());
    if (stage) stages.add(stage.toLowerCase());
    if (!named) return { text };
    return { text, before, base: { image: image!, tag: tag ?? 'latest', digest: digest ?? null }, after: after ?? '' };
  });
}

/** The images `dockerfile` is built on, in its order: not the stages it names itself, not `scratch`. */
export function bases(dockerfile: string): Base[] {
  return lines(dockerfile).flatMap((line) => (line.base ? [line.base] : []));
}

/** `dockerfile` with each base held at the digest given for its `image:tag`; the rest as it was. */
export function held(dockerfile: string, digests: Map<string, string>): string {
  return lines(dockerfile)
    .map(({ text, before, base, after }) => {
      const digest = base && digests.get(`${base.image}:${base.tag}`);
      return digest ? `${before}${base.image}:${base.tag}@${digest}${after}` : text;
    })
    .join('\n');
}

/**
 * What `image:tag` is today on Docker Hub: the digest of the list of its images, one for every
 * kind of machine (the one digest that builds on any of them).
 */
export async function digestToday(image: string, tag: string, ask: typeof fetch = fetch): Promise<string> {
  const name = `${image}:${tag}`;
  if (image.includes('/')) throw new Error(`${name}: only Docker Hub's own images are looked up here`);
  const scope = new URLSearchParams({ service: 'registry.docker.io', scope: `repository:library/${image}:pull` });
  const let_in = await ask(`https://auth.docker.io/token?${scope}`);
  if (!let_in.ok) throw new Error(`${name}: Docker Hub gave no token (HTTP ${let_in.status})`);
  const { token } = (await let_in.json()) as { token: string };
  const answer = await ask(`https://registry-1.docker.io/v2/library/${image}/manifests/${tag}`, {
    method: 'HEAD',
    headers: {
      authorization: `Bearer ${token}`,
      accept: 'application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json',
    },
  });
  if (!answer.ok) throw new Error(`${name}: Docker Hub does not have it (HTTP ${answer.status})`);
  const digest = answer.headers.get('docker-content-digest');
  if (!digest) throw new Error(`${name}: Docker Hub answered with no digest`);
  return digest;
}

type Io = {
  read: (path: string) => string;
  write: (path: string, text: string) => void;
  today: (image: string, tag: string) => Promise<string>;
  say: (line: string) => void;
};

/** Runs as the command does; gives what the command ends with (0: every base is as its tag is today). */
export async function run(args: string[], io: Io): Promise<number> {
  const write = args.includes('--write');
  const path = args.find((arg) => !arg.startsWith('--')) ?? fileURLToPath(new URL('../../../Dockerfile', import.meta.url));
  const dockerfile = io.read(path);
  const now = new Map<string, string>();
  let behind = 0;
  for (const base of bases(dockerfile)) {
    const name = `${base.image}:${base.tag}`;
    // (A base named twice is asked about once, and said once.)
    if (now.has(name)) continue;
    const digest = await io.today(base.image, base.tag);
    now.set(name, digest);
    const all = bases(dockerfile).filter((each) => `${each.image}:${each.tag}` === name);
    if (all.every((each) => each.digest === digest)) {
      if (!write) io.say(`${name}: as its tag is today`);
      continue;
    }
    behind++;
    if (write) io.say(`${name}: now ${digest}`);
    else if (all.some((each) => each.digest === null)) io.say(`${name}: not held at what its tag is today, ${digest}`);
    else io.say(`${name}: its tag has moved on, to ${digest}`);
  }
  if (behind === 0) return 0;
  if (!write) {
    io.say('Write them in with --write, then build the image and try it.');
    return 1;
  }
  io.write(path, held(dockerfile, now));
  return 0;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  process.exitCode = await run(process.argv.slice(2), {
    read: (path) => readFileSync(path, 'utf8'),
    write: (path, text) => writeFileSync(path, text),
    today: digestToday,
    say: (line) => console.log(line),
  });
}
