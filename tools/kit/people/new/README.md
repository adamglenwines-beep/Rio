# The new man and woman (22 Dec 2026)

How `godot/kit/people/people.res` and the four pictures beside it were made. The finished files are in the repo; this is only
needed to change them. The scripts were written for a cloud workspace and have its paths in them (`/home/claude/w`).

- **Body:** the MakeHuman base mesh, its shapes and bone weights (CC0), taken from the Python package `anny` 0.6.2
  (`anny/data/mpfb2`, its own LICENSE.md says CC0). `body.py`.
- **Walk and standing:** the game's own, from `kit/people/test/villager.glb` (Quaternius' Universal Animation Library, CC0).
  `src_anim.py`.
- **Clothes:** cut from the body and let fall with a small cloth solver (`xpbd.c`, `xp.py`); her skirt is simulated through the
  walk (`frames.py`). `man_build.py`, `woman_build.py`, `parts.py`.
- **Colours and cloth:** worked out in Blender (`mats.py`, `mats_w.py`), then baked on to light models by `low.py`.
- **Order:** `src_anim.py`, `man_build.py`, `woman_build.py`, `low.py man 2048`, `low.py woman 2048`, `frames.py man`,
  `frames.py woman`, `pack.py` (writes `man.bin`, `woman.bin` and the pictures), then `godot/tools/bake_people.gd`.
  Needs `pip install bpy scipy opencv-python-headless`, and
  `gcc -O3 -march=native -ffast-math -shared -fPIC xpbd.c -o xpbd.so -lm`.

## The mule (23 Dec 2026)

Everything about him is made here; no outside model is used. `mule_sculpt.py` (the body, as joined muscles and bones), `mule_build.py` (hooves,
ears, mane, tail, harness, simulated bags), `mats_m.py` and `mscene.py` (coat and cloth), `mule_low.py` (light model and pictures),
`mule_frames.py` (bones and walk), `pack.py mule`, then `godot/tools/bake_people.gd -- mule`. Also needs `pip install scikit-image`.

## The cart (23 Dec 2026)

`cart_build.py` (cart, harness, cover, loads from the game's own props), `mats_c.py` and `cscene.py` (wood, canvas), `cart_low.py` (light model and pictures,
about 13 minutes), `cart_mend.py` (one hem of the canvas; work from copies named `cart_albedo0.png` and so on), `cart_frames.py`, `pack.py cart`, then
`godot/tools/bake_people.gd -- cart`. The wheel is made as one third and copied, so that a stride can end where it began.
