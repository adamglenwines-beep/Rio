shader_type canvas_item;
render_mode unshaded, blend_disabled;
// GROUND5 (29 Dec 2026): where people walk on one piazza, painted once from above into a small picture (scripts/trodden.gd) that shaders/paving.gdshader reads: red = trodden way, green = dirt round a stall,
// blue = worn track to the well, alpha above 0 = nearer than skirt_gap to an entrance. These are the words that stood in paving.gdshader before (PL4, LOOK3), where every dot of the piazza ran through them.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 trod_box = vec3(0.0, 0.0, 1.0);      // where the picture begins (x, z) and how wide it is, metres
uniform float wear = 0.0;              // 0 = the round floor under the well: its tracks bend as its ways do
uniform vec4 tracks[6];                // worn tracks: from an entrance (x, z) to the well (x, z)
uniform int track_n = 0;
uniform float track_w = 1.1;           // half the width of a worn track, metres
uniform float skirt_gap = 2.0;         // no ragged edge within this many metres of an entrance
uniform vec4 ways[24];                 // from a stall (x, z) to where one walks on from it (x, z)
uniform int way_n = 0;
uniform float way_w = 1.7;             // half the width of a trodden way, metres
uniform float under_r = 1.9;           // how far round a stall's middle it is dirty, metres

float off(vec2 p, vec4 line) {
	vec2 ab = line.zw - line.xy;
	return length(p - line.xy - ab * clamp(dot(p - line.xy, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0));
}

void fragment() {
	vec2 at = trod_box.xy + UV * trod_box.z;
	float b1 = texture(noise_tex, at * 0.013).r;
	float n1 = texture(noise_tex, at * 0.031 + vec2(0.55, 0.29)).g - 0.5;
	vec2 q = at + vec2(b1 - 0.5, n1) * 2.4;                                          // no way runs straight
	float walk = 0.0;
	float under = 0.0;
	for (int i = 0; i < way_n; i++) {
		walk = max(walk, 1.0 - smoothstep(way_w * 0.2, way_w * 1.3, off(q, ways[i])));
		under = max(under, 1.0 - smoothstep(under_r * 0.35, under_r, length(at - ways[i].xy) + n1 * 1.2));
	}
	vec2 t = wear > 0.5 ? at + (texture(noise_tex, at * 0.05).rb - 0.5) * 1.0 : q;      // tracks wander a little
	float tr = 0.0;
	float gate = 1000.0;
	for (int i = 0; i < track_n; i++) {
		tr = max(tr, 1.0 - smoothstep(track_w * 0.35, track_w, off(t, tracks[i])));
		gate = min(gate, length(at - tracks[i].xy));
	}
	COLOR = vec4(walk, under, tr, max(skirt_gap - gate, -8.0));
}
