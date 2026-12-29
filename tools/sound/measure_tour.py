#!/usr/bin/env python3
"""SOUND1: measures what the game put out at each place (tests/qa/place_sound.gd --into=FOLDER) and joins it to one tour.

  python3 -I tools/sound/measure_tour.py FOLDER OUT.mp3 OUT.jpg          (writes OUT.txt beside the mp3: which place from when to when)

A table: loudness (LUFS), its quietest and loudest three seconds, the peak, and the sharpest edge (see clicks()).
The tour is raised by one and the same amount throughout (RAISE), the music's part too, so what is louder there is louder in the game."""
import os, subprocess, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import stft
import pyloudnorm as pyln
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

RAISE = 12.0
TOUR = [("harbour", 13, "harbour,\ndawn, bell"), ("open", 11, "open\ncliff"), ("landing", 13, "boats\nland fish"), ("market", 13, "piazza,\nmarket"), ("works", 14, "building\nsite"), ("noon", 13, "noon\nbell"),
        ("trees", 9, "trees,\nsummer"), ("high", 11, "high\nabove"), ("zoom", 16, "from high\nto harbour"), ("night", 10, "night"), ("music", 22, "music\nbegins")]


def clicks(x):
    """How sharply the curve bends from one sample to the next, against the 20 ms round it, in each 2 ms. Hooves and hammers give up to about 25. A gap or a jump of the usual loudness gives 30 and more where it is quiet (tried: high above); in the surf it drowns and is not found."""
    d = np.abs(np.diff(x, 2, axis=0)).max(1)
    b = 88
    d = d[:len(d) // b * b].reshape(-1, b)
    r = np.sqrt((d ** 2).mean(1))
    near = np.array([np.median(r[max(0, i - 5):i + 6]) for i in range(len(r))])
    return d.max(1) / (near + 1e-6)


def main(folder, mp3, jpg):
    parts, rows, R = [], [], 0
    for name, secs, label in TOUR:
        R, x = wavfile.read(f"{folder}/{name}.wav")
        x = x.astype(np.float64) / 32768.0
        M = pyln.Meter(R)
        st = np.array([M.integrated_loudness(np.maximum(np.abs(x[i:i + 3 * R]), 1e-9) * np.sign(x[i:i + 3 * R] + 1e-12)) for i in range(0, len(x) - 3 * R, R)])
        st[~np.isfinite(st)] = -90
        jump = clicks(x)
        rows.append((name, M.integrated_loudness(x), st.min(), st.max(), 20 * np.log10(np.abs(x).max() + 1e-9), jump.max()))
        print("%-8s LUFS %6.1f  quietest 3 s %6.1f  loudest 3 s %6.1f  peak %6.1f dB  sharpest edge %.0f (a cut: over 30)" % rows[-1])
        a = len(x) - secs * R if name in ("market", "works", "night") else 0
        parts.append(x[a:a + secs * R].copy())
    f = R // 2
    ramp = np.sin(np.linspace(0, np.pi / 2, f))[:, None]
    out, at, times = np.zeros((0, 2)), 0, []
    for p in parts:
        p[:f] *= ramp; p[-f:] *= ramp[::-1]
        times.append(len(out) / R - (0.5 if len(out) else 0))
        out = np.vstack([out[:-f], out[-f:] + p[:f], p[f:]]) if len(out) else p
    y = out * 10 ** (RAISE / 20)
    print("tour %.0f s, peak %.1f dB after +%.0f dB" % (len(y) / R, 20 * np.log10(np.abs(y).max()), RAISE))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "2", "-i", "-", "-b:a", "192k", mp3], input=y.astype(np.float32).tobytes(), check=True)
    with open(os.path.splitext(mp3)[0] + ".txt", "w") as t:
        for (n, s, label), a in zip(TOUR, times):
            t.write("%d:%02d  %s\n" % (a // 60, a % 60, label.replace("\n", " ")))
    fig, (A, B) = plt.subplots(2, 1, figsize=(15, 6.4), sharex=True, gridspec_kw={"height_ratios": [2.2, 1.3]})
    m = out.mean(1)
    fr, tt, Z = stft(m, R, nperseg=2048, noverlap=0)
    V = 20 * np.log10(np.abs(Z) + 1e-9)
    A.pcolormesh(tt, fr[1:], V[1:], vmin=-125, vmax=-55, cmap="magma", shading="auto", rasterized=True)
    A.set_yscale("log"); A.set_ylim(50, 16000); A.set_ylabel("pitch (Hz)")
    M = pyln.Meter(R, block_size=0.4)
    s = int(0.4 * R); L = np.array([M.integrated_loudness(out[i:i + s + 10]) for i in range(0, len(out) - s - 10, s // 2)]); L[~np.isfinite(L)] = -75
    B.plot(np.arange(len(L)) * 0.2 + 0.2, L, color="#2a5d8f", lw=1.2)
    B.axhspan(-39, -29, color="#c99a3b", alpha=0.18, lw=0)
    B.text(len(out) / R * 0.69, -27.6, "shaded: the music, from its quiet to its loud passages", ha="center", fontsize=9, color="#7a5a16")
    B.set_ylim(-75, -24); B.set_ylabel("loudness (LUFS)"); B.set_xlabel("seconds"); B.grid(alpha=0.25)
    for (n, sec, label), a in zip(TOUR, times):
        A.text(a + 0.5, 14000, label, color="white", fontsize=9, va="top")
        for X in (A, B): X.axvline(a, color="white" if X is A else "#999999", lw=0.8, alpha=0.8)
    A.set_xlim(0, len(out) / R)
    A.set_title("The sound of the place: what the game puts out at eleven places, one after the other", fontsize=12)
    plt.tight_layout(); plt.savefig(jpg, dpi=78, pil_kwargs={"quality": 84})


if __name__ == "__main__":
    main(*sys.argv[1:4])
