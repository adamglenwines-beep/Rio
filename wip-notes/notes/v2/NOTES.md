# V2 notes (Less painting where it cannot be seen). Checkout /home/user/wt/light, branch wt-light, start 2c55ba29
## Found by reading Godot 4.7.2's source (in src/)
- With the corner shade (SSAO) on, Godot's first pass (depth) also writes every dot's direction and roughness, so it runs the WHOLE material for every dot, hidden ones
  too, and then the colours are painted. With it off, the first pass paints nothing (depth only). So switching SSAO off saves far more than the shade itself.
- The order of that first pass: material.render_priority (0 first, then 1, 2 ... ; negative wraps round to last), then shader, material, and only last a rough distance.
  So the order is as good as chance: ground, sea bed and sea can be painted one under the other. render_priority on the sea (1) and the bed (2) costs nothing.
- The colour pass tests depth EQUAL and writes no depth: a `discard` costs nothing there (hidden dots are thrown away before the shader).
- SSAO fades by itself from 50 to 300 m from the camera (project defaults): beyond 300 m it does nothing at all.
- Sky: mode automatic = one of about 7 steps a frame while anything of the sky changes.
## Tools
- layer/count.c -> libdots.so: a Vulkan layer that writes, for every pass of every frame, how many dots were painted (P w h colours samples format DOTS triangles ms) to $DOTS.
## FOUND, matters to everybody: in the cloud the corner shade is NOT in any picture of the PC renderer at the game's own setting (Picture: smooth)
The drawing program here (llvmpipe) knows 1 and 4 samples but not 2 ("smooth" = 2). Godot then draws with 1, but still adds the samples up as 2 (resolve.glsl), reads nothing, and SSAO finds
no corners: pictures with and without it are the same bit for bit. With 4 or 0 samples it works (t/ao.gd, t/ao2.gd, t/ao.jpg). A GTX 1050 Ti knows 2, so there it works: his game has corner
shade that no cloud picture at "smooth" ever showed. In tests/qa/less_painting.gd the pictures are drawn with 4 samples (--samples=4), everything else as in his game.
The first runs (count, zoom, 25 Dec 11:05) were with 2: their dots are right (their "noshade" pictures say nothing).
