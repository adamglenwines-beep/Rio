shader_type spatial;
render_mode cull_disabled;                                // (seen through a slit, the planking's other side: dark, not the sea)
// H1: the new gozzo and its oars: one painted sheet (tools/kit/props/gozzo_new). The picture's alpha is the roughness; paint_map says
// where there is paint (red) and how much light gets there (green). Paint takes the boat's own two colours: UV2.x 0 the hull, 1 the trim.
// The oars in a man's hands are part of his mesh: CUSTOM0 is their way to the next moment of the stroke and CUSTOM1 the next normal.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D paint_map : filter_linear_mipmap_anisotropic;
uniform float wood = 0.86;
uniform float paint = 1.22;
#include "res://shaders/oar.gdshaderinc"
instance uniform vec3 hull : instance_index(1) = vec3(0.7, 0.7, 0.65);
instance uniform vec3 trim : instance_index(2) = vec3(0.8, 0.75, 0.6);

void vertex() {
	if (onward > 0.0) {
		VERTEX += CUSTOM0.xyz * onward;
		NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, onward));
	}
	VERTEX.z += kept(VERTEX);
	VERTEX.y += dipped(VERTEX);
}

void fragment() {
	vec4 t = texture(colour, UV);
	vec2 k = texture(paint_map, UV).rg;
	vec3 p = (UV2.x > 0.5 ? trim : hull) * paint;
	ALBEDO = t.rgb * mix(vec3(wood), p, k.r) * mix(1.0, k.g, 0.75) * (FRONT_FACING ? 1.0 : 0.3);
	ROUGHNESS = t.a;
	SPECULAR = 0.35;
	NORMAL_MAP = texture(bumps, UV).rgb;
}
