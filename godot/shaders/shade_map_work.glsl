#[compute]
#version 450
// LIGHT2: the map of light is worked out here, a slice in each picture (scripts/shade_map.gd; the way: docs/mockups/light-map/README.md).
// what 0: up to what height each spot lies in the shadow of something (for this hour's sun).
// what 1: for the points of one layer: how much sky is seen from there and how much sunlight comes back from the ground and the walls round about, in six directions.
// what 2: points inside a house, a hill or under an arch take what their neighbours in the open have, darker with every step in.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D high;
layout(set = 0, binding = 1) uniform sampler2D paint;
layout(set = 0, binding = 2) uniform sampler2D land;           // the land far round, coarse
layout(set = 0, binding = 3, r32f) uniform image2D dark;
layout(set = 0, binding = 4, rgba8) uniform image3D map;
layout(push_constant) uniform P {
	vec4 box;       // the corner of the box of points (m), layers
	vec4 hm;        // the corner of the picture of heights (x, z), metres a dot, metres between two layers
	vec4 lm;        // the same of the coarse land (x, z), metres a dot; how much light from the sky the ground throws back
	vec4 sun;       // the way to the sun; how many metres are looked round
	ivec4 at;       // first point (x, z), layer, what
	ivec4 size;     // points (x, z), dots of the picture of heights (x, y)
	vec4 wall;      // the colour of a wall; how many directions are looked in
	vec4 keep;      // times this before it is written down: sunlight, sky; how dark one step in under an arch is; how far narrow places are lifted (1: as in nature, 0.5: the root of it)
};
const float PI = 3.14159265;

float land_h(vec2 p) {
	return textureLod(land, (p - lm.xy) / (lm.z * vec2(textureSize(land, 0))), 0.0).r;
}
float top(vec2 p) {
	ivec2 c = ivec2(floor((p - hm.xy) / hm.z));
	if (c.x < 0 || c.y < 0 || c.x >= size.z || c.y >= size.w) { return land_h(p); }
	return texelFetch(high, c, 0).r;
}
bool lit(vec2 p, float y) {
	ivec2 c = ivec2(floor((p - hm.xy) / hm.z));
	if (c.x < 0 || c.y < 0 || c.x >= size.z || c.y >= size.w) { return true; }
	return y + 0.25 >= imageLoad(dark, c).r;
}
vec3 colour(vec2 p) {
	ivec2 c = ivec2(floor((p - hm.xy) / hm.z));
	if (c.x < 0 || c.y < 0 || c.x >= size.z || c.y >= size.w) { return vec3(0.22, 0.19, 0.12); }
	return texelFetch(paint, c, 0).rgb;
}
float part(float e) { return e * 0.5 + sin(2.0 * e) * 0.25; }        // what a wall gets from a stripe of the sky up to the height e
float sq(float e) { float s = sin(e); return s * s * 0.5; }          // and level ground

void shadows(ivec2 c) {
	if (c.x >= size.z || c.y >= size.w) { return; }
	vec2 p = hm.xy + (vec2(c) + 0.5) * hm.z;
	float flat_ = length(sun.xz);
	float most = -1.0e6;
	if (flat_ > 0.01 && sun.y > 0.0) {
		vec2 w = sun.xz / flat_;
		float up = sun.y / flat_;
		float d = hm.z;
		for (int k = 0; k < 220 && d < 420.0; k++) {
			most = max(most, top(p + w * d) - d * up);
			d += d < 70.0 ? hm.z : lm.z;
		}
	}
	imageStore(dark, c, vec4(most));
}

void put(ivec3 q, int way, vec4 v) {
	imageStore(map, ivec3(q.xy, q.z + way * int(box.w)), clamp(vec4(v.rgb * keep.x, pow(max(v.a, 0.0), keep.w) * keep.y), 0.0, 1.0));
}

void point(ivec3 q) {
	vec3 p = vec3(box.x + float(q.x) + 0.5, box.y + (float(q.z) + 0.5) * hm.w, box.z + float(q.y) + 0.5);
	float here = top(p.xz);
	if (here > p.y + 0.2 + hm.w) { return; }                         // inside: what 2
	p.y = max(p.y, here + 0.35);                                     // just under the ground or a roof: what one gets who stands on it, or a slope would show the layers as stripes
	float near = 0.0;
	for (int i = 0; i < 9; i++) { near = max(near, top(p.xz + vec2(i % 3 - 1, i / 3 - 1) * 1.25)); }
	if (p.y > near + 2.6) {                                          // in the free air, where nobody will ask
		for (int w = 0; w < 6; w++) { put(q, w, vec4(vec3(0.02), w == 2 ? 1.0 : w == 3 ? 0.2 : 0.55)); }
		return;
	}
	vec4 sum[6] = vec4[6](vec4(0), vec4(0), vec4(0), vec4(0), vec4(0), vec4(0));
	int n = int(wall.w);
	for (int a = 0; a < n; a++) {
		float ph = 2.0 * PI * (float(a) + 0.5) / float(n);
		vec2 w = vec2(cos(ph), sin(ph));
		int ix = w.x > 0.0 ? 0 : 1;
		int iz = w.y > 0.0 ? 4 : 5;
		vec2 k = abs(w);
		float e = -1.5607;
		float pe = part(e);
		float before = here;
		float d = 0.3;
		while (d < sun.w) {
			vec2 s = p.xz + w * d;
			float h = top(s);
			float el = atan((h - p.y) / d);
			if (el > e) {
				float mid = 0.5 * (el + e);
				bool up = h - before > max(0.7, 1.2 * max(hm.z, d * 0.12));       // a wall, not a slope
				float y = p.y + d * tan(mid);
				vec2 g = up ? s - w * (hm.z + 0.1) : s;
				float yes = lit(g, y) ? 1.0 : 0.0;
				vec3 c = up ? wall.rgb : colour(s);
				float from = up ? max(0.0, -dot(w, sun.xz)) : max(sun.y, 0.0);
				vec4 L = vec4(c * from * yes, dot(c, vec3(0.3, 0.55, 0.15)) * lm.w * (up ? 0.6 : 1.0));
				float pn = part(el);
				sum[ix] += L * k.x * (pn - pe);
				sum[iz] += L * k.y * (pn - pe);
				sum[2] += L * (sq(max(el, 0.0)) - sq(max(e, 0.0)));
				sum[3] += L * (sq(min(e, 0.0)) - sq(min(el, 0.0)));
				e = el;
				pe = pn;
			}
			before = h;
			d += d < 4.0 ? 0.42 : d * 0.13;
		}
		if (e < 0.0) {                                               // the sea, or land beyond what is looked at, up to the horizon
			vec4 L = vec4(vec3(0.05) * max(sun.y, 0.0), 0.05);
			sum[ix] += L * k.x * (0.0 - pe);
			sum[iz] += L * k.y * (0.0 - pe);
			sum[3] += L * sq(e);
			e = 0.0;
			pe = 0.0;
		}
		float all = PI * 0.25 - pe;
		sum[ix].a += k.x * all;
		sum[iz].a += k.y * all;
		sum[2].a += 0.5 - sq(e);
	}
	for (int w = 0; w < 6; w++) { put(q, w, sum[w] * 2.0 / float(n)); }
}

void inside(ivec3 q) {
	vec3 p = vec3(box.x + float(q.x) + 0.5, box.y + (float(q.z) + 0.5) * hm.w, box.z + float(q.y) + 0.5);
	if (top(p.xz) <= p.y + 0.2 + hm.w) { return; }
	int L = int(box.w);
	vec4 side[6] = vec4[6](vec4(0), vec4(0), vec4(0), vec4(0), vec4(0), vec4(0));
	float n = 0.0;
	for (int i = 0; i < 11; i++) {
		ivec3 o = i < 9 ? ivec3(i % 3 - 1, i / 3 - 1, 0) : ivec3(0, 0, i == 9 ? 1 : -1);
		if (o == ivec3(0)) { continue; }
		ivec3 t = q + o;
		if (t.x < 0 || t.y < 0 || t.z < 0 || t.x >= size.x || t.y >= size.y || t.z >= L) { continue; }
		bool open = top(p.xz + vec2(o.xy)) <= p.y + float(o.z) * hm.w + 0.2 + hm.w;
		float w = open ? (o.z != 0 ? 0.35 : abs(o.x) + abs(o.y) == 2 ? 0.6 : 1.0) : 0.04;
		float less = open ? 1.0 : keep.z;
		for (int k = 0; k < 6; k++) { side[k] += imageLoad(map, ivec3(t.xy, t.z + k * L)) * w * less; }
		n += w;
	}
	for (int k = 0; k < 6; k++) { imageStore(map, ivec3(q.xy, q.z + k * L), side[k] / max(n, 0.001)); }
}

void main() {
	ivec2 c = ivec2(gl_GlobalInvocationID.xy) + at.xy;
	if (at.w == 0) { shadows(c); return; }
	if (c.x >= size.x || c.y >= size.y) { return; }
	if (at.w == 1) { point(ivec3(c, at.z)); } else { inside(ivec3(c, at.z)); }
}
