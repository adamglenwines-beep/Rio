shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, world_vertex_coords;
// T2: the wake of a moving tartana or leudo (scripts/wakes.gd; numbers in data/big_boats.json, block "wake"). One strip that starts at the bow, lies
// along both sides of the hull and goes on over the places the stern has been. The graphics card lays it on the water: every point does the sums
// the sea does (roll_calm, roll_set, bend and the waves of water.gdshader; scripts/sea.gd height_at does them too: change all three together).
// UV.x = across, -1 to 1. UV.y = along: 0 bow, 1 stern, then 1 more for each point of `trail`.

const int POINTS = 24;                       // scripts/wakes.gd has the same number

// from the sea's own material (scripts/wakes.gd copies them)
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_age_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shore_tex : repeat_disable, filter_linear;
#include "res://shaders/isles.gdshaderinc"
#include "res://shaders/shore_waves.gdshaderinc"
uniform vec4 shore_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform int roll_count = 0;
uniform vec4 roll_a[8];
uniform vec4 roll_b[8];
uniform float roll_time = 0.0;
uniform float roll_calm_from = 2.0;
uniform float roll_calm_to = 34.0;
uniform float roll_shore_min = 0.0;
uniform float roll_bump = 1.0;
uniform float roll_bend = 0.0;
uniform float polish_on = 0.0;
uniform vec2 set_dir = vec2(0.0, -1.0);
uniform float set_k = 0.02;
uniform float set_w = 0.05;
uniform float set_amount = 0.0;
uniform float set_from = 25.0;
uniform float wave_far_from = 400.0;
uniform float wave_far_to = 1000.0;
uniform vec3 sea3_foam : source_color = vec3(0.90, 0.94, 0.94);
uniform vec3 sea3_air : source_color = vec3(0.45, 0.74, 0.72);
uniform sampler2D hull_tex : repeat_disable, filter_linear;
uniform float hull_reach[8];                              // (as in water.gdshader: eight kinds of hull, 16 rows of the picture each)
uniform float hull_low = -0.6;
uniform float hull_high = 0.9;
uniform float hull_inset = 0.015;

// where the sea's grid lies: its middle (x, z), how far it is stretched, the height of still water
uniform vec4 grid = vec4(0.0, 0.0, 1.0, 0.0);
uniform float grid_even = 1.0;                 // SEA5: Sea._even
uniform vec3 grid_cells = vec3(1.0, 56.0, 1.07);          // water.json rolling.mesh: cell, inner, grow

// the boat, every frame
uniform vec4 boat = vec4(0.0, 0.0, 0.0, 1.0);             // its middle (x, z) and the way it points (x, z)
uniform vec3 lies = vec3(0.0);                            // how it lies on the water: its roll, its pitch (radians) and its height, as water.gdshader has them
uniform float strong = 0.0;                               // 0 lies still, 1 at full speed
uniform float now = 0.0;                                  // seconds; stands still on pause
uniform int kind = 0;                                     // its row in hull_tex
uniform vec4 trail[24];                                   // where the stern was, newest first: x, z, when, how strong
uniform float spacing = 1.0;                              // metres from one to the next
uniform float run = 0.0;                                  // metres the stern had gone when it laid the newest one: so the foam's picture stays where it was laid

// the look: data/big_boats.json wake
uniform float life = 8.0;
uniform float longest = 18.0;
uniform vec2 wide = vec2(2.2, 3.6);                       // half its width in metres: at the stern, at its end
uniform float beam = 1.4;                                 // half the hull's width at the water
uniform vec2 tile = vec2(6.0, 3.0);                       // metres of one copy of the foam picture, along and across: it lies in streaks
uniform float milk = 0.35;                                // how far the pale water goes from the sea's bubble colour to foam's
uniform float bow = 0.8;
uniform float sides = 0.6;
uniform float middle = 0.8;
uniform float arms = 0.6;
uniform float lace = 0.2;
uniform float bubbles = 0.3;
uniform float most = 0.9;
uniform vec2 gone = vec2(230.0, 330.0);
uniform float nearer = 0.05;                              // it is drawn as if it lay so many metres nearer the eye, so that the sea does not cut through it

varying vec2 at;
varying float lifted;                                     // by what share of the way to the eye the strip is drawn nearer than it lies
varying float high;                                       // the water's height there
varying float across;                                     // metres from the middle line
varying float half_w;
varying float worn;                                       // 0 fresh, 1 gone
varying float force;
varying vec2 tilt;
varying float along;                                      // metres along the course, the same for a spot of water all the time it is seen

vec2 bend(vec2 p) {
	return p + roll_bend * vec2(sin(p.y * 0.023 + 1.1) + 0.5 * sin(p.y * 0.061 + p.x * 0.013), sin(p.x * 0.019 + 0.4) + 0.5 * sin(p.x * 0.053 - p.y * 0.017));
}

// BW1: what is left of the swell behind walls and in coves (roll_left in the sea's shader)
float left(vec2 p) {
	vec3 spot = shore_spot(p);
	return spot.z > 0.5 && shore_beat.z > 0.5 ? shore_left(textureLod(shore_waves, spot.xy, 0.0).g) : 1.0;
}

float shore(vec2 p) {
	vec3 spot = isle_spot(p);
	return spot.z > 0.5 ? textureLod(shore_tex, (spot.xy - shore_rect.xy) * shore_rect.zw, 0.0).r : 1000.0;
}

// the water at a spot of the world: x, z = its slope, y = its height over still water. The waves slide the water as well as lifting it, so
// the bit of water that is at p now is found by stepping back, as Sea.height_at does.
vec3 water_at(vec2 p, vec2 eye) {
	vec2 q = p;
	float far = polish_on > 0.5 ? 1.0 - smoothstep(wave_far_from, wave_far_to, length(p - eye)) : 1.0;
	vec2 g = abs(p - grid.xy) / grid.z;
	float gd = max(g.x, g.y);
	float sp = (gd < grid_cells.y ? grid_cells.x : grid_cells.x + (gd - grid_cells.y) * (grid_cells.z - 1.0)) * grid_even;
	vec3 r = vec3(0.0);
	for (int s = 0; s < 5; s++) {
		float calm = mix(roll_shore_min, 1.0, smoothstep(roll_calm_from, roll_calm_to, shore(q))) * far * left(q);
		float env = polish_on > 0.5 ? 1.0 + set_amount * sin(set_k * dot(set_dir, q) - set_w * roll_time + 0.4) : 1.0;
		vec2 qb = bend(q);
		vec2 off = vec2(0.0);
		r = vec3(0.0);
		for (int i = 0; i < roll_count; i++) {
			float amp = roll_a[i].w * smoothstep(4.0 * sp, 8.0 * sp, roll_b[i].w) * calm;
			float f = roll_a[i].z * dot(roll_a[i].xy, qb) - roll_b[i].y * roll_time + roll_b[i].z;
			off += roll_a[i].xy * (roll_b[i].x * amp * cos(f));
			r.y += amp * (roll_b[i].w >= set_from ? env : 1.0) * sin(f);
			r.xz += roll_a[i].xy * (roll_a[i].z * amp * cos(f));
		}
		q = p - off;
	}
	return r;
}

// the strip's middle line and what it is like there, at point i of the trail (0 = the stern now)
vec4 point(int i, vec2 stern) {
	return i <= 0 ? vec4(stern, now, strong) : trail[min(i, POINTS) - 1];
}

void vertex() {
	float reach = hull_reach[clamp(kind, 0, 7)];
	vec2 h = boat.zw;
	vec2 stern = boat.xy - h * reach;
	vec2 mid;
	vec2 dir;
	if (UV.y <= 1.0) {
		mid = boat.xy + h * reach * mix(1.03, -1.0, UV.y);        // (it ends where the trail begins: 3 % past it, the two lay double, a pale bar behind the stern)
		dir = h;
		worn = 0.0;
		force = strong;
		half_w = wide.x;
		along = run + distance(stern, trail[0].xy) + 2.0 * reach * (1.0 - UV.y);
	} else {
		float r = UV.y - 1.0;
		int i = int(floor(r + 0.001));
		float part = r - float(i);
		vec4 a = point(i, stern);
		vec4 b = point(i + 1, stern);
		vec4 c = point(i - 1, stern);
		vec4 d = point(i + 2, stern);
		mid = mix(a.xy, b.xy, part);
		// which way the strip runs here: over the neighbours, so that it bends without corners; at the stern, the way the boat points
		vec2 da = i == 0 ? h : c.xy - b.xy;
		vec2 db = a.xy - d.xy;
		da = length(da) > 0.01 ? normalize(da) : h;
		db = length(db) > 0.01 ? normalize(db) : da;
		dir = mix(da, db, part);
		dir = length(dir) > 0.01 ? normalize(dir) : h;
		float first = distance(stern, trail[0].xy);
		float metres = r <= 1.0 ? r * first : first + (r - 1.0) * spacing;
		along = r <= 1.0 ? run + (1.0 - r) * first : run - (r - 1.0) * spacing;
		float age = now - mix(a.z, b.z, part);
		worn = 1.0 - (1.0 - min(metres / longest, 1.0)) * (1.0 - clamp(age / life, 0.0, 1.0));
		force = mix(a.w, b.w, part);
		half_w = mix(wide.x, wide.y, pow(worn, 0.8));
	}
	across = UV.x * half_w;
	at = mid + vec2(-dir.y, dir.x) * across;
	vec3 w = water_at(at, CAMERA_POSITION_WORLD.xz);
	tilt = w.xz;
	VERTEX = vec3(at.x, grid.w + w.y, at.y);
	high = VERTEX.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
	vec3 v = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - VERTEX;
	float d = length(to);
	float up = nearer * max(1.0, grid.z * 0.7) / clamp(to.y / d, 0.12, 1.0);
	lifted = min(up / d, 0.2);
	POSITION = PROJECTION_MATRIX * vec4(v * (1.0 - lifted), 1.0);
}

// Is this bit of the strip inside the boat? The strip lies a little nearer the eye than the sea, and a gozzo's floor lies lower than the water: without this, foam lay in the boat
// (Adam, 26 Dec 2026). The same sum by which water.gdshader leaves the sea out of a hull.
bool aboard(vec2 p, float y) {
	int k = clamp(kind, 0, 7);
	vec2 dv = p - boat.xy;
	vec3 q = vec3(dv.x * boat.w - dv.y * boat.z, y - lies.z, dot(dv, boat.zw));
	float c = cos(lies.y);
	float s = sin(lies.y);
	q = vec3(q.x, q.y * c - q.z * s, q.y * s + q.z * c);
	c = cos(lies.x);
	s = sin(lies.x);
	q = vec3(q.x * c + q.y * s, -q.x * s + q.y * c, q.z);
	if (q.y < hull_low || abs(q.z) > hull_reach[k]) {
		return false;
	}
	float row = clamp((q.y - hull_low) / (hull_high - hull_low), 0.0, 1.0) * 15.0 + 0.5 + float(k) * 16.0;
	float along_ = (q.z / hull_reach[k] * 0.5 + 0.5) * 63.0 + 0.5;
	return abs(q.x) < textureLod(hull_tex, vec2(along_ / 64.0, row / 128.0), 0.0).r - hull_inset;
}

void fragment() {
	vec3 lies_at = vec3(at.x, high, at.y);
	vec3 seen_at = mix(lies_at, CAMERA_POSITION_WORLD, lifted);        // (foam outside the far planks must not show through them either)
	if (aboard(lies_at.xz, lies_at.y) || aboard(seen_at.xz, seen_at.y)) {
		discard;
	}
	float sd = shore(at);
	float show = smoothstep(0.05, 0.8, sd) * (1.0 - smoothstep(gone.x, gone.y, distance(CAMERA_POSITION_WORLD.xz, at)));
	float side = abs(across);
	float px = max(length(dFdx(at)), length(dFdy(at)));
	vec3 n1 = texture(noise_tex, at * 0.11 + vec2(0.0, now * 0.004)).rgb;
	vec3 n2 = texture(noise_tex, at * 0.37 + vec2(0.31, now * 0.007)).rgb;
	float ragged = (n1.r - 0.5) * 2.4 + (n2.g - 0.5) * 1.6;           // metres its edges wander
	float amt = 0.0;
	float soft = 0.0;                                                 // bubbles under the surface: a pale tint
	if (UV.y < 1.0) {
		// along the hull: foam from the stem, along the planks, wider towards the stern
		int k = clamp(kind, 0, 7);
		float row = clamp((0.05 - hull_low) / (hull_high - hull_low), 0.0, 1.0) * 15.0 + 0.5 + float(k) * 16.0;
		float skin = textureLod(hull_tex, vec2(((1.0 - 2.0 * UV.y) * 0.5 + 0.5) * 63.0 / 64.0 + 0.5 / 64.0, row / 128.0), 0.0).r;
		float e = side - skin + ragged * 0.06;
		float w0 = mix(0.35, 0.95, UV.y);
		float stem = smoothstep(0.42, 0.05, UV.y) * force;             // white at the bow only when it goes fast
		amt = max(sides * (1.0 - smoothstep(0.1, w0, e)) * smoothstep(0.02, 0.2, UV.y), bow * stem * (1.0 - smoothstep(0.1, 0.30 + 0.45 * UV.y * 2.0, e)));
		soft = 0.7 * (1.0 - smoothstep(0.0, w0 * 1.6, e));
	}
	// behind: the churned middle, two arms going apart, and lace between them
	float old = UV.y < 1.0 ? 0.0 : worn;
	float left = 1.0 - old;
	float born = smoothstep(0.35, 1.0, UV.y);                          // the arms leave the hull where it is widest
	float line = mix(beam + 0.25, wide.x * 0.80, born) * (UV.y < 1.0 ? 1.0 : half_w / wide.x);
	float thick = mix(0.30, 0.62, old);
	// (the two arms wander and come and go: two clean lines side by side look like the hem of a ribbon)
	vec3 n3 = texture(noise_tex, vec2(along * 0.075, across * 0.21) + n1.rg * 0.10).rgb;
	float torn = smoothstep(0.38, 0.62, n3.r * 0.65 + n2.b * 0.35);
	float arm = exp(-pow((side + ragged * mix(0.2, 0.75, old) - line) / thick, 2.0)) * born * mix(1.0, mix(0.35, 1.15, torn), smoothstep(0.0, 0.25, old));
	float back = smoothstep(0.92, 1.06, UV.y);
	float band = mix(beam * 0.42, half_w * 0.62, sqrt(old));
	float mid = exp(-pow((side + ragged * 0.3) / band, 2.0)) * back;
	float inside = (1.0 - smoothstep(0.35, 1.0, (side + ragged * 0.9) / half_w)) * back;
	amt = max(amt, max(middle * mid * pow(left, 1.5), arms * arm * pow(left, 1.1)));
	amt = max(amt, lace * inside * left);
	soft = max(soft, (0.8 * mid + 0.25 * inside + 0.12 * arm) * pow(left, 1.8));
	float hem = 1.0 - smoothstep(0.7, 1.0, abs(UV.x));
	amt = clamp(amt * mix(0.72, 1.2, n1.g) * force * hem * show, 0.0, most);
	// the pale water lies in torn patches along the course, never as an even pane (that is what one sees of it from 150 m)
	soft *= force * hem * show * mix(0.08, 1.5, torn);
	// foam that wears from thick white through lace to nothing, as all the sea's foam does
	vec2 f = texture(foam_age_tex, vec2(along, across) / tile + (n1.gb - 0.5) * 0.12).rg;
	float farf = smoothstep(0.14, 0.8, px);
	float edge = 0.09 + 0.12 * (1.0 - amt);
	float c = smoothstep(1.0 - amt - edge, 1.0 - amt + edge, f.r) * smoothstep(0.0, 0.06, amt);
	float dense = clamp((f.r - (1.0 - amt)) * 2.2, 0.0, 1.0);
	vec2 fm = vec2(mix(c, amt * (0.35 + 0.65 * f.r), farf), mix(dense * (0.72 + 0.28 * f.g), 0.6, farf));
	float foam = fm.x * mix(0.62, 0.95, fm.y);
	float air = clamp(soft * bubbles, 0.0, 1.0);
	float a = 1.0 - (1.0 - air) * (1.0 - foam);
	ALBEDO = (mix(sea3_air, sea3_foam, milk) * air * (1.0 - foam) + sea3_foam * mix(0.80, 1.0, fm.y) * foam) / max(a, 0.001);
	ALPHA = a;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-tilt.x * roll_bump, 1.0, -tilt.y * roll_bump)), 0.0)).xyz);
	ROUGHNESS = mix(0.35, 0.7, foam);
	SPECULAR = mix(0.4, 0.15, foam);
}
