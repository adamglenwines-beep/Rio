shader_type spatial;
render_mode cull_disabled;
// The man and the woman (tools/bake_people.gd makes their meshes). One mesh is one moment of the walk; CUSTOM0 is the way
// to the next moment and CUSTOM1 the next normal, and INSTANCE_CUSTOM.a says how far between the two this person is, so the
// walk is smooth. INSTANCE_CUSTOM.rgb picks the clothes: UV2.x is 1 shirt or blouse, 2 trousers or skirt, 3 cap or
// kerchief, 4 skin, 0 its own colour. The picture's alpha is the roughness.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool woman = false;
varying flat vec3 pick;

#include "res://shaders/clothes.gdshaderinc"

void vertex() {
	pick = INSTANCE_CUSTOM.rgb;
	VERTEX += CUSTOM0.xyz * INSTANCE_CUSTOM.a;
	NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, INSTANCE_CUSTOM.a));
}

void fragment() {
	vec4 t = texture(colour, UV);
	ALBEDO = clothed(t.rgb, int(UV2.x + 0.5), pick, woman);
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
