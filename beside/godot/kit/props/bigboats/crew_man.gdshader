shader_type spatial;
render_mode cull_disabled;
// T1: a man of the crew of a tartana or leudo. The villager's body, clothes and pictures, as crew.gdshader has them; his shape comes from the moments
// made by tools/kit/props/big_boats/crew: `places` holds where every point of him is at every kept moment, `turns` which way it faces there.
// UV2: which part of him (1 shirt, 2 trousers, 3 cap, 4 skin, 0 its own colour), and the point's number.
// rows: the four moments round now; part: how much each counts (crew_play.gd works both out, once a frame).

#include "res://shaders/clothes.gdshaderinc"
#include "res://shaders/fades.gdshaderinc"
instance uniform float seen : instance_index(10) = 1.0;                       // Y8: how much of him is there

uniform sampler2D places : filter_nearest, repeat_disable;
uniform sampler2D turns : filter_nearest, repeat_disable;
uniform int points = 1;
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
instance uniform vec4 rows : instance_index(0) = vec4(0.0);
instance uniform vec4 part : instance_index(1) = vec4(0.0, 1.0, 0.0, 0.0);
instance uniform vec3 pick : instance_index(3) = vec3(0.0);

ivec2 texel(float row, int p) {
	int i = int(row + 0.5) * points + p;
	return ivec2(i & 2047, i >> 11);
}

vec3 turned(ivec2 at) {
	vec2 e = texelFetch(turns, at, 0).xy * 2.0 - 1.0;
	vec3 n = vec3(e.x, 1.0 - abs(e.x) - abs(e.y), e.y);
	float t = max(-n.y, 0.0);
	n.xz += mix(vec2(t), vec2(-t), step(vec2(0.0), n.xz));
	return normalize(n);
}

void vertex() {
	int p = int(UV2.y + 0.5);
	VERTEX = vec3(0.0);
	NORMAL = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		if (part[k] != 0.0) {
			ivec2 at = texel(rows[k], p);
			VERTEX += texelFetch(places, at, 0).xyz * part[k];
			NORMAL += turned(at) * part[k];
		}
	}
	NORMAL = normalize(NORMAL);
}

void fragment() {
	if (left_out(FRAGCOORD.xy, seen)) { discard; }
	vec4 t = texture(colour, UV);
	ALBEDO = clothed(t.rgb, int(UV2.x + 0.5), pick, false);
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	// the picture's bumps, laid along the skin as it lies now
	vec3 n = normalize(NORMAL);
	vec3 a = dFdx(VERTEX);
	vec3 b = dFdy(VERTEX);
	vec2 u = dFdx(UV);
	vec2 v = dFdy(UV);
	vec3 bx = cross(n, a);
	vec3 by = cross(b, n);
	vec3 T = by * u.x + bx * v.x;
	vec3 B = by * u.y + bx * v.y;
	float k = max(dot(T, T), dot(B, B));
	if (k > 0.0) {
		vec3 m = texture(bumps, UV).rgb * 2.0 - 1.0;
		m.z = sqrt(max(0.0, 1.0 - dot(m.xy, m.xy)));
		k = inversesqrt(k);
		NORMAL = normalize(T * k * m.x - B * k * m.y + n * m.z);
	}
}
