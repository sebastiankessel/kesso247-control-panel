#!/usr/bin/env python3
"""Turns the mentions of K247 Control Panel in the five other mods' descriptions into links to its mod.io page, in every
language, and sets that page as the Control Panel's own url. Run it once the Control Panel is on mod.io and before the
other mods are uploaded. Running it again, also with another address, is safe. Then run each repo's tests and
tools/deploy.sh. Dev only, not shipped.

Usage: python3 tools/link_panel.py https://mod.io/g/transportfever3/m/<address>"""
import json
import re
import sys
from pathlib import Path

NAME = "K247 Control Panel"
ROOT = Path(__file__).resolve().parent.parent
REPOS = ["easy-platform-choices", "line-manager-expanded", "line-name-studio", "warehouse-transfer",
         "Helicopter-Maintenance-Building"]


def info(repo):
    return next(repo.glob("src/*/_metadata/modinfo.json"))


def save(path, data):
    path.write_text(json.dumps(data, indent=4, ensure_ascii=False), encoding="utf-8")


if len(sys.argv) != 2 or not re.fullmatch(r"https://mod\.io/g/transportfever3/m/[a-z0-9-]+", sys.argv[1]):
    sys.exit(__doc__)
url = sys.argv[1]
link = f'<a href="{url}">{NAME}</a>'
for name in REPOS:
    path = info(ROOT.parent / name)
    data = json.loads(path.read_text(encoding="utf-8"))
    counts = []
    for entry in [data, *data["localization"].values()]:
        text = re.sub(rf'<a href="[^"]*">{NAME}</a>', NAME, entry["description"])
        counts.append(text.count(NAME))
        entry["description"] = text.replace(NAME, link)
    if 0 in counts or len(set(counts)) != 1:
        sys.exit(f"{name}: not the same mentions in every language: {counts}")
    save(path, data)
    print(f"{name}: {counts[0]} link(s) in each of {len(counts)} languages")
path = info(ROOT)
data = json.loads(path.read_text(encoding="utf-8"))
data["url"] = url
save(path, dict(sorted(data.items())))
print("Control Panel: url set")
