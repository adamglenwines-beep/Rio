"""Question 5: total time frozen against time played, per session, from Adam's freeze logs.
Usage: python freeze_totals.py <folder of freeze-*.log> [names of test-run logs to leave out...]"""
import re, sys, glob, os
from collections import defaultdict

folder = sys.argv[1]
tests = set(sys.argv[2:])
line_re = re.compile(r"^(\d\d):(\d\d):(\d\d) \| (.*?) \| day (\d+), speed (\S+) \| FREEZE (\d+) ms \| set off by: (.*?) \| redraws (\d+)")
any_re = re.compile(r"^(\d\d):(\d\d):(\d\d) \|")
start_re = re.compile(r"started \d{4}-\d\d-\d\dT(\d\d):(\d\d):(\d\d)")

def secs(h, m, s):
    return int(h) * 3600 + int(m) * 60 + int(s)

print("| Session (log) | Version | Played | Frozen (not counting start-up) | Share | Freezes | Days | Start-up freeze | Worst causes (total s, count) |")
print("|---|---|---|---|---|---|---|---|---|")
for f in sorted(glob.glob(os.path.join(folder, "freeze-*.log"))):
    name = os.path.basename(f)
    if name in tests:
        continue
    lines = open(f, encoding="utf-8", errors="replace").read().splitlines()
    st = start_re.search(lines[0])
    t0 = secs(*st.groups())
    last = t0
    prev = t0
    day_add = 0
    frozen = 0
    startup = 0
    n = 0
    days = set()
    version = ""
    by = defaultdict(lambda: [0, 0])
    for ln in lines[1:]:
        a = any_re.match(ln)
        if not a:
            continue
        t = secs(*a.groups()) + day_add
        if t < prev - 3600:          # past midnight
            day_add += 86400
            t += 86400
        prev = t
        last = t
        m = line_re.match(ln)
        if not m:
            continue
        version = m.group(4)
        ms = int(m.group(7))
        days.add(int(m.group(5)))
        if ms > 10000 and n == 0:     # the first frame after opening: loading the game
            startup += ms
            n += 1
            continue
        n += 1
        frozen += ms
        by[m.group(8)][0] += ms
        by[m.group(8)][1] += 1
    played = last - t0
    worst = sorted(by.items(), key=lambda kv: -kv[1][0])[:4]
    print("| %s | %s | %d min | %.0f s (%.1f min) | %.0f%% | %d | %d to %d | %.0f s | %s |" % (
        name, version, played / 60, frozen / 1000, frozen / 60000, 100 * frozen / 1000 / max(1, played), n,
        min(days) if days else 0, max(days) if days else 0, startup / 1000,
        "; ".join("%s %.0f s (%d)" % (c, v[0] / 1000, v[1]) for c, v in worst)))
