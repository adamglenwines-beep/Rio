# K8 rooms from Adam's two Gemini sheets (26 Dec 2026)
Plan: twelve layers (each room in two versions, order*2 = sheet 1 look, +1 = sheet 2 look); tools/windows/enlarge.py (Real-ESRGAN, run on GitHub: enl.sh) makes gemini-rooms-N-enlarged.webp; make_rooms.py cuts and mends;
version by wealth in data/window_lights.json. Room light matched to the old pictures' averages.
Scenes: sc.sh NAME --wall=12 --lit=1 --each=4.4 [--only=0,1] (small, here); town.sh NAME --hours --view (late save, GitHub). out/old, out/each_old = v1.441.
Cells, px of the sheets: sheet 1 room 1000x500: back 0-262, left 263-495, right 496-728, A 729-991 (rows 0-160); floor 0-262, T 263-525 (rows 161-392), ceil 526-728, B 729-991 (rows 161-320). Sheet 2 room 576x288: 0-151, -285, -419, 420-570; rows 0-92, 93-225/184. Grey = 59.
State 11:50: tool, shader, data (looks), test, first commit done; waits for the enlarged sheets from GitHub (logs/enl1.out, enl2.out -> in/), then copy to docs/mockups/windows-at-night/, run
  python3 tools/windows/make_rooms.py --sheet $K/w/new.jpg | tee $K/w/made.txt | python3 $K/putdata.py ; import ; sc.sh ; look. Old town pictures: out/old (same views in logs/old.out command).
11:55: first enlargements were garbage (ncnn borrows numpy memory; fixed). Sheets run again in 4 pieces: in/s1-0..2.png (rows y=0,500,1000, 400 high) and s2.png -> in/*-big.webp (x4, logs/*-b.out). Join with $K/join.py into docs/.../gemini-rooms-N-enlarged.webp (sheet 1 at 4000 wide, sheet 2 at 4608).
12:12 all committed; left: town pictures (out/new) -> rooms-street.jpg, timing (logs/time.log), full.out
12:20 only the timing (logs/time.log) is open; all checks passed, everything committed.
15:xx second round (judge's faults): T = table tops only (table_top), legs(), on_floor(), soften_glare(); views j1 (sc.sh) and judge's m1; town again out/new2 -> rooms-street.jpg; full2.out
All done 12:52: both sheets retaken (sheet.py, street.py), all checks passed (full2.out), committed.
