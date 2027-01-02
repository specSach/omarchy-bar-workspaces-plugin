from contextlib import redirect_stdout
from io import BytesIO, StringIO
import json
from pathlib import Path
import unittest
from unittest.mock import patch
from urllib.error import HTTPError

from helpers import release as r


class Releases(unittest.TestCase):
    def test_feed(self):
        target = json.loads(Path("manifest.json").read_text())["version"]
        rows = r.validate_notes(Path("releases.json").read_bytes(), target)
        for data in [rows[::-1], rows * 2, [], [{"version": target}], [dict(rows[0], ru=["a" * 513])]]:
            with self.assertRaises(ValueError):
                r.validate_notes(json.dumps(data).encode(), target)
        for bad in ["../bad", "3.0.0-beta", "03.0.0", "3.0.0\n", None]:
            with self.assertRaises(ValueError):
                r.version(bad)

    @patch.object(r, "build_opener")
    def test_rejects_legacy_install_and_extra_arguments(self, build):
        for args in [[], ["install", "4.0.1", "4.0.2", "1798882945000"], ["check", "other"]]:
            with self.subTest(args=args), self.assertRaisesRegex(ValueError, "arguments"):
                r.main(args)
        build.assert_not_called()

    def redirect(self, location):
        return HTTPError(r.URL + "/releases/latest", 302, "Found", {"Location": location}, BytesIO())

    @patch.object(r, "build_opener")
    def test_check_only_reads_stable_release_notes(self, build):
        notes = [dict(version="4.0.2", ru=["Тест"], en=["<b>Plain text</b>"])]
        request = build.return_value.open
        request.side_effect = [
            self.redirect(r.URL + "/releases/tag/v4.0.2"),
            BytesIO(json.dumps(notes).encode()),
        ]
        with redirect_stdout(StringIO()) as output:
            r.main(["check"])
        self.assertEqual(json.loads(output.getvalue()), notes)
        head, data = request.call_args_list
        self.assertEqual(head.args[0].get_method(), "HEAD")
        self.assertEqual(head.args[0].full_url, r.URL + "/releases/latest")
        self.assertEqual(data.args[0], f"https://raw.githubusercontent.com/{r.REPO}/v4.0.2/releases.json")

    @patch.object(r, "build_opener")
    def test_rejects_foreign_or_invalid_release_redirect(self, build):
        for location in ["https://example.org/releases/tag/v4.0.2",
                         r.URL + "/releases/tag/v4.0.2/other", r.URL + "/releases/tag/v4.0.2?x=1"]:
            request = build.return_value.open
            request.reset_mock()
            request.side_effect = self.redirect(location)
            with self.subTest(location=location), self.assertRaises((HTTPError, ValueError)):
                r.latest()
            request.assert_called_once()

    def test_rejects_mismatched_or_unexpected_metadata(self):
        row = dict(version="4.0.2", ru=["Тест"], en=["Test"])
        for invalid in [dict(row, version="4.0.3"), dict(row, url="https://example.org"),
                        dict(row, ru=["a\nb"]), dict(row, en=[""])]:
            with self.subTest(row=invalid), self.assertRaises(ValueError):
                r.validate_notes(json.dumps([invalid]).encode(), "4.0.2")
        with self.assertRaisesRegex(ValueError, "length"):
            r.validate_notes(b" " * (r.LIMIT + 1), "4.0.2")
