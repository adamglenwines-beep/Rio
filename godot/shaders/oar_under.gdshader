shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, specular_disabled;
// H1: the part of an oar that is under water, seen through it. The sea is drawn solid, so a blade in it would be cut off at the surface;
// this draws the wet part once more on top, bluer and fainter the more water lies over it. A second pass on the oars' own mesh.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform float through = 0.8;
uniform float seen = 70.0;                 // metres from the eye beyond which it is left out
const float FORWARD = 0.7;                 // drawn as if this many metres nearer: in front of the sea over it, behind the boat and the man
#include "res://shaders/oar.gdshaderinc"
const float EDGE = 0.05;                   // begins this far above the water, as the sea drawn may stand a little higher: no gap between wet and dry
varying float deep;                        // metres under the water

void vertex() {
	if (onward > 0.0) {
		VERTEX += CUSTOM0.xyz * onward;
		NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, onward));
	}
	deep = -VERTEX.y;                      // (the boat's own frame: the water stands at 0; dip brings the blade to it)
	if (abs(VERTEX.x) < PIN) {
		deep = -1.0;
	}
	VERTEX.z += kept(VERTEX);
	VERTEX.y += dipped(VERTEX);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float far = length(v.xyz);
	vec4 near = PROJECTION_MATRIX * vec4(v.xyz * (1.0 - min(FORWARD / far, 0.5)), 1.0);
	POSITION = PROJECTION_MATRIX * v;
	POSITION.z = near.z / near.w * POSITION.w;
	if (far > seen) {
		POSITION = vec4(0.0, 0.0, 0.0, 1.0);  // all corners in one place: nothing to draw
	}
}

void fragment() {
	if (deep < -EDGE) {
		discard;
	}
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float water = max(deep, 0.0) / max(dot(VIEW, up), 0.2);
	ALBEDO = texture(colour, UV).rgb * mix(vec3(0.85, 0.97, 1.0), vec3(0.12, 0.5, 0.68), clamp(water * 5.0, 0.0, 1.0));
	ROUGHNESS = 1.0;
	ALPHA = through * exp(-water * 2.6) * smoothstep(-EDGE, 0.0, deep) * (1.0 - smoothstep(seen * 0.6, seen, length(VERTEX)));
}
