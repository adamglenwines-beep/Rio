#!/usr/bin/env python3
"""V1 (24 Dec 2026): writes how each picture is made ready for the graphics card into its .import file, from the list in godot/data/pictures.json.

    python3 tools/textures/set_imports.py            writes, and says what changed
    python3 tools/textures/set_imports.py --check    only says what would change (ends with 1 if anything would)

Afterwards Godot makes the changed pictures ready again by itself when the project is opened, or: godot --headless --path godot --import
A new picture needs its .import file first (open the project once), then this script.
"""
import fnmatch
import json
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot"))


def as_text(v):
    return ("true" if v else "false") if isinstance(v, bool) else str(v)


def pictures():
    for d, dirs, files in os.walk(ROOT):
        dirs[:] = sorted(x for x in dirs if not x.startswith(".") and not os.path.exists(os.path.join(d, x, ".gdignore")))
        for f in sorted(files):
            if f.endswith(".import"):
                p = os.path.join(d, f)
                with open(p, encoding="utf-8", newline="") as h:
                    t = h.read()
                if 'importer="texture"' in t:
                    yield os.path.relpath(p, ROOT)[:-7].replace(os.sep, "/"), p, t


def main():
    with open(os.path.join(ROOT, "data", "pictures.json"), encoding="utf-8") as h:
        cfg = json.load(h)
    only_look = "--check" in sys.argv
    changed = 0
    count = {}
    for name, path, text in pictures():
        if any(fnmatch.fnmatchcase(name, p) for p in cfg["leave"]):
            count["left alone"] = count.get("left alone", 0) + 1
            continue
        kind = next(k for p, k in cfg["rules"] if fnmatch.fnmatchcase(name, p))
        count[kind] = count.get(kind, 0) + 1
        want = {**cfg["all"], **cfg["kinds"][kind]}
        want.pop("about")
        new = text
        for key, v in want.items():
            new, n = re.subn("(?m)^" + re.escape(key) + "=.*$", key + "=" + as_text(v), new)
            if n != 1:
                sys.exit("%s has no line %s" % (name, key))
        if new != text:
            changed += 1
            print("%-12s %s" % (kind, name))
            if not only_look:
                with open(path, "w", encoding="utf-8", newline="") as h:
                    h.write(new)
    print("%d pictures %s; %s" % (changed, "would change" if only_look else "changed", ", ".join("%s %d" % (k, count[k]) for k in sorted(count))))
    return 1 if only_look and changed else 0


if __name__ == "__main__":
    sys.exit(main())
