# H1 first half, wt-gozzo (merged with godot-v1 v1.357; all 92 rule tests pass)
- Done: bake (tools/kit/props/gozzo_new, godot/tools/bake_gozzo.gd), kit/props/gozzo, rowing.gd, gozzo_new.gd, shaders, data/gozzo.json, switch, tests, qa script, docs/progress/plots-checks-cliffs/h1-gozzo-rowing.jpg.
- Running: gozzo/town.sh p4 (moored,buoy,beach,night, old+new) then t2 (--time). Then: look at p4, sheet h1-gozzo-places.jpg, late save once (shot.sh t1 900 --time --turns=3 --frames=5), commit, StructuredOutput.
- Finished: late save counted; frame time only measured in the new town (cloud, noisy).

# After the fresh look (24 Dec, 02:10 on): the big and middle faults
- Two boats in one place (big): the PICTURE SCRIPT's fault, not the game's. tests/qa/gozzo.gd shared out berths without asking where the town's own three idle boats lay. Now it
  gives them all places together. `--water` looks for it: 0 of 21 in the new town, 0 of 12 in the late save.
- Rope off its buoy (middle, real): the rope hung stiffly on the boat and went up and over with it. Now each rope corner knows how far along it is and where its end is tied
  (Mooring._rope, shaders/rope.gdshader): deck, bollard and buoy ends stay put. Buoys ride the swell (Mooring.ride, called by Sea.after once the boats are lifted; data/mooring.json buoy.rides).
- Blades (middle, real): the outer part of each oar turns on its pin to meet the water that is there (GozzoNew.dip, shaders/oar.gdshaderinc; data/gozzo.json oars.dip), and the wet part is
  drawn once more over the sea, bluer and fainter (shaders/oar_under.gdshader, a second pass on the oars). No splash or ring: Adam put those off ("leave other things for now").
- Bow at the dock (middle): the angle of the picture. Over 90 s of swell no bow comes nearer than 0.93 m (picture moored-above). What was wrong was the rope over the planks: mended as above.
- Slits with the sea in them (small): the boat is drawn from both sides now, the inside of the planking dark.
- Commands: gozzo/hl.sh NAME 400 --water [--qasave=late] (numbers, no window, half a minute); gozzo/town.sh NAME 1500 --only=... (pictures); gozzo/mini.gd (the boat alone on a blue plane, seconds).
- State 03:40: all mended, 14 boat tests pass, pictures in gozzo/n1 (moored, buoy, above) and gozzo/n2 (rowing, final blades), sheets in the repo redone (gozzo/patch.py). Nothing half done.
  Not looked at again: frame time in the PC renderer (script part: 0.5 to 0.8 ms for 18 boats all rowing within 90 m on this machine, headless; none of it for boats out of the picture).
