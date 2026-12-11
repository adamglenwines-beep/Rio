#!/usr/bin/env python3
"""Settle merge conflicts in the game's data files (godot/data/*.json) by meaning, not by line.

When two chunks each add entries to the same JSON file, git sees a clash of lines. This reads
the three versions git keeps during a conflicted merge (the common start, ours, theirs) and
joins them: keys added on either side are both kept; a list gets the new items of both; a text
both sides added to gets both additions; if both sides changed one value differently, ours is
kept and the clash is printed. Run from the repo root in the middle of a conflicted merge:
    python3 tools/run/json_merge.py            (every conflicted .json file)
Then `git add` the files it names and finish the merge.
"""
import json, subprocess, sys

def show(stage, path):
    try:
        return json.loads(subprocess.run(["git", "show", ":%d:%s" % (stage, path)], capture_output=True, text=True, check=True).stdout)
    except Exception:
        return None

def merge(base, ours, theirs, where, clashes):
    if ours == theirs:
        return ours
    if ours == base:
        return theirs
    if theirs == base:
        return ours
    if isinstance(ours, dict) and isinstance(theirs, dict):
        b = base if isinstance(base, dict) else {}
        out = {}
        for k in list(ours) + [k for k in theirs if k not in ours]:
            if k in ours and k in theirs:
                out[k] = merge(b.get(k), ours[k], theirs[k], where + "." + str(k), clashes)
            elif k in ours:
                if k in b and ours[k] == b[k]:
                    continue                      # they removed it, we left it alone
                out[k] = ours[k]
            else:
                if k in b and theirs[k] == b[k]:
                    continue                      # we removed it
                out[k] = theirs[k]
        return out
    if isinstance(ours, list) and isinstance(theirs, list):
        b = base if isinstance(base, list) else []
        key = lambda v: json.dumps(v, sort_keys=True)
        if all(isinstance(v, dict) and "id" in v for v in ours + theirs):       # lists of named things: join by id
            bi = {v["id"]: v for v in b if isinstance(v, dict) and "id" in v}
            ti = {v["id"]: v for v in theirs}
            out = [merge(bi.get(v["id"]), v, ti[v["id"]], where + "[" + str(v["id"]) + "]", clashes) if v["id"] in ti else v for v in ours]
            return out + [v for v in theirs if v["id"] not in {o["id"] for o in ours}]
        have = {key(v) for v in ours}
        base_keys = {key(v) for v in b}
        out = [v for v in ours if not (key(v) in base_keys and key(v) not in {key(t) for t in theirs})]
        for i, v in enumerate(theirs):
            if key(v) in have or key(v) in base_keys:
                continue
            before = [key(t) for t in theirs[:i]]                              # put it after the item it follows on their side
            at = len(out)
            for j in range(len(out) - 1, -1, -1):
                if key(out[j]) in before:
                    at = j + 1
                    break
            out.insert(at, v)
            have.add(key(v))
        return out
    if isinstance(ours, str) and isinstance(theirs, str) and isinstance(base, str) and ours.startswith(base) and theirs.startswith(base):
        return ours + theirs[len(base):]
    clashes.append("%s: ours %r, theirs %r (kept ours)" % (where, ours, theirs))
    return ours

paths = sys.argv[1:] or [p for p in subprocess.run(["git", "diff", "--name-only", "--diff-filter=U"], capture_output=True, text=True).stdout.split() if p.endswith(".json")]
for path in paths:
    base, ours, theirs = show(1, path), show(2, path), show(3, path)
    if ours is None or theirs is None:
        print("SKIPPED (not on both sides):", path)
        continue
    clashes = []
    out = merge(base, ours, theirs, path, clashes)
    json.dump(out, open(path, "w"), indent=1, ensure_ascii=False)
    print("merged", path, "; clashes:", clashes if clashes else "none")
