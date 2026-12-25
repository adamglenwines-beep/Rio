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
