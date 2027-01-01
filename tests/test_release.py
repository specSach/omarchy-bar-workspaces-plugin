import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from helpers import release as r


class Releases(unittest.TestCase):
    def test_feed(self):
        target = json.loads(Path("manifest.json").read_text())["version"]
        rows = r.validate_notes(Path("releases.json").read_bytes(), target)
        for data in [rows[::-1], rows*2, [], [{"version":target}], [dict(rows[0],ru=["a"*513])]]:
            with self.assertRaises(ValueError):
                r.validate_notes(json.dumps(data).encode(), target)
        for bad in ["../bad", "3.0.0-beta", "03.0.0", "3.0.0\n", None]:
            with self.assertRaises(ValueError):
                r.version(bad)

    def test_transaction(self):
        with tempfile.TemporaryDirectory() as tmp:
            cfg = Path(tmp)/"config"
            root = cfg/"plugins"/r.PLUGIN
            root.mkdir(parents=True)
            (root/"version").write_text("old")
            (cfg/(r.PLUGIN+".json")).write_text("settings")
            new = "3.0.1"
            notes = [dict(version=new,ru=["Тест"],en=["Test"])]
            def git(path, cmd, *args):
                if cmd == "merge":
                    (path/"version").write_text("new")
                    (path/"releases.json").write_text(json.dumps(notes))
                return "old" if cmd == "merge-base" else "new"
            native = r.run
            def run(*args, **kwargs):
                if args[0] == "mv":
                    return native(*args, **kwargs)
                if args[1:3] == ("plugin","validate") and args[-1] == str(root):
                    raise ValueError("invalid after swap")
            with patch.multiple(r, CONFIG=cfg, ROOT=root, STATE=Path(tmp)/"state", git=git, run=run,
                                clean=lambda path,v:(path/"version").read_text(), latest=lambda:notes):
                with self.assertRaisesRegex(ValueError,"invalid after swap"):
                    r.install("3.0.0", new)
                self.assertEqual((root/"version").read_text(), "old")
                with patch.object(r,"run",lambda *a,**kw:native(*a,**kw) if a[0]=="mv" else None):
                    r.install("3.0.0",new)
                self.assertEqual((root/"version").read_text(), "new")
                copies=list(r.STATE.rglob(r.PLUGIN+".json"))
                self.assertTrue(copies and all(p.read_text()=="settings" for p in copies))
