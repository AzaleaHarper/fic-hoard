#!/usr/bin/env python3
"""An example Fic Hoard bridge: Kobo reading progress, by way of calibre-web.

A bridge is any small program that tells a Fic Hoard server about reading that
happened somewhere else, using a token made on the Account screen. This one is
for people who put fanfiction on a Kobo with calibre-web's Kobo sync:

  Kobo  --sync-->  calibre-web  --this script-->  Fic Hoard

It reads two databases on the machine it runs on and calls four API routes:
POST /v1/progress and PUT /v1/library always, PUT /v1/library/:site/:id/place
when a book has a place inside a chapter, and GET /v1/library only when
FICHOARD_WANTED_CMD is set. Python 3.9 or newer, no packages needed.
See README.md beside this file for setup, and for exactly what is sent.

  kobo_bridge.py          report what changed since the last run
  kobo_bridge.py --all    report everything again (harmless: reports are idempotent)
  kobo_bridge.py --dry    print what would be sent, and send nothing

Settings (environment variables):
  FICHOARD_URL          your server, e.g. https://fichoard.example.org
  FICHOARD_TOKEN        a device token from Account > Devices and bridges
  FICHOARD_TOKEN_FILE   ...or a file holding it (first line)
  CALIBRE_WEB_DB        calibre-web's app.db
  CALIBRE_LIBRARY_DB    the calibre library's metadata.db
  CALIBRE_WEB_USER      the calibre-web user whose Kobo it is
  FANFICFARE_META       glob of FanFicFare's metadata files, e.g. /books/meta/*.json
  BRIDGE_STATE          where to remember what was sent (default ./kobo-bridge-state.json)
  FICHOARD_WANTED_CMD   optional: a command run with a fic's address as its one argument,
                        for each fic on your To read or Reading shelf (or on Waiting, once
                        complete) that calibre does not have yet. Use it to hand the fic
                        to whatever fetches your books.

Exit status 1 when any report failed.
"""
import glob
import html
import json
import os
import re
import shlex
import sqlite3
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from html.parser import HTMLParser
from pathlib import Path

SITES = {"archiveofourown.org": "ao3", "fanfiction.net": "ffn"}
WANTED_PER_RUN = 5          # fics handed over per run
WANTED_RETRY_S = 24 * 3600  # ask again if one still has not arrived after a day...
WANTED_TRIES = 3            # ...at most this many times
WANTED_CMD_TIMEOUT_S = 120  # a hand-over command that hangs must not hold every later run
LIST_MAX, ITEM_MAX = 300, 200  # the server's limits for a list of tags and for one tag...
TITLE_MAX, NAME_MAX, AUTHORS_MAX, WORD_MAX = 500, 200, 50, 100  # ...a title, an author's name, how many authors, a rating or language
# How a fic's details are read from FanFicFare's file. A change to it sends every fic once more,
# so details an older bridge sent wrongly are put right without anyone running --all.
DETAILS = 2
# A fic's address, written here from which fic it is.
ADDRESS = {"ao3": "https://archiveofourown.org/works/{}", "ffn": "https://www.fanfiction.net/s/{}/1/"}


def setting(name, default=None):
    value = os.environ.get(name, default)
    if not value:
        sys.exit(f"{name} is not set. See the top of this file.")
    return value


def log(msg):
    print(time.strftime("%Y-%m-%dT%H:%M:%S%z"), msg, flush=True)


def token():
    if os.environ.get("FICHOARD_TOKEN"):
        return os.environ["FICHOARD_TOKEN"].strip()
    with open(setting("FICHOARD_TOKEN_FILE"), encoding="utf-8") as f:
        return f.readline().strip()


def work_key(url):
    """(site, id) for a fic address on a site Fic Hoard supports, else None."""
    m = re.match(r"https?://(?:www\.|m\.)?([^/]+)/(?:works|s)/(\d+)", url or "")
    site = SITES.get(m.group(1)) if m else None
    return (site, m.group(2)) if site else None


def units(text):
    """How long the server takes `text` to be. It counts as a browser does, so an emoji is two."""
    return len(text.encode("utf-16-le")) // 2


def cut(text, limit):
    """`text` in at most `limit` of the units the server counts, and never half a character."""
    out, used = [], 0
    for ch in text:
        used += 2 if ord(ch) > 0xFFFF else 1
        if used > limit:
            break
        out.append(ch)
    return "".join(out).strip()


def said(value):
    """A title, name or tag as its site shows it. FanFicFare's file holds them as HTML text:
    "A &amp; B" for "A & B"."""
    return html.unescape(str(value or "")).strip()


def split(v):
    return [t for t in (said(x) for x in str(v or "").split(",")) if t]


class _Text(HTMLParser):
    """HTML to plain text: paragraphs become blank lines, line breaks stay."""

    def __init__(self):
        super().__init__()
        self.parts = []

    def handle_starttag(self, tag, attrs):
        if tag == "br":
            self.parts.append("\n")
        elif tag in ("p", "div", "li", "blockquote"):
            self.parts.append("\n\n")

    def handle_endtag(self, tag):
        if tag in ("p", "div", "li", "blockquote"):
            self.parts.append("\n\n")

    def handle_data(self, data):
        self.parts.append(re.sub(r"\s+", " ", data))


def plain(html, limit=3000):
    p = _Text()
    p.feed(html or "")
    text = re.sub(r"\n{3,}", "\n\n", re.sub(r" *\n *", "\n", "".join(p.parts))).strip()
    return text if units(text) <= limit else cut(text, limit - 1) + "…"


def story_details():
    """{(site, id): (what Fic Hoard may know about the fic, chapters in this copy, file time)}.

    Built from FanFicFare's metadata file (`fanficfare --json-meta-file`). ONLY the fields
    named here are ever sent. FanFicFare's file can also hold things about YOU (whether you
    bookmarked or marked the fic, your bookmark notes): none of that is read.
    """
    out = {}
    for f in glob.glob(setting("FANFICFARE_META")):
        try:
            with open(f, encoding="utf-8") as fh:
                d = json.load(fh)
        except (OSError, ValueError):
            continue
        key = work_key(d.get("storyUrl"))
        chapters = int(re.sub(r"\D", "", str(d.get("numChapters") or "")) or 0)
        title = cut(said(d.get("title")), TITLE_MAX)
        if not key or not title or not chapters:
            continue
        complete = d.get("status") == "Completed"
        meta = {
            "site": key[0], "siteWorkId": key[1], "title": title,
            "authors": [{"name": n} for n in (cut(a, NAME_MAX) for a in split(d.get("author"))) if n][:AUTHORS_MAX],
            "fandoms": split(d.get("category")),
            "relationships": split(d.get("ships")),
            "characters": split(d.get("characters")),
            # FanFiction.Net has genres only; AO3's "genre" repeats category + ships, so use its free-form tags.
            "tags": split(d.get("freeformtags") if key[0] == "ao3" else d.get("genre")),
            "warnings": split(d.get("warnings")),
            "chaptersPosted": chapters,
            "complete": complete,
        }
        # A finished fic has as many chapters as it will ever have. For one still being written the
        # file does not say how many are planned, so nothing is said: the server keeps what it knows.
        if complete:
            meta["chaptersPlanned"] = chapters
        for k in ("fandoms", "relationships", "characters", "tags", "warnings"):
            meta[k] = [t for t in (cut(t, ITEM_MAX) for t in meta[k]) if t][:LIST_MAX]
        for k, src in (("rating", "rating"), ("language", "language")):
            word = cut(said(d.get(src)), WORD_MAX)
            if word:
                meta[k] = word
        summary = plain(d.get("description"))
        if summary:
            meta["summary"] = summary
        words = re.sub(r"\D", "", str(d.get("numWords") or ""))
        if words:
            meta["words"] = int(words)
        for k, src in (("updatedAt", "dateUpdated"), ("publishedAt", "datePublished")):
            m = re.match(r"\d{4}-\d{2}-\d{2}", d.get(src) or "")
            if m:
                meta[k] = m.group(0)
        out[key] = (meta, chapters, int(os.path.getmtime(f)))
    return out


def calibre_books():
    """{calibre book id: (site, id)} for every book whose `url` identifier is a fic address."""
    db = sqlite3.connect(f"file:{setting('CALIBRE_LIBRARY_DB')}?mode=ro", uri=True)
    books = {b: work_key(u) for b, u in db.execute("SELECT book, val FROM identifiers WHERE type = 'url'")}
    db.close()
    return {b: k for b, k in books.items() if k}


# FanFicFare writes chapter N of a fic as its own file, OEBPS/file000N.xhtml.
CHAPTER_FILE = re.compile(r"(?:^|/)file(\d{4})\.xhtml$")


def place_in(source, percent, chapters):
    """Where in the fic the Kobo has the reader: (chapter, fraction through it), or None.

    The Kobo says which file of the book it is in and how far through that file. In a copy
    FanFicFare made, a file is a chapter; anything else (the title page, a book some other
    tool made) says nothing about a chapter, and nothing is sent."""
    m = CHAPTER_FILE.search(source or "")
    if not m or percent is None:
        return None
    chapter = int(m.group(1))
    if not 1 <= chapter <= chapters:
        return None
    return chapter, max(0.0, min(1.0, percent / 100))


def kobo_rows():
    """[(site, id), percent or None, last synced, read status, (file, percent through it) or None]
    for every such book."""
    books = calibre_books()
    if not books:
        return []
    app = sqlite3.connect(f"file:{setting('CALIBRE_WEB_DB')}?mode=ro", uri=True)
    row = app.execute("SELECT id FROM user WHERE name = ?", (setting("CALIBRE_WEB_USER"),)).fetchone()
    if not row:
        sys.exit("CALIBRE_WEB_USER: calibre-web has no user of that name.")
    user = row[0]
    marks = ",".join("?" * len(books))
    # Where in the book, file and all: calibre-web keeps it beside the percentage (older ones do not).
    columns = {r[1] for r in app.execute("PRAGMA table_info(kobo_bookmark)")}
    within = "b.location_source, b.content_source_progress_percent" if {"location_source", "content_source_progress_percent"} <= columns else "NULL, NULL"
    progress = {
        b: (pct, mod, None if source is None else (source, through))
        for b, pct, mod, source, through in app.execute(
            f"SELECT rs.book_id, b.progress_percent, rs.last_modified, {within} FROM kobo_reading_state rs "
            "JOIN kobo_bookmark b ON b.kobo_reading_state_id = rs.id "
            f"WHERE rs.user_id = ? AND rs.book_id IN ({marks})", (user, *books))
    }
    # calibre-web read_status: 0 unread, 1 finished, 2 in progress
    status = dict(app.execute(f"SELECT book_id, read_status FROM book_read_link WHERE user_id = ? AND book_id IN ({marks})", (user, *books)))
    app.close()
    return [(key, *progress.get(b, (None, None, None))[:2], status.get(b, 0), progress.get(b, (None, None, None))[2]) for b, key in books.items()]


class Refused(RuntimeError):
    """The server would not take what was sent, and sending the same again will not change that."""


def call(tok, method, path, body=None):
    req = urllib.request.Request(setting("FICHOARD_URL").rstrip("/") + "/v1" + path, data=None if body is None else json.dumps(body).encode(),
                                 method=method, headers={"content-type": "application/json", "authorization": f"Bearer {tok}"})
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        raise (Refused if e.code == 400 else RuntimeError)(f"HTTP {e.code}: {e.read().decode(errors='replace')[:200]}") from None
    except ValueError:
        # A proxy's own page (a sign-in wall, "service unavailable") arrives as 200 and is not JSON.
        raise RuntimeError("the answer was not from a Fic Hoard server (not JSON)") from None


def iso(mod):
    """calibre-web stores UTC as 'YYYY-MM-DD HH:MM:SS.ffffff'."""
    m = re.match(r"(\d{4}-\d{2}-\d{2})[ T](\d{2}:\d{2}:\d{2})", mod or "")
    return f"{m.group(1)}T{m.group(2)}Z" if m else None


def wants_a_copy(entry):
    """To read / Reading: yes. Waiting: once the fic is complete. Finished / Dropped: no."""
    return entry["status"] in ("to_read", "reading") or (entry["status"] == "waiting" and entry["work"]["complete"])


def hand_over_wanted(tok, state, dry):
    """Run FICHOARD_WANTED_CMD for hoarded fics that calibre does not have."""
    cmd = shlex.split(os.environ["FICHOARD_WANTED_CMD"])
    have = set(calibre_books().values())
    asked = state.setdefault("pull", {})
    now = int(time.time())
    sent = failed = 0
    for entry in call(tok, "GET", "/library")["entries"]:
        w = entry["work"]
        key = (w["site"], w["siteWorkId"])
        name = f"{key[0]}:{key[1]}"
        if key in have:
            asked.pop(name, None)  # it arrived
            continue
        if not wants_a_copy(entry) or sent >= WANTED_PER_RUN:
            continue
        last = asked.get(name, {"at": 0, "tries": 0})
        if last["tries"] >= WANTED_TRIES or now - last["at"] < WANTED_RETRY_S:
            continue
        if dry:
            log(f"DRY would hand over {name} ({w['title'] or w['url']})")
            sent += 1
            continue
        # The address goes to a command: never the server's own words for it. It is written here
        # from which fic it is, and only when the server's address names that very fic.
        if work_key(w.get("url")) != key or not str(w["url"]).startswith("https://") or key[0] not in ADDRESS:
            failed += 1
            log(f"HAND-OVER SKIPPED {name}: the server gave an address that is not this fic's")
            continue
        address = ADDRESS[key[0]].format(key[1])
        # Counted before the command runs: if this run dies half way, the try is not forgotten.
        asked[name] = {"at": now, "tries": last["tries"] + 1}
        try:
            r = subprocess.run([*cmd, address], capture_output=True, text=True, timeout=WANTED_CMD_TIMEOUT_S)
        except (subprocess.TimeoutExpired, OSError) as e:
            failed += 1
            log(f"HAND-OVER FAILED {name}: {e}")
            continue
        if r.returncode == 0:
            sent += 1
            log(f"{name}: handed over (try {last['tries'] + 1}) - {w['title'] or w['url']}")
        else:
            failed += 1
            log(f"HAND-OVER FAILED {name}: exit {r.returncode}: {r.stderr.strip()[:160]}")
    return sent, failed


def save(state_file, state):
    state_file.parent.mkdir(parents=True, exist_ok=True)
    tmp = state_file.with_suffix(".tmp")
    tmp.write_text(json.dumps(state))
    tmp.replace(state_file)


def main():
    dry = "--dry" in sys.argv
    state_file = Path(os.environ.get("BRIDGE_STATE", "kobo-bridge-state.json"))
    # One run at a time: two at once would both hand the same fics over, and the slower would
    # write its older state last.
    state_file.parent.mkdir(parents=True, exist_ok=True)
    lock = open(state_file.with_suffix(".lock"), "w")
    try:
        import fcntl
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except ImportError:
        pass  # no file locks on this system: run it from one scheduler only
    except OSError:
        log("another run is still going: nothing done")
        return 0
    state = json.loads(state_file.read_text()) if state_file.exists() else {}
    try:
        return run(state, dry)
    finally:
        # Whatever stopped the run, what it did manage is remembered: above all how often a fic
        # has been handed over, or the limit on asking again would never be reached.
        if not dry:
            save(state_file, state)


def run(state, dry):
    if "--all" in sys.argv:
        pull = state.get("pull", {})  # report everything again, but remember what was handed over
        state.clear()
        state["pull"] = pull
    url = setting("FICHOARD_URL")
    if url.startswith("http://") and not re.match(r"http://(localhost|127\.0\.0\.1|\[::1\])(:|/|$)", url):
        log("warning: FICHOARD_URL is http, so your token crosses the network unprotected. Use https if the server has it.")
    details = story_details()
    tok = token()
    sent = failed = 0
    for key, pct, mod, read, where in kobo_rows():
        known = details.get(key)
        if not known:
            continue  # no metadata file: nothing reliable to say about its chapters
        meta, chapters, mtime = known
        place = place_in(*where, chapters) if where and read != 1 and (pct or 0) > 0 else None
        sig = [pct, read, mtime, DETAILS] + ([list(place)] if place else [])
        name = f"{key[0]}:{key[1]}"
        if state.get(name) == sig:
            continue
        work = {"site": key[0], "siteWorkId": key[1]}
        if read in (1, 2) or (pct or 0) > 0:
            # A Kobo knows how far through the BOOK you are, not which chapter: send the fraction
            # and how many chapters this copy has, and the server works out the chapter.
            body = {"work": work, "chaptersInCopy": chapters, "client": "kobo-bridge", "meta": meta}
            if read == 1:
                body["finished"] = True
            else:
                body["fraction"] = max(0.0, min(1.0, (pct or 0) / 100))
            if iso(mod):
                body["at"] = iso(mod)
            method, path = "POST", "/progress"
        else:
            body = {"work": work, "meta": meta}  # on the Kobo, unread: make sure it is in the hoard
            method, path = "PUT", "/library"
        if dry:
            log(f"DRY {method} {path} {name} " + json.dumps({k: v for k, v in body.items() if k not in ("meta", "work")}) + (f" + place ch {place[0]} at {round(place[1] * 100)}%" if place else ""))
            continue
        try:
            try:
                r = call(tok, method, path, body)
            except Refused as e:
                # What describes the fic is the likeliest thing to be refused, and the same again
                # next run: where the reader is must still get through.
                log(f"{name}: the server refused what describes it ({e}); sent again without")
                r = call(tok, method, path, {k: v for k, v in body.items() if k != "meta"})
            told = f"{name}: {r['status']} ch {r['lastChapter']}/{r['work']['chaptersPosted']}" + (" (moved)" if r.get("moved") else "")
            if place:
                # Where inside the chapter: the app opens it there. (Not progress: it marks nothing read.)
                chapter, through = place
                at = {"chapter": chapter, "fraction": round(through, 4), **({"at": iso(mod)} if iso(mod) else {})}
                call(tok, "PUT", f"/library/{urllib.parse.quote(key[0], safe='')}/{urllib.parse.quote(key[1], safe='')}/place", at)
                told += f", in ch {chapter} at {round(through * 100)}%"
            state[name] = sig
            sent += 1
            log(told)
        except (RuntimeError, OSError) as e:
            failed += 1
            log(f"REPORT FAILED {name}: {e}")
    if os.environ.get("FICHOARD_WANTED_CMD"):
        try:
            handed, not_handed = hand_over_wanted(tok, state, dry)
            sent += handed
            failed += not_handed
        except (RuntimeError, OSError) as e:
            failed += 1
            log(f"HAND-OVER FAILED: {e}")
    if not dry and (sent or failed):
        log(f"done: {sent} sent, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
