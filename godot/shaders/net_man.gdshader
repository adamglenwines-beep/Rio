shader_type spatial;
render_mode cull_disabled;
// H2: the man while he throws the net. The same body, clothes and pictures as crew.gdshader; his shape comes from the moments (moments.gdshaderinc).
// UV2: which part of him (1 shirt, 2 trousers, 3 cap, 4 skin, 0 its own colour), and the point's number.

#include "res://shaders/moments.gdshaderinc"
#include "res://shaders/clothes.gdshaderinc"
#include "res://shaders/fades.gdshaderinc"
instance uniform float seen : instance_index(10) = 1.0;                       // Y8: how much of him is there

uniform sampler2D turns : filter_nearest, repeat_disable;                    // which way every point faces at every moment
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
instance uniform vec3 pick : instance_index(3) = vec3(0.0);

vec3 turned(float row, int p) {
	return texelFetch(turns, texel(row, p), 0).xyz * 2.0 - 1.0;
}

void vertex() {
	int p = int(UV2.y + 0.5);
	VERTEX = place(p).xyz;
	NORMAL = normalize(turned(rows.x, p) * part.x + turned(rows.y, p) * part.y + turned(rows.z, p) * part.z + turned(rows.w, p) * part.w);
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
