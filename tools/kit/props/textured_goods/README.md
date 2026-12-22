# Textured goods (v1.305 and v1.306)
Scripts that made the 13 textured models (Blender 5.3 as `bpy`, OpenCV, gcc). Kept as they were run: they use working
folders beside themselves (`tex/`, `out/`, `out2/`), so run them in a copy of this folder, never here.
- `sim.c`: the cloth simulation for the sack. `gcc -O3 -march=native -ffast-math -fopenmp sim.c -o sim -lm`, then `./sim 5 0.056 a.bin 500 .74`
- `sack.py`, `sack_plain.py` (no patch, for the pile), `crate.py` (the fish crate), `trough.py`
- `a1.py barrel crate bench bollard coil` and `a2.py lemon_basket amphora net_heap display_bread sack_pile`
- `lib.py`, `kit2.py`: shared helpers and the wood, stone, clay and rope materials
