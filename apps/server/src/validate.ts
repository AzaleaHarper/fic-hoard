import { adapterFor, resolve } from '@fic-hoard/core';
import type { Author, ListChoice, SeriesRef, WorkMeta, WorkRef } from '@fic-hoard/core';
import { bad } from './http.ts';

export function isObj(v: unknown): v is Record<string, unknown> {
  return typeof v === 'object' && v !== null && !Array.isArray(v);
}

export function str(v: unknown, name: string, max: number, min = 1): string {
  if (typeof v !== 'string') throw bad(`"${name}" must be text.`);
  const t = v.trim();
  if (t.length < min || t.length > max) throw bad(`"${name}" must be ${min}-${max} characters.`);
  return t;
}

export function optStr(v: unknown, name: string, max: number): string | undefined {
  return v === undefined || v === null || v === '' ? undefined : str(v, name, max);
}

export function int(v: unknown, name: string, min: number, max: number): number {
  if (typeof v !== 'number' || !Number.isInteger(v) || v < min || v > max) throw bad(`"${name}" must be a whole number from ${min} to ${max}.`);
  return v;
}

export function optInt(v: unknown, name: string, min: number, max: number): number | undefined {
  return v === undefined || v === null ? undefined : int(v, name, min, max);
}

export function oneOf<T extends string>(v: unknown, name: string, allowed: readonly T[]): T {
  if (typeof v !== 'string' || !allowed.includes(v as T)) throw bad(`"${name}" must be one of: ${allowed.join(', ')}.`);
  return v as T;
}

const ISO_DATE = /^\d{4}-\d{2}-\d{2}$/;
const ISO_TIME = /^\d{4}-\d{2}-\d{2}(T\d{2}:\d{2}(:\d{2}(\.\d{1,9})?)?(Z|[+-]\d{2}:?\d{2})?)?$/;

/**
 * A day a site gave for a fic. It has to be a real day (2026-02-31 is not), and not one that
 * has yet to come: the catalogue ignores any report older than the newest it holds, so a date
 * far in the future would shut out every true report after it.
 */
/** How far ahead of now a site's own date can be, its time zone allowed for. */
export const AHEAD_MS = 26 * 3_600_000;

function optDate(v: unknown, name: string, now: Date): string | undefined {
  if (v === undefined || v === null) return undefined;
  const t = typeof v === 'string' && ISO_DATE.test(v) ? Date.parse(`${v}T00:00:00Z`) : NaN;
  if (Number.isNaN(t) || new Date(t).toISOString().slice(0, 10) !== v || v < '1970-01-01') throw bad(`"${name}" must be a date like 2024-03-04.`);
  // Room for the sites' own time zones (the furthest ahead of UTC is 14 hours), and no more: a date
  // further ahead would let a report be held newer than every real one for days.
  if (t > now.getTime() + AHEAD_MS) throw bad(`"${name}" is a date that has not come yet.`);
  return v as string;
}

/** A site's code for one of what its form offers: a number, as its addresses take it. */
const CODE = /^[1-9]\d{0,11}$/;

/** What a site's form offers to narrow a list by: each a name (as the form writes it) and a code. */
export function choiceList(v: unknown, name: string, maxItems: number): ListChoice[] {
  if (!Array.isArray(v) || v.length > maxItems) throw bad(`"${name}" must be a list of at most ${maxItems}.`);
  return v.map((c: unknown, i) => {
    if (!isObj(c)) throw bad(`"${name}[${i}]" must be a name and a code.`);
    const code = str(c.code, `${name}[${i}].code`, 12);
    if (!CODE.test(code)) throw bad(`"${name}[${i}].code" must be a number of 1-12 digits, not starting with 0.`);
    return { name: str(c.name, `${name}[${i}].name`, 100), code };
  });
}

function strList(v: unknown, name: string, maxItems = 300, maxLen = 200): string[] {
  if (v === undefined || v === null) return [];
  if (!Array.isArray(v) || v.length > maxItems) throw bad(`"${name}" must be a list of at most ${maxItems} items.`);
  return v.map((x, i) => str(x, `${name}[${i}]`, maxLen));
}

function optUrl(v: unknown, name: string): string | undefined {
  const s = optStr(v, name, 500);
  if (s === undefined) return undefined;
  if (!/^https:\/\//.test(s)) throw bad(`"${name}" must be an https URL.`);
  return s;
}

/**
 * Identify a work from `{url}` or `{site, siteWorkId}`. The canonical URL always
 * comes from the site adapter, never from the caller.
 */
export function workRef(v: unknown, name = 'work'): WorkRef {
  if (!isObj(v)) throw bad(`"${name}" must be an object with "url", or "site" and "siteWorkId".`);
  if (v.url !== undefined) {
    const r = resolve(str(v.url, `${name}.url`, 2000));
    if (!r) throw bad(`"${name}.url" is not a work on a supported site.`);
    return r.ref;
  }
  const site = str(v.site, `${name}.site`, 20);
  const siteWorkId = str(v.siteWorkId, `${name}.siteWorkId`, 64);
  const adapter = adapterFor(site);
  const url = adapter?.workUrl(siteWorkId);
  if (!adapter || !url) throw bad(`"${name}" is not a work on a supported site.`);
  return { site: adapter.site, siteWorkId, url };
}

/**
 * Check and trim what a client says about a fic. Anything not listed here is dropped,
 * so fic text cannot be smuggled into the catalogue. The author's summary is kept, as
 * plain text of limited length.
 */
export function workMeta(v: unknown, name = 'meta', now: Date = new Date()): WorkMeta {
  if (!isObj(v)) throw bad(`"${name}" must be an object.`);
  const ref = workRef(v, name);
  const authors: Author[] = [];
  if (v.authors !== undefined) {
    if (!Array.isArray(v.authors) || v.authors.length > 50) throw bad(`"${name}.authors" must be a list.`);
    for (const a of v.authors) {
      if (!isObj(a)) throw bad(`"${name}.authors" entries must be objects.`);
      authors.push({ name: str(a.name, `${name}.authors.name`, 200), url: optUrl(a.url, `${name}.authors.url`) });
    }
  }
  const series: SeriesRef[] = [];
  if (v.series !== undefined) {
    if (!Array.isArray(v.series) || v.series.length > 50) throw bad(`"${name}.series" must be a list.`);
    for (const s of v.series) {
      if (!isObj(s)) throw bad(`"${name}.series" entries must be objects.`);
      series.push({ name: str(s.name, `${name}.series.name`, 300), url: optUrl(s.url, `${name}.series.url`), position: optInt(s.position, `${name}.series.position`, 1, 100_000) });
    }
  }
  const chaptersPosted = optInt(v.chaptersPosted, `${name}.chaptersPosted`, 0, 100_000);
  const chaptersPlanned = v.chaptersPlanned === null ? null : optInt(v.chaptersPlanned, `${name}.chaptersPlanned`, 1, 100_000);
  return {
    ...ref,
    title: str(v.title, `${name}.title`, 500),
    authors,
    fandoms: strList(v.fandoms, `${name}.fandoms`),
    relationships: strList(v.relationships, `${name}.relationships`),
    characters: strList(v.characters, `${name}.characters`),
    tags: strList(v.tags, `${name}.tags`),
    warnings: strList(v.warnings, `${name}.warnings`),
    categories: strList(v.categories, `${name}.categories`),
    rating: optStr(v.rating, `${name}.rating`, 100),
    language: optStr(v.language, `${name}.language`, 100),
    summary: optStr(v.summary, `${name}.summary`, 5000),
    words: optInt(v.words, `${name}.words`, 0, 1_000_000_000),
    ...(v.wordsRounded === true ? { wordsRounded: true } : {}),
    chaptersPosted,
    chaptersPlanned,
    complete: v.complete === true,
    publishedAt: optDate(v.publishedAt, `${name}.publishedAt`, now),
    updatedAt: optDate(v.updatedAt, `${name}.updatedAt`, now),
    series,
    // How many readers liked, followed, commented on and read it, as its site counts them.
    ...Object.fromEntries(
      (['likes', 'follows', 'comments', 'hits'] as const).flatMap((key) => {
        const n = optInt(v[key], `${name}.${key}`, 0, 10_000_000_000);
        return n === undefined ? [] : [[key, n]];
      }),
    ),
  };
}

/** An event time from a client: ISO timestamp, never in the future. Falls back to now. */
export function eventTime(v: unknown, now: Date): string {
  if (v === undefined || v === null) return now.toISOString();
  if (typeof v !== 'string' || !ISO_TIME.test(v)) throw bad('"at" must be an ISO timestamp, like 2024-03-04T05:06:07Z.');
  const t = Date.parse(v);
  if (Number.isNaN(t) || t < Date.UTC(2000, 0, 1)) throw bad('"at" must be an ISO timestamp, like 2024-03-04T05:06:07Z.');
  return new Date(Math.min(t, now.getTime())).toISOString();
}
