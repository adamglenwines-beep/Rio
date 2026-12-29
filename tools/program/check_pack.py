#!/usr/bin/env python3
"""EXE1: is everything the game reads in the pack of the exported program? What an export leaves out is missed without a word when the game runs.
   python3 tools/program/check_pack.py program/Borgo/Borgo.pck godot
Every file of the project has to be in the pack, itself or as what Godot made of it, but for the kinds and folders named in LEFT_OUT. Ends with 1 when one is missing."""
import os
import struct
import sys

LEFT_OUT = (                                        # what the game never reads (part of the path, or its end)
    ("under", "tests/"), ("under", "tools/"), ("under", "screenshots/"), ("under", "ui/icons/master/"), ("under", ".godot/"),
    ("end", ".uid"), ("end", ".md"), ("end", ".gitignore"), ("end", ".gdignore"), ("end", "ui/borgo.ico"), ("end", "export_presets.cfg"), ("end", "project.godot"),
    ("in", "_far"),                                 # hand-made far models: Godot makes its own
)
BUFFERS = ("kit/props/dock/", "kit/props/shore/", "kit/props/trees")      # the .bin files beside a .gltf there: only read when Godot imports the model


def pack_files(path):
    with open(path, "rb") as f:
        assert f.read(4) == b"GDPC", "not a pack of Godot's: " + path
        ver = struct.unpack("<5I", f.read(20))[0]
        f.read(8)
        f.seek(struct.unpack("<Q", f.read(8))[0]) if ver >= 3 else f.read(64)
        out = {}
        for _ in range(struct.unpack("<I", f.read(4))[0]):
            name = f.read(struct.unpack("<I", f.read(4))[0]).rstrip(b"\0").decode()
            at = struct.unpack("<Q", f.read(8))[0]
            f.read(28)
            out[name.removeprefix("res://")] = at
        return out


def unpacked_pictures(path, have):
    """Pictures for the graphics card that were not made small when Godot imported them: they would take four times the room on the card."""
    bad = []
    with open(path, "rb") as f:
        f.seek(24)
        base = struct.unpack("<Q", f.read(8))[0]
        for q, at in have.items():
            if q.endswith((".bptc.ctex", ".s3tc.ctex")):
                f.seek(base + at)
                head = f.read(52)
                if head[:4] != b"GST2" or struct.unpack("<I", head[48:52])[0] < 8:      # (Image.FORMAT_...: 0 to 7 = plain 8 bit and small ones)
                    bad.append(q)
    return bad


def left_out(q):
    for how, w in LEFT_OUT:
        if (how == "under" and q.startswith(w)) or (how == "end" and q.endswith(w)) or (how == "in" and w in q):
            return True
    return q.endswith(".bin") and q.startswith(BUFFERS)


def main():
    have = pack_files(sys.argv[1])
    root = sys.argv[2]
    missing, looked = [], 0
    for r, _, files in os.walk(root):
        for x in files:
            q = os.path.relpath(os.path.join(r, x), root).replace(os.sep, "/")
            if left_out(q):
                continue
            looked += 1
            if q in have or q + ".import" in have or q + ".remap" in have:
                continue
            missing.append(q)
    print("The pack: %d files; %d of the game's files looked for, %d missing" % (len(have), looked, len(missing)))
    for q in missing[:40]:
        print("  MISSING", q)
    big = unpacked_pictures(sys.argv[1], have)
    for q in big[:40]:
        print("  NOT MADE SMALL", q)
    sys.exit(1 if missing or big or looked < 500 else 0)


main()
