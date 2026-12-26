shader_type spatial;
render_mode cull_disabled;
// H2: the child, who watches the net: crew.gdshader, and his head turns. UV2.x: which part of him, and behind the point how much a corner goes
// with his head (0 to 0.9). look: how far to turn to his left (towards the water) and up, in radians.
#include "res://shaders/clothes.gdshaderinc"
#include "res://shaders/fades.gdshaderinc"
instance uniform float seen : instance_index(10) = 1.0;                       // Y8: how much of him is there
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 neck = vec3(0.0);
instance uniform vec2 look : instance_index(0) = vec2(0.0);
// how far he leans from the hips: forward (towards the man) and to his left (the water), in radians; his feet and seat stay, his hands nearly
instance uniform vec2 lean : instance_index(1) = vec2(0.0);
uniform vec3 hip = vec3(-0.27, 0.45, -1.64);
instance uniform vec3 pick : instance_index(3) = vec3(0.0);
varying float tag;

mat3 turning(vec2 a) {
	float c = cos(a.x);
	float s = sin(a.x);
	float d = cos(a.y);
	float e = sin(a.y);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, d, -e), vec3(0.0, e, d));
}

void vertex() {
	tag = floor(UV2.x + 0.02);
	float w = clamp((UV2.x - tag) / 0.9, 0.0, 1.0);
	vec2 b = lean * smoothstep(0.02, 0.26, VERTEX.y - hip.y);
	mat3 m = turning(look * w);
	VERTEX = neck + m * (VERTEX - neck);
	mat3 over = mat3(vec3(cos(b.y), -sin(b.y), 0.0), vec3(sin(b.y), cos(b.y), 0.0), vec3(0.0, 0.0, 1.0)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b.x), sin(b.x)), vec3(0.0, -sin(b.x), cos(b.x)));
	VERTEX = hip + over * (VERTEX - hip);
	m = over * m;
	NORMAL = m * NORMAL;
	TANGENT = m * TANGENT;
	BINORMAL = m * BINORMAL;
}

void fragment() {
	if (left_out(FRAGCOORD.xy, seen)) { discard; }
	vec4 t = texture(colour, UV);
	ALBEDO = clothed(t.rgb, int(tag + 0.5), pick, false);
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(bumps, UV).rgb;
}
