# V11 notes
Plan: one shared ShaderMaterial on mats["kit_glass"] (shaders/window_rooms.gdshader), per-window facts as instance uniforms (hours, room, curtain).
Rules: scripts/window_lights.gd + data/window_lights.json; drawing: scripts/window_rooms.gd; pictures: tools/windows/make_rooms.py -> godot/textures/windows/rooms.webp (2D array, 6 layers).
Each kit pane is local to its piece: x=0 middle, y=0 floor, so the shader knows the room from VERTEX.
