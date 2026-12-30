#!/usr/bin/env python3
"""Writes docs/code-index.md: every script under godot/scripts and where its functions are."""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FUNC = re.compile(r"^\s*((?:static\s+)?func\s+.*)$")


def signature(lines, i):
    """The declaration starting at line i, without its body or trailing comment."""
    out, depth, quote = "", 0, ""
    for line in lines[i:]:
        for c in line.strip():
            if quote:
                quote = "" if c == quote else quote
            elif c in "\"'":
                quote = c
            elif c == "#":
                break
            elif c in "([{":
                depth += 1
            elif c in ")]}":
                depth -= 1
            elif c == ":" and depth == 0 and "(" in out:
                # ":" at depth 0 after the arguments ends the declaration
                return out.strip()
            out += c
        out += " "
    return out.strip()


def description(lines):
    for line in lines[:30]:
        if line.startswith("##"):
            text = line.lstrip("#").strip()
            if text:
                return text
        elif re.match(r"(static\s+)?(func|var|const)\b", line):
            break
    return "no description"


def main():
    paths = sorted((ROOT / "godot/scripts").rglob("*.gd"), key=lambda p: p.relative_to(ROOT).as_posix())
    page = [
        "# Code index",
        "",
        "This page lists every script under `godot/scripts`, with its size, its description and the line of each function. "
        "Search it with grep and do not read it whole; it is made by `tools/run/code_index.py`, so do not edit it by hand.",
    ]
    for path in paths:
        name = path.relative_to(ROOT).as_posix()
        data = path.read_bytes().replace(b"\r\n", b"\n")      # (a Windows checkout gives the same page)
        lines = data.decode("utf-8").split("\n")
        if lines[-1] == "":
            lines.pop()
        page += ["", f"## {name}", f"{len(data) / 1024:.1f} KB, {len(lines)} lines. {description(lines)}"]
        funcs = [f"{name}:{i + 1} {signature(lines, i)}" for i, l in enumerate(lines) if FUNC.match(l)]
        if funcs:
            page += ["```"] + funcs + ["```"]
    out = ROOT / "docs/code-index.md"
    out.write_text("\n".join(page) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
