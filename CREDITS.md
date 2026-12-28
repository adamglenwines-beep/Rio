# Credits and third-party notices

Everything here must also appear in the game's own credits (Adam, 10 Dec 2026). The list the
game reads is `godot/data/credits.json`; the full licence texts are in `godot/licences/`.
Textures, models and other assets are listed in `ASSETS.md`.

## Code adapted from other projects

### Emil Jerkovic: godot-water-shader (MIT licence)
- Source: https://github.com/emilje/godot-water-shader (read at commit `41816f5`, 26 Nov 2026).
- Licence: MIT, copyright 2026 Emil Jerkovic. Full text, unchanged:
  `godot/licences/emilje-godot-water-shader-LICENSE.txt`.
- **State on 10 Dec 2026: none of his code is in the game yet.** The rolling sea
  (`godot/scripts/sea.gd`, `godot/shaders/water.gdshader`) was written for Borgo using the same
  well-known method (Gerstner waves) that his tutorials teach. Adam has agreed to adapting his
  lingering-foam method next.
- **Rule for whoever adapts it:** the MIT licence requires his copyright notice and the licence
  text to stay with any copy or substantial part of his code. So: keep the licence file above;
  put a comment naming him, the repository and the licence at the top of every file that holds
  adapted code; list those files here; and keep his entry in `godot/data/credits.json` so the
  in-game credits show it.
- **Do not copy his image files** without checking each one. `textures/sea_foam.png` has no stated
  source in his repository. The sky picture there is named like a Poly Haven sky; Borgo does
  not need either.

## Leaf, flower and vegetable pictures (godot/kit/props/plants/plants_atlas.png)
- The 36 leaves, flowers and vegetables were made with Gemini by Adam (28 Dec 2026) and cut out by `tools/kit/props/plants_tex.py`. The clay, soil, bark, iron and cactus skin in the same
  picture are painted by that script.

## Music (godot/music/, each file with its licence beside it)
The files are as published: in the game they are only played, turned up or down and faded in and out.
- Antonio Vivaldi, "Winter", Largo. **John Harrison with the Wichita State University Chamber Players.** Creative Commons
  Attribution-ShareAlike 3.0 (https://creativecommons.org/licenses/by-sa/3.0/); the recording stays under that licence.
  https://archive.org/details/The_Four_Seasons_Vivaldi-10361
- Gaetano Braga, "Angel's Serenade", a record of 1905. **Valentine Abt**, mandolin, with orchestra. Public Domain Mark.
  https://commons.wikimedia.org/wiki/File:Valentine_Abt_-_AngelsSerenade1905.ogg (file from the source named there,
  https://archive.org/details/AngelsSerenadeByValentineAbt1905).

## Models

### The MakeHuman project: the townspeople's bodies (CC0)
- The new man and woman (`godot/kit/people/people.res`, v1.335) are built on the MakeHuman base mesh, its shapes and bone weights,
  taken from the Python package `anny` 0.6.2 (`anny/data/mpfb2`), whose own LICENSE.md says CC0. http://www.makehumancommunity.org
- CC0 asks for no credit; it is given all the same. How they were made: `tools/kit/people/new/README.md`.
- Their walk is the game's own, from Quaternius' Universal Animation Library (CC0).

## Methods learned from, no code copied
- Antz, "Endless Ocean with Buoyancy" (Godot forum, itch.io): no licence stated and no source
  published, so nothing is copied; the ideas (one endless sea, boats floated by script, works in
  every renderer) are common methods built afresh here.
- Jerry Tessendorf, "Simulating Ocean Water" (SIGGRAPH course notes): the foam-where-waves-pinch idea.
