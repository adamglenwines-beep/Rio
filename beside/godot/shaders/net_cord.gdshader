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
	if (depth_ > 0.02) {
		discard;
	}
	float w = wet.y;
	ROUGHNESS = mix(0.95, 0.6, w);
	SPECULAR = mix(0.15, 0.3, w);
	NORMAL = FRONT_FACING || kind > 0.5 ? NORMAL : -NORMAL;
	if (kind < 0.5) {
		float px = length(fwidth(at_)) * 0.7;
		float c = cords(UV, open_, smoothstep(0.02, 0.08, px));
		float far_ = smoothstep(0.02, 0.08, px);           // from far off, where no cord can be made out, folds that run to the middle make a parasol of it: there they are fainter
		float a = UV.x * TAU;                              // it does not open quite evenly: here and there the cords lie closer, in lines that wander on their way out and do not reach the horn
		float r = UV.y / (net_rows - 1.0);
		float b = a + 0.16 * sin(r * 7.0 + a * 2.0) + 0.10 * sin(r * 13.0 - a * 3.0);
		float pleat = smoothstep(0.15, 0.7, r) * (0.6 + 0.4 * sin(a * 3.0 + r * 8.0)) * (0.22 * sin(b * 9.0 + 0.7) + 0.19 * sin(b * 23.0) + 0.14 * sin(b * 41.0));
		c *= mix(1.0, 1.0 + 0.5 * pleat * (1.0 - 0.6 * far_), smoothstep(0.3, 0.7, open_)) * (1.0 - 0.28 * far_ * smoothstep(0.35, 0.7, open_));     // and the sea shows through it
		float shut = smoothstep(0.42, 0.16, open_);
		float out_ = clamp((open_ - 0.02) / 0.13, 0.0, 1.0);     // drawn together, this says how far out of the bundle the cord lies: deep between the folds it is dark
		ALBEDO = tan_ * mix(1.0, 0.66, w) * mix(1.0, (0.26 + 0.80 * out_ * out_) * (0.80 + 0.20 * c), shut);
		NORMAL = normalize(NORMAL + VIEW * 0.45 * shut);
		// the open net coming down on the water: from a hand above it on, the picture of it in the water (net_under.gdshader) takes over little by little
		ALPHA = clamp(mix(c, 1.0, shut), 0.0, 1.0) * (1.0 - smoothstep(-0.14, 0.02, depth_) * smoothstep(0.35, 0.5, open_) * wet.x);
	} else if (kind < 1.5) {
		float bead = step(0.45, abs(fract(UV.y / 0.098) - 0.5) * 2.0);
		ALBEDO = mix(tan_ * 0.7, lead_colour, bead * 0.85);
		ALPHA = 1.0;
	} else if (kind < 2.5) {
		ALBEDO = line_colour * mix(1.0, 0.7, w) * (0.8 + 0.2 * sin(UV.y * 260.0));
		ALPHA = thin(-VERTEX.z, PROJECTION_MATRIX[1][1], VIEWPORT_SIZE.y);
	} else {
		ALBEDO = mix(fish_side, fish_back, smoothstep(0.0, 0.012, COLOR.g));
		ROUGHNESS = 0.25;
		SPECULAR = 0.7;
		METALLIC = 0.35;
		ALPHA = 1.0;
	}
}
