shader_type spatial;
render_mode blend_mix, cull_disabled, skip_vertex_transform, depth_draw_never, shadows_disabled, specular_disabled;
// H2: the net seen through the water: the sea is drawn solid, so the part under it is drawn once more over it, bluer and fainter the more water lies
// over it (as oar_under.gdshader does for a blade).
#include "res://shaders/net_cord.gdshaderinc"
varying float kind;
varying vec3 here_;                           // the point as the eye sees it
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
varying float open_;
varying float depth_;
varying vec3 at_;
uniform vec3 tan_ : source_color = vec3(0.62, 0.47, 0.30);
uniform float through = 0.85;
uniform float murk = 1.25;                    // how fast it fades with the metres of water over it
uniform float seen = 260.0;
varying vec3 eye_;                            // the eye, in the boat's frame

float half_beam(float z) {                    // how wide the boat is at its rail
	return 1.08 * sqrt(max(1.0 - pow(abs(z) / 3.0, 2.4), 0.0));
}

void vertex() {
	vec3 pos;
	vec3 nor;
	float k;
	float o;
	float d;
	vec3 q;
	shape(VERTEX, UV, UV2, COLOR.r, MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE, pos, nor, k, o, d, q);
	kind = k;
	open_ = o;
	depth_ = d;
	at_ = q;
	eye_ = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX = pos;
	here_ = pos;
	NORMAL = nor;
	vec4 v = PROJECTION_MATRIX * vec4(pos, 1.0);
	float far = length(pos);
	vec3 up = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float slant = max(dot(-pos / far, up), 0.22);
	float forward = max(depth_, 0.0) / slant + 0.35 + 0.2 * smoothstep(1.6, 2.6, at_.x);                 // as if it lay just on the water
	vec4 near = PROJECTION_MATRIX * vec4(pos * (1.0 - min(forward / far, 0.6)), 1.0);
	POSITION = v;
	POSITION.z = near.z / near.w * v.w;
	if (far > seen) {
		POSITION = vec4(0.0, 0.0, 0.0, 1.0);
	}
}

void fragment() {
	if (depth_ < -0.3 || kind > 2.5) {
		discard;
	}
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float lie = depth_;                        // metres of water over it
	float under = smoothstep(0.0, 0.04, depth_);
	if (kind < 1.5 && open_ > 0.3) {          // spread out on a bent swell: under water is what the sea is drawn in front of
		vec4 s = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
		float over = (length(here_) - length(s.xyz / s.w)) * max(dot(VIEW, up), 0.0);
		float to = dry_to(open_);
		under = max(smoothstep(0.004, 0.03, over), smoothstep(to - 0.02, to + 0.02, depth_));
		lie = max(depth_, min(over, 0.3));
	} else if (depth_ < 0.0) {
		discard;
	}
	if (eye_.x < at_.x) {                     // looking over the boat, or through it: not where its side is in the way
		float x = 1.0;
		vec3 q = at_;
		for (int i = 0; i < 3; i++) {
			q = mix(eye_, at_, clamp((x - eye_.x) / (at_.x - eye_.x), 0.0, 1.0));
			x = half_beam(q.z);
		}
		if (x > 0.1 && eye_.x < x && q.y < 0.52 + 0.02 * q.z * q.z) {
			discard;
		}
	}
	float water_ = lie / max(dot(VIEW, up), 0.25);
	float c = kind < 0.5 ? max(cords(UV, open_, 2.6), smoothstep(0.42, 0.16, open_)) : 1.0;
	ALBEDO = tan_ * mix(vec3(0.95, 1.0, 1.0), vec3(0.34, 0.66, 0.86), clamp(water_ * 0.9, 0.0, 1.0));
	ROUGHNESS = 1.0;
	ALPHA = c * through * exp(-water_ * murk) * under * (1.0 - smoothstep(0.6, 1.15, depth_));
}
