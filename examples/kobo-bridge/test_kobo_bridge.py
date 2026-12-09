#!/usr/bin/env python3
"""Tests for the example bridge. No server and no calibre installed: the parts that decide what
is sent, and a whole run against small calibre and calibre-web databases made for the test
(their tables as those programs lay them out, holding invented books).

  python3 -m unittest discover -s examples/kobo-bridge
"""
import json
import os
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).parent))
import kobo_bridge as kb  # noqa: E402


def entry(site, work_id, status, complete=False, url=None, title="A Title"):
    address = url if url is not None else (f"https://archiveofourown.org/works/{work_id}" if site == "ao3" else f"https://www.fanfiction.net/s/{work_id}/1/")
    return {"status": status, "work": {"site": site, "siteWorkId": work_id, "url": address, "title": title, "complete": complete}}


class Addresses(unittest.TestCase):
    def test_work_key(self):
        self.assertEqual(kb.work_key("https://archiveofourown.org/works/123/chapters/9"), ("ao3", "123"))
        self.assertEqual(kb.work_key("https://m.fanfiction.net/s/77/3/A-Name"), ("ffn", "77"))
        self.assertEqual(kb.work_key("https://www.fanfiction.net/s/77/1/"), ("ffn", "77"))
        self.assertIsNone(kb.work_key("https://example.org/works/123"))
        self.assertIsNone(kb.work_key("https://archiveofourown.org/tags/x/works"))
        self.assertIsNone(kb.work_key(None))

    def test_plain_text(self):
        self.assertEqual(kb.plain("<p>One <em>two</em></p><p>Three<br>four</p>"), "One two\n\nThree\nfour")
        self.assertEqual(len(kb.plain("x" * 5000, limit=100)), 100)
        self.assertEqual(kb.plain(None), "")

    def test_a_long_summary_is_cut_as_the_server_counts(self):
        # The server counts as a browser does: an emoji is two. 80 of them are 160 to it.
        cut = kb.plain("\U0001F409" * 80, limit=100)
        self.assertEqual((kb.units(cut), cut[-1]), (99, "…"))
        self.assertEqual(kb.cut("ab\U0001F409cd", 3), "ab")  # never half a character
        self.assertEqual(kb.cut("  kept whole  ", 50), "kept whole")

    def test_times(self):
        self.assertEqual(kb.iso("2026-01-02 03:04:05.123456"), "2026-01-02T03:04:05Z")
        self.assertIsNone(kb.iso("yesterday"))

    def test_which_shelves_want_a_copy(self):
        self.assertTrue(kb.wants_a_copy(entry("ao3", "1", "to_read")))
        self.assertTrue(kb.wants_a_copy(entry("ao3", "1", "reading")))
        self.assertFalse(kb.wants_a_copy(entry("ao3", "1", "waiting")))
        self.assertTrue(kb.wants_a_copy(entry("ao3", "1", "waiting", complete=True)))
        self.assertFalse(kb.wants_a_copy(entry("ao3", "1", "finished", complete=True)))
        self.assertFalse(kb.wants_a_copy(entry("ao3", "1", "dropped")))


class HandOver(unittest.TestCase):
    """FICHOARD_WANTED_CMD: which fics are handed over, how often, and what the command is given."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.got = Path(self.dir.name) / "got.txt"
        # The command: append its one argument to a file.
        script = Path(self.dir.name) / "take.py"
        script.write_text("import sys\nopen(sys.argv[1], 'a').write(sys.argv[2] + '\\n')\n")
        self.env = mock.patch.dict(os.environ, {"FICHOARD_WANTED_CMD": f"{sys.executable} {script} {self.got}"})
        self.env.start()
        self.addCleanup(self.env.stop)
        self.quiet = mock.patch.object(kb, "log")
        self.quiet.start()
        self.addCleanup(self.quiet.stop)

    def run_with(self, entries, have=(), state=None, dry=False):
        state = {} if state is None else state
        with mock.patch.object(kb, "call", return_value={"entries": entries}), mock.patch.object(kb, "calibre_books", return_value={i: k for i, k in enumerate(have)}):
            return kb.hand_over_wanted("fh_x", state, dry), state

    def handed(self):
        return self.got.read_text().split() if self.got.exists() else []

    def test_only_wanted_fics_that_calibre_lacks(self):
        (sent, failed), state = self.run_with(
            [entry("ao3", "1", "to_read"), entry("ao3", "2", "finished"), entry("ffn", "3", "reading"), entry("ao3", "4", "waiting")],
            have=[("ffn", "3")])
        self.assertEqual((sent, failed), (1, 0))
        self.assertEqual(self.handed(), ["https://archiveofourown.org/works/1"])
        self.assertEqual(state["pull"]["ao3:1"]["tries"], 1)

    def test_not_asked_again_within_a_day_and_never_more_than_the_limit(self):
        state = {}
        self.run_with([entry("ao3", "1", "to_read")], state=state)
        self.run_with([entry("ao3", "1", "to_read")], state=state)
        self.assertEqual(len(self.handed()), 1, "asked twice within a day")
        for _ in range(5):
            state["pull"]["ao3:1"]["at"] = 0  # a day has passed
            self.run_with([entry("ao3", "1", "to_read")], state=state)
        self.assertEqual(len(self.handed()), kb.WANTED_TRIES)

    def test_a_fic_that_arrived_is_forgotten(self):
        state = {"pull": {"ao3:1": {"at": 5, "tries": 2}}}
        self.run_with([entry("ao3", "1", "to_read")], have=[("ao3", "1")], state=state)
        self.assertEqual(state["pull"], {})
        self.assertEqual(self.handed(), [])

    def test_at_most_a_few_each_run(self):
        (sent, _), _ = self.run_with([entry("ao3", str(n), "to_read") for n in range(1, 20)])
        self.assertEqual(sent, kb.WANTED_PER_RUN)
        self.assertEqual(len(self.handed()), kb.WANTED_PER_RUN)

    def test_an_address_that_is_not_the_fics_own_is_never_given_to_the_command(self):
        for bad in ["https://evil.example/works/1", "http://archiveofourown.org/works/1", "https://archiveofourown.org/works/2", "--output=/etc/passwd", ""]:
            (sent, failed), _ = self.run_with([entry("ao3", "1", "to_read", url=bad)])
            self.assertEqual((sent, failed), (0, 1), bad)
        self.assertEqual(self.handed(), [])

    def test_the_command_is_given_the_address_written_here_not_the_servers_words(self):
        # Each names the right fic, with more after it: none of that reaches the command.
        (sent, failed), _ = self.run_with([
            entry("ao3", "1", "to_read", url="https://archiveofourown.org/works/1/../../users/someone"),
            entry("ao3", "2", "to_read", url="https://archiveofourown.org/works/2?view_adult=true#--output=x"),
            entry("ffn", "3", "to_read", url="https://m.fanfiction.net/s/3/9/A-Name"),
        ])
        self.assertEqual((sent, failed), (3, 0))
        self.assertEqual(self.handed(), ["https://archiveofourown.org/works/1", "https://archiveofourown.org/works/2", "https://www.fanfiction.net/s/3/1/"])

    def test_a_dry_run_runs_nothing_and_remembers_nothing(self):
        (sent, failed), state = self.run_with([entry("ao3", "1", "to_read")], dry=True)
        self.assertEqual((sent, failed), (1, 0))
        self.assertEqual(self.handed(), [])
        self.assertEqual(state.get("pull"), {})

    def test_a_command_that_fails_or_is_missing_is_counted_as_a_try(self):
        with mock.patch.dict(os.environ, {"FICHOARD_WANTED_CMD": f"{sys.executable} -c 'import sys; sys.exit(3)'"}):
            (sent, failed), state = self.run_with([entry("ao3", "1", "to_read")])
        self.assertEqual((sent, failed), (0, 1))
        self.assertEqual(state["pull"]["ao3:1"]["tries"], 1)
        with mock.patch.dict(os.environ, {"FICHOARD_WANTED_CMD": "/no/such/program"}):
            (sent, failed), state = self.run_with([entry("ao3", "2", "to_read")])
        self.assertEqual((sent, failed), (0, 1))
        self.assertEqual(state["pull"]["ao3:2"]["tries"], 1)


class Server(unittest.TestCase):
    def test_an_answer_that_is_not_json_is_an_error_not_a_crash(self):
        class Page:
            def __enter__(self):
                return self

            def __exit__(self, *a):
                return False

            def read(self, *a):
                return b"<html>Sign in</html>"

        with mock.patch.dict(os.environ, {"FICHOARD_URL": "https://hoard.example"}), mock.patch("urllib.request.urlopen", return_value=Page()):
            with self.assertRaises(RuntimeError):
                kb.call("fh_x", "GET", "/library")

    def test_state_is_written_whole(self):
        with tempfile.TemporaryDirectory() as d:
            f = Path(d) / "deep" / "state.json"
            kb.save(f, {"pull": {"ao3:1": {"at": 1, "tries": 1}}})
            self.assertEqual(json.loads(f.read_text())["pull"]["ao3:1"]["tries"], 1)
            self.assertFalse(f.with_suffix(".tmp").exists())


class AWholeRun(unittest.TestCase):
    """`run()` from the databases to the reports, with only the sending replaced."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        d = Path(self.dir.name)
        # calibre's library: the `url` identifier of a book is where it was fetched from.
        lib = sqlite3.connect(d / "metadata.db")
        lib.execute("CREATE TABLE identifiers (id INTEGER PRIMARY KEY, book INTEGER, type TEXT, val TEXT)")
        lib.executemany("INSERT INTO identifiers (book, type, val) VALUES (?, ?, ?)", [
            (1, "url", "https://archiveofourown.org/works/101"),        # half read
            (2, "url", "https://www.fanfiction.net/s/202/1/A-Name"),     # finished
            (3, "url", "https://archiveofourown.org/works/303"),        # on the Kobo, not opened
            (4, "url", "https://archiveofourown.org/works/404"),        # no metadata file
            (5, "url", "https://example.org/a-book-that-is-not-a-fic"),
            (6, "isbn", "9780000000000"),
            (7, "url", "https://archiveofourown.org/works/707"),        # read by somebody else only
        ])
        lib.commit()
        lib.close()
        # calibre-web: who read how far, as its Kobo sync keeps it.
        app = sqlite3.connect(d / "app.db")
        app.executescript("""
            CREATE TABLE user (id INTEGER PRIMARY KEY, name TEXT);
            CREATE TABLE kobo_reading_state (id INTEGER PRIMARY KEY, user_id INTEGER, book_id INTEGER, last_modified TEXT);
            CREATE TABLE kobo_bookmark (id INTEGER PRIMARY KEY, kobo_reading_state_id INTEGER, progress_percent REAL,
                                        location_source TEXT, content_source_progress_percent REAL);
            CREATE TABLE book_read_link (id INTEGER PRIMARY KEY, book_id INTEGER, user_id INTEGER, read_status INTEGER);
            INSERT INTO user (id, name) VALUES (1, 'reader'), (2, 'somebody else');
            INSERT INTO kobo_reading_state (id, user_id, book_id, last_modified) VALUES
              (10, 1, 1, '2026-03-04 05:06:07.000000'), (11, 1, 2, '2026-03-05 05:06:07.000000'), (12, 2, 7, '2026-03-06 05:06:07.000000');
            INSERT INTO kobo_bookmark (kobo_reading_state_id, progress_percent, location_source, content_source_progress_percent) VALUES
              (10, 50.0, 'OEBPS/file0003.xhtml', 40.0), (11, 100.0, 'OEBPS/file0010.xhtml', 91.0), (12, 80.0, 'OEBPS/file0002.xhtml', 10.0);
            INSERT INTO book_read_link (book_id, user_id, read_status) VALUES (1, 1, 2), (2, 1, 1), (7, 2, 2);
        """)
        app.commit()
        app.close()
        # FanFicFare's metadata files. They can also hold things about the reader: those must never leave.
        (d / "meta").mkdir()
        for work_id, url, extra in (
            ("101", "https://archiveofourown.org/works/101", {"numChapters": "4", "status": "In-Progress", "freeformtags": "Slow Burn, Fluff", "genre": "not used for AO3",
                                                             "bookmarked": True, "bookmarksummary": "MY PRIVATE NOTE", "bookmarktags": "to-reread", "kudos": "40"}),
            ("202", "https://www.fanfiction.net/s/202/1/A-Name", {"numChapters": "10", "status": "Completed", "genre": "Adventure, Humor"}),
            ("303", "https://archiveofourown.org/works/303", {"numChapters": "1", "status": "Completed"}),
            ("707", "https://archiveofourown.org/works/707", {"numChapters": "2", "status": "Completed"}),
        ):
            (d / "meta" / f"{work_id}.json").write_text(json.dumps({"storyUrl": url, "title": f"Title {work_id}", "author": "someone", "category": "Example Fandom",
                                                                   "description": "<p>An invented summary.</p>", "numWords": "12,345", "dateUpdated": "2026-01-02 00:00:00", **extra}))
        (d / "meta" / "broken.json").write_text("{ not json")
        self.env = mock.patch.dict(os.environ, {
            "FICHOARD_URL": "https://hoard.example", "FICHOARD_TOKEN": "fh_test", "CALIBRE_LIBRARY_DB": str(d / "metadata.db"),
            "CALIBRE_WEB_DB": str(d / "app.db"), "CALIBRE_WEB_USER": "reader", "FANFICFARE_META": str(d / "meta" / "*.json"),
        })
        self.env.start()
        os.environ.pop("FICHOARD_WANTED_CMD", None)
        self.sent = []

        def call(tok, method, path, body=None):
            self.sent.append((method, path, body))
            return {"status": "reading", "lastChapter": 2, "work": {"chaptersPosted": 4}}

        self.call = mock.patch.object(kb, "call", side_effect=call)
        self.call.start()
        self.argv = mock.patch.object(sys, "argv", ["kobo_bridge.py"])
        self.argv.start()

    def tearDown(self):
        for p in (self.argv, self.call, self.env):
            p.stop()
        self.dir.cleanup()

    def by_fic(self):
        return {b["work"]["siteWorkId"]: (m, p, b) for m, p, b in self.sent if not p.endswith("/place")}

    def places(self):
        return [(p, b) for m, p, b in self.sent if m == "PUT" and p.endswith("/place")]

    def test_what_is_reported_for_each_book(self):
        state = {}
        self.assertEqual(kb.run(state, dry=False), 0)
        sent = self.by_fic()
        # Every fic in the library that has a metadata file, and nothing else: not the book with
        # no file, not the book that is not a fic.
        self.assertEqual(sorted(sent), ["101", "202", "303", "707"])
        method, path, half = sent["101"]
        self.assertEqual((method, path), ("POST", "/progress"))
        self.assertEqual((half["fraction"], half["chaptersInCopy"], half["at"]), (0.5, 4, "2026-03-04T05:06:07Z"))
        self.assertNotIn("finished", half)
        method, path, done = sent["202"]
        self.assertEqual((method, path, done["finished"], done["work"]["site"]), ("POST", "/progress", True, "ffn"))
        self.assertNotIn("fraction", done)
        method, path, unread = sent["303"]
        self.assertEqual((method, path), ("PUT", "/library"))
        self.assertNotIn("status", unread)  # hoarding it again must not move it to another shelf
        # The library is shared, so a fic somebody else is reading is on this reader's Kobo too: for
        # this reader it is a fic not opened yet. How far the other person has read goes nowhere.
        method, path, theirs = sent["707"]
        self.assertEqual((method, path), ("PUT", "/library"))
        self.assertEqual(sorted(theirs), ["meta", "work"])

    def test_where_inside_its_chapter_a_book_is_open_is_sent_too(self):
        kb.run({}, dry=False)
        # 101 is open in its third chapter's file, 40% through it. 202 is finished: no place. 707
        # is somebody else's reading: nothing of it.
        self.assertEqual(self.places(), [("/library/ao3/101/place", {"chapter": 3, "fraction": 0.4, "at": "2026-03-04T05:06:07Z"})])
        # After the progress it goes with.
        self.assertEqual([p for _, p, b in self.sent if b.get("work", {}).get("siteWorkId") == "101" or p.endswith("/101/place")], ["/progress", "/library/ao3/101/place"])

    def test_a_file_that_is_not_a_chapter_says_nothing_of_a_place(self):
        for source in ("OEBPS/title_page.xhtml", "OEBPS/file0009.xhtml", "text/part0003.html", ""):
            self.assertIsNone(kb.place_in(source, 50.0, 4), source)  # (file0009: this copy has 4 chapters)
        self.assertEqual(kb.place_in("OEBPS/file0004.xhtml", 100.0, 4), (4, 1.0))
        self.assertIsNone(kb.place_in("OEBPS/file0002.xhtml", None, 4))

    def test_reading_on_inside_a_chapter_is_sent_on_the_next_run(self):
        state = {}
        kb.run(state, dry=False)
        self.sent.clear()
        app = sqlite3.connect(os.environ["CALIBRE_WEB_DB"])
        app.execute("UPDATE kobo_bookmark SET content_source_progress_percent = 82.0 WHERE kobo_reading_state_id = 10")
        app.commit()
        app.close()
        kb.run(state, dry=False)
        self.assertEqual(self.places(), [("/library/ao3/101/place", {"chapter": 3, "fraction": 0.82, "at": "2026-03-04T05:06:07Z"})])

    def test_what_describes_a_fic_is_sent_and_nothing_about_the_reader(self):
        kb.run({}, dry=False)
        meta = self.by_fic()["101"][2]["meta"]
        self.assertEqual((meta["title"], meta["authors"], meta["fandoms"], meta["tags"]), ("Title 101", [{"name": "someone"}], ["Example Fandom"], ["Slow Burn", "Fluff"]))
        self.assertEqual((meta["chaptersPosted"], meta["complete"], meta["words"], meta["updatedAt"], meta["summary"]), (4, False, 12345, "2026-01-02", "An invented summary."))
        self.assertNotIn("chaptersPlanned", meta)  # still being written: the file does not say how many there will be
        self.assertEqual(self.by_fic()["202"][2]["meta"]["chaptersPlanned"], 10)
        self.assertEqual(self.by_fic()["202"][2]["meta"]["tags"], ["Adventure", "Humor"])
        everything = json.dumps(self.sent)
        for private in ("MY PRIVATE NOTE", "to-reread", "bookmark", "kudos"):
            self.assertNotIn(private, everything)

    def write_meta(self, work_id, **fields):
        file = Path(os.environ["FANFICFARE_META"]).parent / f"{work_id}.json"
        file.write_text(json.dumps({**json.loads(file.read_text()), **fields}))

    def test_names_and_tags_are_sent_as_their_site_shows_them(self):
        # FanFicFare's file holds them as HTML text.
        self.write_meta("101", title="Salt &amp; Smoke &lt;3", author="A &amp; B, C&#39;s pen", category="Law &amp; Order",
                        ships="Ann &amp; Bee, Ann/Bee", characters="Ann, Bee &quot;the Bee&quot;", freeformtags="Hurt &amp; Comfort, a &amp;amp; in the tag", rating="Teen &amp; Up")
        kb.run({}, dry=False)
        meta = self.by_fic()["101"][2]["meta"]
        self.assertEqual(meta["title"], "Salt & Smoke <3")
        self.assertEqual(meta["authors"], [{"name": "A & B"}, {"name": "C's pen"}])
        self.assertEqual((meta["fandoms"], meta["relationships"]), (["Law & Order"], ["Ann & Bee", "Ann/Bee"]))
        self.assertEqual(meta["characters"], ["Ann", 'Bee "the Bee"'])
        # (Once: a tag that spells an entity out keeps it.)
        self.assertEqual((meta["tags"], meta["rating"]), (["Hurt & Comfort", "a &amp; in the tag"], "Teen & Up"))

    def test_nothing_is_sent_longer_than_the_server_takes(self):
        dragon = "\U0001F409"  # two of the units the server counts
        self.write_meta("101", title=dragon * 400, author=dragon * 150 + ", " + "n" * 300, freeformtags=dragon * 150 + ", ok", rating="r" * 300, ships="   ,  ,")
        kb.run({}, dry=False)
        meta = self.by_fic()["101"][2]["meta"]
        self.assertEqual(kb.units(meta["title"]), 500)
        self.assertEqual([kb.units(a["name"]) for a in meta["authors"]], [200, 200])
        self.assertEqual(([kb.units(t) for t in meta["tags"]], kb.units(meta["rating"]), meta["relationships"]), ([200, 2], 100, []))
        # Whole characters only.
        self.assertEqual((meta["title"], meta["tags"][0]), (dragon * 250, dragon * 100))

    def test_details_the_server_refuses_do_not_hold_the_reading_back(self):
        self.call.stop()
        refused = []

        def call(tok, method, path, body=None):
            if body and "meta" in body and body["work"]["siteWorkId"] == "101":
                refused.append(path)
                raise kb.Refused('HTTP 400: "meta.title" must be 1-500 characters.')
            self.sent.append((method, path, body))
            return {"status": "reading", "lastChapter": 2, "work": {"chaptersPosted": 4}}

        picky = mock.patch.object(kb, "call", side_effect=call)
        picky.start()
        state = {}
        try:
            with mock.patch.object(kb, "log") as said:
                self.assertEqual(kb.run(state, dry=False), 0)
        finally:
            picky.stop()
            self.call.start()
        self.assertEqual(refused, ["/progress"])
        method, path, body = self.by_fic()["101"]
        self.assertEqual((method, path, body["fraction"], "meta" in body), ("POST", "/progress", 0.5, False))
        self.assertEqual(len(self.places()), 1)  # and where in the chapter, after it
        self.assertIn("ao3:101", state)          # not sent again every run
        self.assertTrue(any("refused what describes it" in str(c) for c in said.call_args_list))

    def test_a_bridge_that_reads_the_details_another_way_sends_every_fic_once_more(self):
        state = {}
        kb.run(state, dry=False)
        self.sent.clear()
        # As a bridge before this one remembered them.
        older = {name: [v for v in sig if v != kb.DETAILS] for name, sig in state.items()}
        self.assertNotEqual(older, state)
        kb.run(older, dry=False)
        self.assertEqual(sorted(self.by_fic()), ["101", "202", "303", "707"])
        self.sent.clear()
        kb.run(older, dry=False)
        self.assertEqual(self.sent, [])

    def test_a_second_run_sends_only_what_changed(self):
        state = {}
        kb.run(state, dry=False)
        self.sent.clear()
        kb.run(state, dry=False)
        self.assertEqual(self.sent, [])
        app = sqlite3.connect(os.environ["CALIBRE_WEB_DB"])
        app.execute("UPDATE kobo_bookmark SET progress_percent = 75.0 WHERE kobo_reading_state_id = 10")
        app.commit()
        app.close()
        kb.run(state, dry=False)
        self.assertEqual([(b["work"]["siteWorkId"], b["fraction"]) for _, p, b in self.sent if not p.endswith("/place")], [("101", 0.75)])

    def test_a_dry_run_sends_nothing_and_remembers_nothing(self):
        state = {}
        self.assertEqual(kb.run(state, dry=True), 0)
        self.assertEqual((self.sent, state), ([], {}))

    def test_a_report_that_fails_is_tried_again_next_time(self):
        self.call.stop()
        failing = mock.patch.object(kb, "call", side_effect=RuntimeError("HTTP 503"))
        failing.start()
        state = {}
        try:
            self.assertEqual(kb.run(state, dry=False), 1)
        finally:
            failing.stop()
            self.call.start()
        self.assertEqual(state, {})
        self.assertEqual(kb.run(state, dry=False), 0)
        self.assertEqual(len(self.by_fic()), 4)
        self.assertEqual(len(self.places()), 1)

    def test_a_user_calibre_web_does_not_have_stops_the_run(self):
        with mock.patch.dict(os.environ, {"CALIBRE_WEB_USER": "nobody"}):
            with self.assertRaises(SystemExit):
                kb.run({}, dry=False)


if __name__ == "__main__":
    unittest.main()
