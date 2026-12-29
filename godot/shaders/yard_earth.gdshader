shader_type spatial;
render_mode cull_back;
#include "res://shaders/first_pass.gdshaderinc"
// V10 (26 Dec 2026): the ground of a back yard cut into the hill: trodden earth with fine gravel, and pebbles that gather along the walls
// (Adam's picture docs/mockups/house-foot). The pictures are made by tools/paving/make_yard.py; numbers: data/soft_foot.json yard.
// UV.x = metres to the nearest wall round the yard.

uniform sampler2D earth_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones_tex : repeat_enable, filter_linear_mipmap_anisotropic;      // red, green = lean, blue = height (0.5 = a pebble's edge), alpha = its number
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 colour : source_color = vec3(0.65, 0.58, 0.46);
uniform vec3 damp : source_color = vec3(0.5, 0.42, 0.32);
uniform vec3 pebble : source_color = vec3(0.7, 0.62, 0.5);
uniform float tile = 2.4;
uniform vec2 share = vec2(0.3, 0.95);     // of the pebbles that lie in the middle, and along the walls
uniform vec2 reach = vec2(0.25, 0.9);     // metres from the wall over which they grow fewer
uniform float punch = 1.0;                // how strongly the earth's light and dark come through
uniform float bump = 1.0;
uniform float heap = 0.8;                 // how thickly a second lot of larger pebbles lies along the walls
uniform float edge_dark = 0.2;            // how much of the damp colour lies right at the walls
uniform vec2 lift = vec2(1.2, 1.7);        // what the light from the sky is taken times, in the open and right at a wall: a yard is all corners, and the soft dark of corners made one brown hole of it
varying vec3 wp;
varying float up;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (!FIRST_PASS_GROUND) {                        // HI1: in the first of the two paintings the plain direction of the shape is enough
	vec2 uv = wp.xz / tile;
	float a = texture(noise_tex, wp.xz * 0.13 + vec2(0.31, 0.77)).r;
	float b = texture(noise_tex, wp.xz * 0.6 + vec2(0.11, 0.42)).g;
	vec3 e = texture(earth_tex, uv).rgb / 0.2140;                       // (1 = its middle grey)
	e = mix(vec3(dot(e, vec3(0.3, 0.6, 0.1))), e, 0.4);                 // (its patches of red and grey only faintly)
	vec3 col = colour * mix(vec3(1.0), e, punch) * mix(0.94, 1.06, a * 0.6 + b * 0.4);
	float d = max(UV.x, 0.0);
	float near = 1.0 - smoothstep(reach.x, reach.y, d + (b - 0.5) * 0.7);
	col = mix(col, col * damp / colour, clamp(near * 0.35 + edge_dark * pow(clamp(1.0 - d / 0.3, 0.0, 1.0), 2.0), 0.0, 1.0));
	// the pebbles: those whose number is below the share wanted here
	vec4 s = texture(stones_tex, uv);
	float lies = step(s.a, mix(share.x, share.y, near) * mix(0.6, 1.3, a));
	vec2 turned = vec2(1.0);
	float by_wall = 1.0 - smoothstep(0.12, 0.7, d + (a - 0.5) * 0.5 + (b - 0.5) * 0.4);
	if (by_wall > 0.0 && s.b * lies < 0.2) {                                       // (try 3: in heaps along the walls, half as large again)
		vec4 t = texture(stones_tex, vec2(uv.y * 0.66 + 0.37, -uv.x * 0.66 + 0.21));
		if (t.a < by_wall * heap * 1.3) {
			s = t;
			lies = 1.0;
			turned = vec2(-1.0, 0.0);
		}
	}
	float on = (turned.x < 0.0 ? smoothstep(0.24, 0.36, s.b) : smoothstep(0.40, 0.54, s.b)) * lies;
	float clear = 1.0 - smoothstep(0.004, 0.012, length(fwidth(wp.xz)));         // (metres a dot of the picture covers: from further off the ring round a small pebble was all one saw of it, a dark pit)
	col *= 1.0 - mix(0.22, 0.6, clear) * clamp(s.b * 2.0, 0.0, 1.0) * (1.0 - on) * lies * (turned.x < 0.0 ? 1.5 : 1.0);      // the soft dark round it
	float id = fract(s.a * 37.7);
	col = mix(col, pebble * mix(turned.x < 0.0 ? 0.6 : 0.8, 1.4, id) * mix(vec3(1.0), vec3(0.88, 0.95, 1.06), step(0.7, fract(s.a * 91.3))), on);
	up = mix(lift.x, lift.y, pow(clamp(1.0 - d / 0.8, 0.0, 1.0), 1.5));
	ALBEDO = col * up;
	vec2 lean = (s.rg - 0.5) * 2.0 * on * bump;
	lean = turned.x < 0.0 ? vec2(-lean.y, lean.x) : lean;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(lean.x, 1.0, lean.y)), 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	}
}

// The sun and the lamps are not lifted with it.
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / (PI * up);
}
