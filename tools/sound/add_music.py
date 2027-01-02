#!/usr/bin/env python3
"""DEMO-MUSIC2: add one downloaded recording to the game's music, the way the other pieces were added.

  python3 -I tools/sound/add_music.py SOURCE_FILE piece.json [--godot godot]      (run from the repo root)

piece.json (written by hand from the file's own page; the licence must be read there):
  {"id": "vivaldi_spring_largo", "title": "Spring: Largo", "composer": "Antonio Vivaldi",
   "kind": "violin and strings", "work": "Antonio Vivaldi, The Four Seasons, Spring, second movement (Largo)",
   "players": "John Harrison, violin, ...", "licence": "CC BY-SA 4.0", "licence_url": "https://creativecommons.org/licenses/by-sa/4.0/",
   "url": "https://commons.wikimedia.org/wiki/File:...", "credit_what": "Vivaldi, \"Spring\", Largo",
   "at": 3}                                              (at: where in the list it goes; left out = at the end)

It makes godot/music/<id>.mp3 (mp3, 160 kbit/s for stereo, 128 for mono, as the others), with a 2 s fade in and a 4 s fade
out only where the recording begins or ends loud; writes <id>.licence.txt; adds the piece to data/music.json with gain_db so
that it plays at the loudness of the others (-27.5 LUFS, as measured for them) and its minutes; adds its line to
data/credits.json. It changes no other piece. Then run once:  godot --headless --path godot --import
and commit only the new files, the new .import file and the two json files. The list must not put two of a kind side by
side: music_test.gd says so if it does.
"""
import hashlib, json, re, subprocess, sys
from pathlib import Path

TARGET_LUFS = -27.5       # what every piece plays at in the game (data/music.json, "_about")
LOUD_EDGE_DB = -35.0      # louder than this in the first or last half second: a fade is added


def sh(*a):
    return subprocess.run(a, capture_output=True, text=True, check=True)


def loud(f):
    out = sh("ffmpeg", "-hide_banner", "-nostats", "-i", str(f), "-af", "ebur128=peak=true", "-f", "null", "-").stderr
    summary = out[out.rfind("Summary:"):]
    return float(re.search(r"I:\s+(-?[\d.]+) LUFS", summary).group(1)), float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", summary).group(1))


def edge_db(f, start, length):
    a = ["ffmpeg", "-hide_banner", "-nostats"] + (["-ss", str(start)] if start >= 0 else ["-sseof", str(start)])
    out = sh(*a, "-t", str(length), "-i", str(f), "-af", "volumedetect", "-f", "null", "-").stderr
    m = re.search(r"max_volume: (-?[\d.]+) dB", out)
    return float(m.group(1)) if m else -99.0


def main():
    args = sys.argv[1:]
    godot = Path("godot")
    if "--godot" in args:
        i = args.index("--godot")
        godot = Path(args[i + 1])
        del args[i:i + 2]
    src, meta = Path(args[0]), json.loads(Path(args[1]).read_text())
    out = godot / "music" / (meta["id"] + ".mp3")
    if out.exists():
        sys.exit(f"{out} is there already: nothing changed")
    probe = json.loads(sh("ffprobe", "-v", "error", "-show_entries", "format=duration:stream=channels", "-of", "json", str(src)).stdout)
    dur = float(probe["format"]["duration"])
    chans = int(probe["streams"][0].get("channels", 2))
    fades, changes = [], []
    if edge_db(src, 0, 0.5) > LOUD_EDGE_DB:
        fades.append("afade=t=in:d=2")
        changes.append("a 2-second fade in")
    if edge_db(src, -0.5, 0.5) > LOUD_EDGE_DB:
        fades.append(f"afade=t=out:st={max(dur - 4.0, 0):.2f}:d=4")
        changes.append("a 4-second fade out")
    rate = "160k" if chans > 1 else "128k"
    cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", str(src), "-vn", "-map_metadata", "-1", "-ar", "44100", "-c:a", "libmp3lame", "-b:a", rate]
    if fades:
        cmd += ["-af", ",".join(fades)]
    subprocess.run(cmd + [str(out)], check=True)
    if out.stat().st_size > 20_000_000:
        out.unlink()
        sys.exit("over 20 MB: left out")
    lufs, peak = loud(out)
    gain = round(TARGET_LUFS - lufs, 1)
    minutes = round(float(json.loads(sh("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "json", str(out)).stdout)["format"]["duration"]) / 60.0, 2)
    sha = lambda p: hashlib.sha1(Path(p).read_bytes()).hexdigest()
    (godot / "music" / (meta["id"] + ".licence.txt")).write_text("\n".join([
        f"File: {out.name}",
        f"Work: {meta['work']}",
        f"Players: {meta['players']}",
        f"Licence: {meta['licence']}",
        f"         {meta['licence_url']}" if meta.get("licence_url") else "         (public domain)",
        "         The recording, and this copy of it, stay under this licence." if meta.get("licence_url") else "",
        f"Licence read on the file's own page: {meta['url']}",
        f"Changed: made into mp3, {rate}bit/s" + (", with " + " and ".join(changes) if changes else "") + ". Not cut, not mixed, nothing else.",
        f"Original file: {src.name}",
        f"SHA-1 of the original: {sha(src)}",
        f"SHA-1 of this file: {sha(out)}",
        f"Measured: {lufs} LUFS, peak {peak} dBFS; played {gain:+} dB in the game to sit with the others.",
        "In the game it is only played: faded in and out and turned down or up.", ""]).replace("\n\n", "\n"))
    mpath = godot / "data" / "music.json"
    music = json.loads(mpath.read_text())
    piece = {"file": f"res://music/{out.name}", "title": meta["title"], "composer": meta["composer"], "minutes": minutes, "kind": meta["kind"], "gain_db": gain}
    music["pieces"].insert(int(meta.get("at", len(music["pieces"]))), piece)
    pieces = music.pop("pieces")
    text = json.dumps(music, indent=1, ensure_ascii=False)[:-2]
    text += ',\n "pieces": [\n' + ",\n".join("  " + json.dumps(p, ensure_ascii=False) for p in pieces) + "\n ]\n}\n"
    mpath.write_text(text)
    cpath = godot / "data" / "credits.json"
    ctext = cpath.read_text()
    line = json.dumps({"kind": "music", "in_game": True, "what": meta["credit_what"], "who": meta["players"], "url": meta["url"], "licence": meta["licence"]}, ensure_ascii=False)
    last = list(re.finditer(r'\n  \{"kind": "music".*\},?', ctext))[-1]
    ctext = ctext[:last.end()].rstrip(",") + ",\n  " + line + ("," if ctext[last.end() - 1] == "," else "") + ctext[last.end():]
    json.loads(ctext)
    cpath.write_text(ctext)
    print(f"added {out.name}: {minutes} min, {out.stat().st_size / 1e6:.1f} MB, {lufs} LUFS -> gain_db {gain}" + (", " + ", ".join(changes) if changes else ""))


main()
