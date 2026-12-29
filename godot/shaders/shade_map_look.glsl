#[compute]
#version 450
// LIGHT2: one square of the town as a small view straight from above saw it (scripts/shade_map.gd): how high everything is, half a metre a dot, and its colour.
// The middle one of nine dots counts, so a rope, a line of washing or a flagpole does not stand there as a wall.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D seen;
layout(set = 0, binding = 1) uniform sampler2D deep;
layout(set = 0, binding = 2, r32f) writeonly uniform image2D high;
layout(set = 0, binding = 3, rgba8) writeonly uniform image2D paint;
layout(push_constant) uniform P { ivec4 to; vec4 eye; };      // to: first dot of the big picture (x, y), how many dots, edge of the small view that is not used (its own dots). eye: near, far, how high it hangs, its dots to one of ours

void main() {
	ivec2 c = ivec2(gl_GlobalInvocationID.xy);
	if (c.x >= to.z || c.y >= to.z) { return; }
	ivec2 m = ivec2((vec2(c) + 0.5) * eye.w) + to.w;
	float h[9];
	vec3 col = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		ivec2 p = m + ivec2(i % 3, i / 3) - 1;
		float d = texelFetch(deep, p, 0).r;
		float v = max(eye.z - (eye.x + (1.0 - d) * (eye.y - eye.x)), 0.0);      // (the sea's floor counts as the sea)
		col += clamp(texelFetch(seen, p, 0).rgb, 0.0, 0.8);
		int k = i;
		for (; k > 0 && h[k - 1] > v; k--) { h[k] = h[k - 1]; }
		h[k] = v;
	}
	imageStore(high, to.xy + c, vec4(h[4]));
	imageStore(paint, to.xy + c, vec4(col / 9.0, 1.0));
}
