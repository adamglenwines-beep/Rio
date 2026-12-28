#!/usr/bin/env python3
"""Was a script split without a change? Every function, variable, constant and comment of the old file must be in exactly one new one.
    tools/run/split_check.py COMMIT OLD.gd NEW1.gd NEW2.gd ...      (paths from the root of the repo; the old one as it was in COMMIT)
Only this may differ: the new files' heads (extends, the ## lines before the first empty line), empty lines, the order of the pieces, and
"@abstract func" lines (what a lower file asks of a higher one)."""
import collections
import re
import subprocess
import sys

DECL = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(static\s+var|static\s+func|func|var|const|signal|enum|class)\s+(\w+)")


def pieces(text):
    """The head; each declaration with all its lines, as [kind and name, text]; and the comment lines that stand between them."""
    lines = text.split("\n")
    top = lines.index("")
    head, out, loose, i = lines[:top], [], [], top
    while i < len(lines):
        m = DECL.match(lines[i])
        if not m:
            if lines[i].strip():
                loose.append(lines[i])
            i += 1
            continue
        end = i + 1                                # it goes on until the next declaration, less the comments above that one
        while end < len(lines) and not DECL.match(lines[end]):
            end += 1
        while end > i + 1 and (not lines[end - 1].strip() or lines[end - 1].startswith("#")):
            end -= 1
        if not lines[i].startswith("@abstract func"):
            out.append((m[1] + " " + m[2], "\n".join(lines[i:end])))
        i = end
    return head, out, loose


def main():
    commit, old, new = sys.argv[1], sys.argv[2], sys.argv[3:]
    head, was, was_loose = pieces(subprocess.run(["git", "show", f"{commit}:{old}"], check=True, capture_output=True, text=True).stdout)
    now, now_loose = [], []
    for path in new:
        h, p, c = pieces(open(path, encoding="utf-8").read())
        now += p
        now_loose += c
        print(f"{path}: {len(p)} pieces")
    faults = []
    for what, a, b in (("piece", was, now), ("comment line", was_loose, now_loose)):
        a, b = collections.Counter(a), collections.Counter(b)
        faults += [f"{what} lost or changed: {str(x)[:150]}" for x in (a - b).elements()] + [f"{what} new, changed or twice: {str(x)[:150]}" for x in (b - a).elements()]
    print("\n".join(faults))
    print(f"Split check: {len(was)} pieces and {len(was_loose)} comment lines of {old}, {len(faults)} faults")
    sys.exit(1 if faults else 0)


if __name__ == "__main__":
    main()
