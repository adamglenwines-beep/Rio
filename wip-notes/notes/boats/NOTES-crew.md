# Notes of the crew maker (T1)
Folder: tools/kit/props/big_boats/crew in the checkout. Run everything from there with $B/run.sh. Output in $B/out/crew_*.
- moves.py = what they do (Rope: one long take at rest, haul x3, rest, gather x3, rest, to the hatch, sits; Steer: a pose for each angle and look). boats.py = numbers from the rig block. fig.py = the figure (from net).
- quick.py / steer_look.py = quick bare films. dress.py <what> <boat> = the clothes (minutes, in the background).
- next: moments.py (which moments, crew.bin), godot/tools/bake_big_crew.gd -> crew.res (places in textures), crew_man.gdshader, crew_play.gd (rows and weights), check.py, README.
- 12:08: dressed: rope tartana, net tartana, tiller; rope leudo running (crew_dress_rope_leudo.log). After it: moments.py, check.py (slow, background), bake_big_crew.gd, crew_test.gd (--check headless; --row pictures), fill the @..@ marks in README.md, picture sheet in crew/pictures, commit crew.res.
- 14:02: DONE. Final crew.res baked 13:28 from crew.bin (270 moments); README in the crew folder is current; pictures out/crew_final.jpg (OpenGL, on the real hulls), out/crew_y*.jpg. The last bake has not been seen in the PC renderer (queue too long); the one of 12:57 was.
