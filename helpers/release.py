"""On-demand stable release discovery and explicit, reversible Git updates."""
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from urllib.error import HTTPError
from urllib.request import build_opener, HTTPRedirectHandler, Request

PLUGIN = "bar.workspaces_nt"
ROOT = Path(__file__).resolve().parents[1]
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home()/".config")/"omarchy"
STATE = Path.home()/".local/state/omarchy"
REPO = "specSach/omarchy-bar-workspaces-plugin"
URL = f"https://github.com/{REPO}"
LIMIT = 131072


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def version(value):
    if not isinstance(value, str) or not re.fullmatch(r"(?:0|[1-9]\d{0,5})(?:\.(?:0|[1-9]\d{0,5})){2}", value, re.ASCII):
        raise ValueError("version")
    return tuple(map(int, value.split(".")))


def validate_notes(raw, target):
    if len(raw) > LIMIT:
        raise ValueError("length")
    rows = json.loads(raw)
    if not isinstance(rows, list) or not 1 <= len(rows) <= 24:
        raise ValueError("rows")
    previous = None
    for row in rows:
        if not isinstance(row, dict) or set(row) != {"version", "ru", "en"}:
            raise ValueError("fields")
        current = version(row["version"])
        if previous and current >= previous:
            raise ValueError("order")
        for key in ("ru", "en"):
            lines = row[key]
            if not isinstance(lines, list) or not 1 <= len(lines) <= 12 or not all(
                    isinstance(s, str) and 0 < len(s) <= 512 and s.isprintable() for s in lines):
                raise ValueError("notes")
        previous = current
    if rows[0]["version"] != target:
        raise ValueError("tag")
    return rows


def latest():
    # GitHub's stable-release redirect avoids shared unauthenticated API quotas.
    opener = build_opener(NoRedirect)
    try:
        with opener.open(Request(URL+"/releases/latest", method="HEAD"), timeout=6):
            raise ValueError("redirect expected")
    except HTTPError as exc:
        with exc:
            location = exc.headers.get("Location", "")
            if exc.code != 302 or not location.startswith(URL+"/releases/tag/v"):
                raise
    target = location.removeprefix(URL+"/releases/tag/v")
    version(target)
    raw = f"https://raw.githubusercontent.com/{REPO}/v{target}/releases.json"
    with opener.open(raw, timeout=7) as reply:
        return validate_notes(reply.read(LIMIT+1), target)


def run(*args, cwd=ROOT, timeout=15):
    return subprocess.run(args, cwd=cwd, check=True, timeout=timeout, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL, env=dict(os.environ, GIT_TERMINAL_PROMPT="0")).stdout.decode().strip()


def git(path, *args):
    return run("git", "-c", "core.hooksPath=/dev/null", *args, cwd=path, timeout=50)


def clean(path, current):
    if not (path/".git").is_dir() or git(path, "remote", "get-url", "origin") not in (URL, URL+".git", f"git@github.com:{REPO}.git"):
        raise ValueError("origin")
    if git(path, "branch", "--show-current") != "main" or git(path, "status", "--porcelain", "--ignored"):
        raise ValueError("edited")
    manifest = json.loads((path/"manifest.json").read_text())
    if manifest["id"] != PLUGIN or manifest["version"] != current or manifest["entryPoints"] != {"barWidget": "WorkspaceStrip.qml"}:
        raise ValueError("manifest")
    return git(path, "rev-parse", "HEAD")


def exchange(path):
    run("mv", "--exchange", "--no-copy", "-T", str(path), str(ROOT), cwd=ROOT.parent)


def install(current, target):
    if ROOT != CONFIG/"plugins"/PLUGIN or version(target) <= version(current):
        raise ValueError("installation")
    old = clean(ROOT, current)
    if latest()[0]["version"] != target:
        raise ValueError("release changed")
    parent = STATE/"backups"/PLUGIN
    parent.mkdir(parents=True, exist_ok=True)
    # Keep git metadata and the previous tree intact until all checks pass.
    backup = Path(tempfile.mkdtemp(prefix="update.", dir=parent))
    stage = backup/PLUGIN
    swapped = False
    try:
        shutil.copytree(ROOT, stage, symlinks=True)
        git(stage, "fetch", "--no-recurse-submodules", "--no-tags", URL+".git", f"refs/tags/v{target}")
        new = git(stage, "rev-parse", "FETCH_HEAD^{commit}")
        if git(stage, "merge-base", old, new) != old:
            raise ValueError("ancestry")
        git(stage, "merge", "--quiet", "--ff-only", new)
        if clean(stage, target) != new or any(f.is_symlink() for f in stage.rglob("*")):
            raise ValueError("tree")
        validate_notes((stage/"releases.json").read_bytes(), target)
        run("omarchy", "plugin", "validate", str(stage))
        formatter = Path("/usr/lib/qt6/bin/qmlformat")
        if formatter.is_file():
            for file in stage.rglob("*.qml"):
                run(str(formatter), str(file))
        if clean(ROOT, current) != old:
            raise ValueError("changed")
        config = CONFIG/(PLUGIN+".json")
        if config.is_file():
            shutil.copy2(config, backup/config.name)
        exchange(stage)
        swapped = True
        try:
            run("omarchy", "plugin", "validate", str(ROOT))
            run("omarchy", "restart", "shell", timeout=40)
        except Exception:
            exchange(stage)
            run("omarchy", "restart", "shell", timeout=40)
            raise
    finally:
        if not swapped:
            shutil.rmtree(backup)


def main(args):
    if args == ["check"]:
        print(json.dumps(latest(), ensure_ascii=False))
    elif len(args) == 4 and args[0] == "install" and re.fullmatch("[0-9]{13}", args[3]):
        runtime = Path(os.environ["XDG_RUNTIME_DIR"])
        try:
            with (runtime/(PLUGIN+".lock")).open("a") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                install(args[1], args[2])
            status = "success"
        except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError) as error:
            status = "edited" if str(error) in ("origin", "edited", "changed", "installation") else "failed"
        with tempfile.NamedTemporaryFile(dir=runtime, mode="w", delete=False) as out:
            json.dump({"ticket": args[3], "status": status}, out)
        os.replace(out.name, runtime/(PLUGIN+".reply"))
    else:
        raise ValueError("arguments")


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except (OSError, ValueError, RecursionError):
        sys.exit(1)
