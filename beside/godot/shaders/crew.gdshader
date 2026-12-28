shader_type spatial;
render_mode cull_disabled;
// H1: the man who rows a gozzo and the child with him. As people.gdshader (UV2.x: 1 shirt, 2 trousers, 3 cap, 4 skin, 0 its own colour),
// but each is one node, not one of a MultiMesh: `onward` is how far he is from this moment of the stroke to the next, `pick` his clothes.

#include "res://shaders/clothes.gdshaderinc"
#include "res://shaders/fades.gdshaderinc"
instance uniform float seen : instance_index(10) = 1.0;                       // Y8: how much of him is there

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
instance uniform float onward : instance_index(0) = 0.0;
instance uniform vec3 pick : instance_index(3) = vec3(0.0);

void vertex() {
	if (onward > 0.0) {
		VERTEX += CUSTOM0.xyz * onward;
		NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, onward));
	}
}

void fragment() {
	if (left_out(FRAGCOORD.xy, seen)) { discard; }
	vec4 t = texture(colour, UV);
	ALBEDO = clothed(t.rgb, int(UV2.x + 0.5), pick, false);
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
