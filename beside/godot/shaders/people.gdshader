shader_type spatial;
render_mode cull_disabled;
// The man and the woman (tools/bake_people.gd makes their meshes). One mesh is one moment of the walk; CUSTOM0 is the way
// to the next moment and CUSTOM1 the next normal, and INSTANCE_CUSTOM.a says how far between the two this person is, so the
// walk is smooth. INSTANCE_CUSTOM.rgb picks the clothes: UV2.x is 1 shirt or blouse, 2 trousers or skirt, 3 cap or
// kerchief, 4 skin, 0 its own colour. The picture's alpha is the roughness.
// E2: somebody who carries has their arms bent round the load. INSTANCE_CUSTOM.a is then 2 more for each way of holding
// (front, shoulder, hang), and `arms` (kit/people/holds.res) has the corners of the arms and sleeves in that hold, as they
// sit on the chest; the chest's own movement carries them, and the load with them (scripts/hand_loads.gd). With no load
// nothing here changes.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool woman = false;
uniform sampler2D arms : filter_nearest, repeat_disable;
uniform int arm_rows = 1;            // rows of `arms` for one kind of thing in one hold
uniform mat4 chest = mat4(1.0);      // where the chest is in this moment, and in the next
uniform mat4 chest_next = mat4(1.0);
varying flat vec3 pick;

#include "res://shaders/clothes.gdshaderinc"
#include "res://shaders/fades.gdshaderinc"
varying flat float seen;              // Y8: how much of this one is there (the instance colour's alpha)

void vertex() {
	pick = INSTANCE_CUSTOM.rgb;
	seen = COLOR.a;
	int hold = int(INSTANCE_CUSTOM.a) / 2;
	float on = INSTANCE_CUSTOM.a - float(hold * 2);
	VERTEX += CUSTOM0.xyz * on;
	NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, on));
	if (hold > 0) {
		int wide = textureSize(arms, 0).x;
		ivec2 at = ivec2(VERTEX_ID % wide, VERTEX_ID / wide + (hold - 1) * 3 * arm_rows);
		vec4 there = texelFetch(arms, at, 0);                 // the place, and how much this corner goes with the arms
		if (there.a > 0.0) {
			mat4 c = chest * (1.0 - on) + chest_next * on;
			VERTEX = mix(VERTEX, (c * vec4(there.xyz, 1.0)).xyz, there.a);
			NORMAL = normalize(mix(NORMAL, mat3(c) * texelFetch(arms, at + ivec2(0, arm_rows), 0).xyz, there.a));
			TANGENT = normalize(mix(TANGENT, mat3(c) * texelFetch(arms, at + ivec2(0, 2 * arm_rows), 0).xyz, there.a));
		}
	}
}

void fragment() {
	if (left_out(FRAGCOORD.xy, seen)) { discard; }
	vec4 t = texture(colour, UV);
	ALBEDO = clothed(t.rgb, int(UV2.x + 0.5), pick, woman);
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
