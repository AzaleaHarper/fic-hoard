#!/usr/bin/env python3
"""Tests for the example bridge. No server, no calibre: the parts that decide what is sent.

  python3 -m unittest discover -s examples/kobo-bridge
"""
import json
import os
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


if __name__ == "__main__":
    unittest.main()
