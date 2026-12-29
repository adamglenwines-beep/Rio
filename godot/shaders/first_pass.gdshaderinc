// HI1 (28 Dec 2026): with the soft dark in corners on, Godot paints every solid thing twice: first only to find how far off each dot is and which way it faces, then in colour. A material that works out
// much for its colour did all of that work both times. FIRST_PASS says which of the two is going on: 0 in this one dot = the first (scripts/first_pass.gd turns it), and only for the player's own camera.
// In the first pass the plain direction of the shape is enough. Off (the dot stays white): everything as before.
global uniform sampler2D first_pass_dot : repeat_disable, filter_nearest;
global uniform vec4 first_pass_eye;                          // w: nearer than so many metres everything is worked out twice after all: there the shade in the joints of a paving follows its stones
#define FIRST_PAINTING (textureLod(first_pass_dot, vec2(0.5), 0.0).r < 0.5 && distance(CAMERA_POSITION_WORLD, first_pass_eye.xyz) < 0.02)
global uniform float first_pass_ground;                      // GROUND5: that limit for the ground, which can be much nearer
#define FIRST_PASS_GROUND (FIRST_PAINTING && -VERTEX.z > first_pass_ground)
#define FIRST_PASS (FIRST_PAINTING && -VERTEX.z > first_pass_eye.w)
// SEA5: the same however near: for the sea, whose dots all but none need the fine direction there
#define FIRST_PASS_NEAR_TOO FIRST_PAINTING
