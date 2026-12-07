#!/usr/bin/env python3
"""Sync Rex.app custom themes between its macOS prefs and this directory.

  sync.py export   # prefs -> custom-themes.json (+ theme selection)
  sync.py import   # custom-themes.json -> prefs (quit Rex.app first)
"""
import json
import os
import plistlib
import subprocess
import sys

DOMAIN = "com.superlogical.rex"
HERE = os.path.dirname(os.path.abspath(__file__))
THEMES = os.path.join(HERE, "custom-themes.json")
SELECTION = os.path.join(HERE, "selection.json")
SELECTION_KEYS = [
    "Workspace.appearance",
    "Workspace.lightThemeID",
    "Workspace.darkThemeID",
    "Workspace.interfaceStyle",
]


def read_prefs():
    out = subprocess.run(["defaults", "export", DOMAIN, "-"], check=True, capture_output=True).stdout
    return plistlib.loads(out)


def write_json(path, data):
    with open(path, "w") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")


def export():
    p = read_prefs()
    themes = json.loads(p["Workspace.customThemes"])
    write_json(THEMES, themes)
    write_json(SELECTION, {k: p[k] for k in SELECTION_KEYS if k in p})
    print(f"exported {len(themes)} themes: " + ", ".join(t["name"] for t in themes))


def import_():
    if subprocess.run(["pgrep", "-x", "Rex"], capture_output=True).returncode == 0:
        sys.exit("Rex.app is running; quit it first so it doesn't overwrite the prefs")
    with open(THEMES) as f:
        themes = json.load(f)
    blob = json.dumps(themes, ensure_ascii=False, separators=(",", ":"))
    subprocess.run(["defaults", "write", DOMAIN, "Workspace.customThemes", "-data", blob.encode().hex()], check=True)
    if os.path.exists(SELECTION):
        with open(SELECTION) as f:
            for k, v in json.load(f).items():
                subprocess.run(["defaults", "write", DOMAIN, k, "-string", v], check=True)
    print(f"imported {len(themes)} themes")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    {"export": export, "import": import_}.get(cmd, lambda: sys.exit(__doc__))()
