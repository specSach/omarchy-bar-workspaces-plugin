"""Read and validate public release notes. Updates belong to Omarchy."""
import json
import re
import sys
from urllib.error import HTTPError
from urllib.request import build_opener, HTTPRedirectHandler, Request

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


def main(args):
    if args != ["check"]:
        raise ValueError("arguments")
    print(json.dumps(latest(), ensure_ascii=False))


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except (OSError, ValueError, RecursionError):
        sys.exit(1)
