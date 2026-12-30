#!/usr/bin/env python3
"""SOUND1: makes godot/sounds/*.ogg from the recordings named in SOURCES (all CC0, freesound.org; see CREDITS.md).

  python3 -I tools/sound/make_place_sounds.py DOWNLOADS OUT [name ...]        (only these; DOWNLOADS/<number>/a.ogg = the sound's preview file in high quality)

A loop: a piece of the recording whose end runs over into its beginning (both at full strength together), so that no seam is heard.
A phrase: a piece with soft ends (some blows, a few steps, a few calls), played once now and then.
Everything is brought to one loudness (loops -23 LUFS, phrases -28), so that the numbers in data/place_sound.json can be compared.
Needs numpy, scipy, pyloudnorm and ffmpeg. The recordings are only read, never run."""
import json, os, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfiltfilt
import pyloudnorm as pyln

R = 44100
# name: number on freesound, from, to (seconds), high pass, low pass (Hz; 0 = none), channels, seconds the ends run over (0 = a phrase), what else
SOURCES = {
    "cove_1":    (849876, 121.0, 186.5, 90, 0, 2, 3.0, {}),
    "cove_2":    (482052, 121.0, 177.0, 90, 13000, 2, 3.0, {}),
    "open_1":    (648860, 5.0, 77.0, 45, 0, 2, 4.0, {}),
    "open_2":    (839941, 4.0, 62.5, 45, 0, 2, 4.0, {}),
    "far_1":     (839941, 6.0, 66.0, 60, 340, 2, 5.0, {}),
    "wind_1":    (843926, 4.0, 78.0, 160, 6000, 2, 5.0, {}),
    "wind_2":    (843928, 20.0, 82.0, 160, 6000, 2, 5.0, {}),
    "cicadas_1": (543958, 3.5, 35.5, 1500, 0, 2, 2.0, {}),
    "cicadas_2": (584218, 8.0, 50.0, 1500, 0, 2, 2.0, {}),
    "crickets_1": (819558, 4.0, 52.0, 2300, 7500, 2, 2.0, {}),
    "crickets_2": (700046, 12.0, 46.0, 2500, 12000, 2, 1.0, {}),
    "people_1":  (861594, 1.0, 39.0, 160, 1500, 1, 3.0, {"over": [11.3, 23.9]}),      # laid over itself twice, so that no word stands out
    "people_2":  (566891, 6.0, 57.0, 160, 1700, 1, 3.0, {"over": [17.7, 34.1]}),
    "stone_1":   (321571, 2.45, 10.4, 100, 0, 1, 0, {}),
    "stone_2":   (321571, 13.1, 21.2, 100, 0, 1, 0, {}),
    "stone_3":   (841053, 0.0, 9.7, 70, 0, 1, 0, {}),
    "stone_4":   (841053, 12.1, 16.4, 70, 0, 1, 0, {}),
    "stone_5":   (812116, 33.6, 37.0, 800, 0, 1, 0, {}),
    "wood_1":    (449427, 11.4, 19.6, 70, 0, 1, 0, {}),
    "wood_2":    (449427, 25.7, 34.1, 70, 0, 1, 0, {}),
    "wood_3":    (154465, 0.0, 5.0, 70, 0, 1, 0, {}),
    "saw_1":     (760611, 0.3, 7.0, 90, 0, 1, 0, {}),
    "saw_2":     (760611, 14.6, 21.6, 90, 0, 1, 0, {}),
    "hooves_1":  (182504, 5.4, 14.2, 110, 0, 1, 0, {"out": 1.2}),
    "hooves_2":  (813382, 0.08, 8.9, 110, 0, 1, 0, {}),
    "gulls_1":   (377107, 6.2, 14.2, 600, 0, 1, 0, {"in": 0.6, "out": 1.2}),
    "gulls_2":   (377107, 62.4, 71.4, 600, 0, 1, 0, {"in": 0.6, "out": 1.2}),
    "gulls_3":   (538015, 11.2, 18.6, 500, 0, 1, 0, {}),
    "bell_chapel": (815855, 19.72, 28.1, 250, 0, 1, 0, {"out": 1.5}),
    "bell_church": (816058, 54.85, 67.0, 220, 0, 1, 0, {"out": 3.0}),
    "bell_ship": (675694, 12.2, 16.6, 200, 0, 1, 0, {"out": 2.0}),                       # AHOY1: two slow strokes
}
LOOP, PHRASE, PEAK = -23.0, -28.0, -3.0


def read(p, a, b, ch):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-af", f"atrim={a}:{b}", "-ac", str(ch), "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).reshape(-1, ch).astype(np.float64)


def main(down, out, *only):
    os.makedirs(out, exist_ok=True)
    made = {}
    for name, (num, a, b, hp, lp, ch, ends, more) in SOURCES.items():
        if only and name not in only: continue
        x = read(f"{down}/{num}/a.ogg", a, b, ch)
        x -= x.mean(0)
        if hp: x = sosfiltfilt(butter(2, hp, "high", fs=R, output="sos"), x, axis=0)
        if lp: x = sosfiltfilt(butter(2, lp, "low", fs=R, output="sos"), x, axis=0)
        if ends:
            f = int(ends * R); n = len(x) - f
            t = np.linspace(0, np.pi / 2, f)[:, None]
            y = x[:n].copy()
            y[:f] = x[:f] * np.sin(t) + x[n:] * np.cos(t)
            x = y + sum(np.roll(y, int(s * R), axis=0) * 0.8 for s in more.get("over", []))
        else:
            i, o = int(more.get("in", 0.012) * R), int(more.get("out", 0.25) * R)
            x[:i] *= np.sin(np.linspace(0, np.pi / 2, i))[:, None] ** 2
            x[-o:] *= np.cos(np.linspace(0, np.pi / 2, o))[:, None] ** 2
        want = LOOP if ends else PHRASE
        L = pyln.Meter(R).integrated_loudness(x)
        g = min(want - L, PEAK - 20 * np.log10(np.abs(x).max()))
        x = x * 10 ** (g / 20)
        f = f"{out}/{name}.ogg"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", str(ch), "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact", f],
                       input=x.astype(np.float32).tobytes(), check=True)
        made[name] = [round(len(x) / R, 2), round(L + g, 1), round(20 * np.log10(np.abs(x).max()), 1), round(g, 1), os.path.getsize(f) // 1024]
        print(name, num, "s %.1f LUFS %.1f peak %.1f gain %+.1f  %d kB" % tuple(made[name]))
    print("all:", sum(m[4] for m in made.values()), "kB")


if __name__ == "__main__":
    main(*sys.argv[1:])
