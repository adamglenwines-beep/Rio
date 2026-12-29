shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, shadows_disabled, depth_draw_never;
// T3-net, try 2 (26 Dec 2026): the bag of the tartana's net with the fish in it (scripts/tar_catch.gd). UV: round it, and down it (0 = its neck in the two men's hands, 1 = its bottom).
// a, b: its neck at the after and the fore man; c: its middle; shape: half its width, half its height, how far its bottom is open (0 to 1), 1 = not to be seen. In the boat's own metres.
instance uniform vec3 a = vec3(0.0);
instance uniform vec3 b = vec3(0.0, 0.0, 0.3);
instance uniform vec3 c = vec3(0.0, -0.5, 0.15);
instance uniform vec4 shape = vec4(0.2, 0.25, 0.0, 0.0);
instance uniform vec3 water = vec3(0.0);         // as in tar_net.gdshader
uniform vec3 cord : source_color;
uniform vec3 sea : source_color = vec3(0.03, 0.16, 0.24);
uniform float meshes = 26.0;
uniform float close = 0.5;
uniform float deep = 0.55;
uniform vec2 heap = vec2(0.62, -1.55);           // where the net lies on the deck: it falls on that
varying float under;

float half_wide(float y, float z) {              // the hull (net.c half())
	float h = 1.6 * pow(max(1.0 - pow(abs(z) / 5.3, 2.6), 0.0), 0.62);
	return y < 0.0 ? h * (1.0 - 0.45 * clamp(y * y / 1.1, 0.0, 1.0)) : h;
}

void vertex() {
	float turn = UV.x * TAU;
	float v = UV.y;
	vec3 middle = (a + b) * 0.5;
	vec3 along = normalize(vec3(b.x - a.x, 0.0, b.z - a.z) + vec3(0.0, 0.0, 1e-4));
	vec3 down = normalize(c - middle + vec3(0.0, -1e-3, 0.0));
	vec3 side = normalize(cross(down, along));                                            // round it, also while it swings aslant over the rail
	vec3 out_ = cos(turn) * cross(side, down) + sin(turn) * side;
	float slack = 1.0 - smoothstep(0.10, 0.18, shape.x);                                  // empty: it hangs in folds
	float fold = 1.0 + (0.05 + 0.45 * slack) * sin(turn * 5.0 + 2.0 * v) + 0.06 * sin(turn * 11.0 + 5.0 * v);
	float lat = PI * (0.14 + 0.86 * v);
	vec3 pear = c - down * cos(lat) * shape.y + out_ * (sin(lat) * shape.x * fold * (0.80 + 0.28 * v) + shape.z * 0.13 * smoothstep(0.7, 1.0, v));
	vec3 neck = mix(a, b, smoothstep(-0.4, 0.4, cos(turn))) + out_ * 0.022;
	vec3 p = mix(neck, pear, smoothstep(0.0, 0.42, v));
	if (p.y < 0.90) {                                                                     // each piece on its own side of the planks: outside it lies against them, inside on deck or net
		float planks = half_wide(p.y, p.z);
		if (p.x > planks - 0.04) {
			p.x = max(p.x, planks + 0.03);
			p.y = mix(p.y, max(p.y, 0.92), smoothstep(planks + 0.12, planks - 0.10, c.x));    // most of it is over the rail: the rest is dragged over after it
		} else {
			vec2 d = (p.xz - heap) / vec2(0.62, 1.05);
			float floor_ = 0.47 + 0.34 * max(0.0, 1.0 - 0.75 * dot(d, d));
			p.x = min(p.x, planks - 0.11);
			p.y = max(p.y, floor_ + 0.02 + 0.03 * sin(turn * 3.0 + v * 4.0) * slack);
		}
	}
	vec3 w = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	under = 0.0;
	float top = (MODEL_MATRIX * vec4(p.x, water.x + water.y * p.x + water.z * p.z, p.z, 1.0)).y + 0.05;
	if (w.y < top && CAMERA_POSITION_WORLD.y > top + 0.25) {                            // under water: drawn on the water where the eye sees it (tar_net.gdshader)
		under = top - w.y;
		w.y = top - under * 0.72;
		w = CAMERA_POSITION_WORLD + (w - CAMERA_POSITION_WORLD) * ((CAMERA_POSITION_WORLD.y - top - 0.02) / (CAMERA_POSITION_WORLD.y - w.y));
	}
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * normalize(out_ * sin(lat) - down * cos(lat)), 0.0)).xyz);
}

void fragment() {
	NORMAL = dot(NORMAL, VIEW) > 0.0 ? NORMAL : -NORMAL;
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
	vec2 g = UV * vec2(meshes, meshes * 0.8);
	vec2 r = vec2(g.x + g.y, g.x - g.y);
	vec2 px = fwidth(r) + 1e-5;
	const float WIDE = 0.15;
	vec2 line = smoothstep(vec2(0.5 - WIDE) - px, vec2(0.5 - WIDE) + px * 0.2, abs(fract(r) - 0.5));
	float cover = mix(max(line.x, line.y), close, smoothstep(0.35, 0.9, max(px.x, px.y)));
	cover = max(cover, 0.95 * smoothstep(0.16, 0.04, UV.y));                             // its neck, gathered to a strand
	float fade = exp(-under * deep);
	ALBEDO = mix(sea, cord, fade * 0.8 + 0.2);
	ALPHA = cover * fade * (1.0 - shape.w);
}
