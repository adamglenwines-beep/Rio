shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, depth_prepass_alpha, shadows_disabled;
// H2: the net above the water (net_cord.gdshaderinc).
#include "res://shaders/net_cord.gdshaderinc"
varying float kind;
varying float open_;
varying float depth_;
varying vec3 at_;
uniform vec3 tan_ : source_color = vec3(0.62, 0.47, 0.30);
uniform vec3 line_colour : source_color = vec3(0.72, 0.62, 0.45);
uniform vec3 lead_colour : source_color = vec3(0.16, 0.16, 0.17);
uniform vec3 fish_back : source_color = vec3(0.12, 0.20, 0.26);
uniform vec3 fish_side : source_color = vec3(0.72, 0.77, 0.80);

void vertex() {
	vec3 pos;
	vec3 nor;
	float k;
	float o;
	float d;
	vec3 q;
	vec3 own = VERTEX;
	shape(own, UV, UV2, COLOR.r, MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE, pos, nor, k, o, d, q);
	kind = k;
	open_ = o;
	depth_ = d;
	at_ = q;
	if (kind > 2.5) {
		COLOR.g = own.y;
	}
	VERTEX = pos;
	NORMAL = nor;
}

void fragment() {
	if (depth_ > (kind < 1.5 ? dry_to(open_) : 0.02)) {
		discard;
	}
	float w = wet.y;
	ROUGHNESS = mix(0.95, 0.6, w);
	SPECULAR = mix(0.15, 0.3, w);
	NORMAL = FRONT_FACING || kind > 0.5 ? NORMAL : -NORMAL;
	if (kind < 0.5) {
		float px = length(fwidth(at_)) * 0.7;
		float c = cords(UV, open_, mix(1.0, far_cover / 0.3, smoothstep(0.02, 0.09, px)));
		float a = UV.x * TAU;                              // it does not open quite evenly: here and there the cords lie closer, in lines from the horn
		float pleat = 0.5 + 0.2 * sin(a * 9.0 + 0.7) + 0.17 * sin(a * 23.0 + UV.y * 0.12) + 0.13 * sin(a * 41.0 - UV.y * 0.2);
		c *= mix(1.0, 0.62 + 0.76 * pleat, smoothstep(0.3, 0.7, open_));
		float shut = smoothstep(0.42, 0.16, open_);
		ALBEDO = tan_ * mix(1.0, 0.68, w) * mix(1.0, 0.62 + 0.38 * c, shut);
		NORMAL = normalize(NORMAL + VIEW * 0.7 * shut);          // drawn together it is a soft bundle of cord: no black backs of folds
		ALPHA = clamp(mix(c, 1.0, shut), 0.0, 1.0);
	} else if (kind < 1.5) {
		float bead = step(0.35, abs(fract(UV.y / 0.055) - 0.5) * 2.0);
		ALBEDO = mix(tan_ * 0.6, lead_colour, bead);
		ALPHA = 1.0;
	} else if (kind < 2.5) {
		ALBEDO = line_colour * mix(1.0, 0.7, w) * (0.8 + 0.2 * sin(UV.y * 260.0));
		ALPHA = 1.0;
	} else {
		ALBEDO = mix(fish_side, fish_back, smoothstep(0.0, 0.012, COLOR.g));
		ROUGHNESS = 0.25;
		SPECULAR = 0.7;
		METALLIC = 0.35;
		ALPHA = 1.0;
	}
}
