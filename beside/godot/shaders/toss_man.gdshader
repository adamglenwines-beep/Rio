shader_type spatial;
render_mode cull_disabled;
// T5 (28 Dec 2026): the man of a fishing gozzo while he tosses his rope on to a bollard. As the net thrower had it (H2), and his body is turned to the bollard: not at all at
// his feet, all of it from the hips up, about the upright through where he stands. scripts/toss_show.gd turns his hands (and so the rope) by the same sum.
// UV2: which part of him (1 shirt, 2 trousers, 3 cap, 4 skin, 0 its own colour), and the point's number.

#include "res://shaders/moments.gdshaderinc"
#include "res://shaders/clothes.gdshaderinc"
#include "res://shaders/fades.gdshaderinc"
instance uniform float seen : instance_index(10) = 1.0;                       // Y8: how much of him is there

uniform sampler2D turns : filter_nearest, repeat_disable;                    // which way every point faces at every moment
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
instance uniform vec3 pick : instance_index(3) = vec3(0.0);
instance uniform vec3 aim : instance_index(4) = vec3(0.0);                   // x: how far he is turned (radians, to his left), y, z: where he stands (x and z in the boat)
uniform vec2 twist_from = vec2(-0.02, 0.68);                                 // heights in the boat between which he turns: his ankles, his hips

vec3 turned(float row, int p) {
	return texelFetch(turns, texel(row, p), 0).xyz * 2.0 - 1.0;
}

void vertex() {
	int p = int(UV2.y + 0.5);
	vec3 v = place(p).xyz;
	vec3 n = turned(rows.x, p) * part.x + turned(rows.y, p) * part.y + turned(rows.z, p) * part.z + turned(rows.w, p) * part.w;
	float a = aim.x * smoothstep(twist_from.x, twist_from.y, v.y);
	vec2 q = v.xz - aim.yz;                                                   // (left = +x, ahead = +z)
	VERTEX = vec3(aim.y + q.x * cos(a) + q.y * sin(a), v.y, aim.z - q.x * sin(a) + q.y * cos(a));
	NORMAL = normalize(vec3(n.x * cos(a) + n.z * sin(a), n.y, -n.x * sin(a) + n.z * cos(a)));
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
