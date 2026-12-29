shader_type spatial;
render_mode blend_mix, cull_disabled, skip_vertex_transform, depth_draw_never, shadows_disabled, specular_disabled;
// H2: the net seen through the water: the sea is drawn solid, so the part under it is drawn once more over it, bluer and fainter the more water lies
// over it (as oar_under.gdshader does for a blade).
#include "res://shaders/net_cord.gdshaderinc"
varying float kind;
varying float open_;
varying float depth_;
varying vec3 at_;
uniform vec3 tan_ : source_color = vec3(0.62, 0.47, 0.30);
uniform float through = 1.0;
uniform float murk = 1.0;                     // how fast it fades with the metres of water over it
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
	NORMAL = nor;
	vec4 v = PROJECTION_MATRIX * vec4(pos, 1.0);
	float far = length(pos);
	vec3 up = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float slant = max(dot(-pos / far, up), 0.22);
	float forward = max(depth_, 0.0) / slant + 0.35 + (k < 0.5 && o > 0.35 ? 1.3 : 0.2) * smoothstep(1.6, 2.8, at_.x);     // as if it lay just on the water, and a little over the small waves
	vec4 near = PROJECTION_MATRIX * vec4(pos * (1.0 - min(forward / far, 0.6)), 1.0);
	POSITION = v;
	POSITION.z = near.z / near.w * v.w;
	if (far > seen) {
		POSITION = vec4(0.0, 0.0, 0.0, 1.0);
	}
}

void fragment() {
	bool spread = kind < 0.5 && open_ > 0.35;  // the sea beside the boat counts as a plane, but a swell is bent: the open net may be under it a little sooner,
	if (depth_ < (spread ? -0.3 : 0.0) || kind > 2.5) {         // so this picture of it begins before the plane does, over the one in the air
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
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float water_ = max(depth_, 0.0) / max(dot(VIEW, up), 0.25);
	float px = length(fwidth(at_)) * 0.7;
	float c = kind < 0.5 ? max(cords(UV, open_, smoothstep(0.02, 0.08, px)), smoothstep(0.42, 0.16, open_)) : (kind > 1.5 && kind < 2.5 ? thin(-VERTEX.z, PROJECTION_MATRIX[1][1], VIEWPORT_SIZE.y) : 1.0);
	if (kind < 0.5) {                          // it does not lie flat like a plate: the folds that ran through it in the air still show, and the small waves over it break its light
		float a = UV.x * TAU;
		float r = UV.y / (net_rows - 1.0);
		float b = a + 0.16 * sin(r * 7.0 + a * 2.0) + 0.10 * sin(r * 13.0 - a * 3.0);
		float pleat = 0.5 + smoothstep(0.15, 0.75, r) * (0.6 + 0.4 * sin(a * 3.0 + r * 8.0)) * (0.17 * sin(b * 7.0 + 0.7) + 0.15 * sin(b * 17.0 + 1.9) + 0.13 * sin(b * 29.0));     // uneven, never as far as the middle: else it is a parasol
		float broken = sin(at_.x * 5.1 + at_.z * 2.3 + water_ * 9.0) * sin(at_.z * 6.7 - at_.x * 1.9 - water_ * 7.0);
		c *= mix(1.0, clamp(0.50 + 0.72 * pleat + 0.16 * broken - 0.30 * smoothstep(0.80, 1.0, r) * (1.0 - pleat), 0.1, 1.15), smoothstep(0.3, 0.6, open_)) * (1.0 - 0.28 * smoothstep(0.02, 0.08, px) * smoothstep(0.35, 0.7, open_));
	}
	float dim = mix(2.6, 1.0, smoothstep(0.2, 0.5, open_));     // the closed net, hanging deep, is lost sooner than the open one, which lies just under the top
	ALBEDO = tan_ * mix(vec3(0.88, 1.0, 0.97), vec3(0.26, 0.74, 0.98), clamp((water_ - 0.02) * 2.4 * dim, 0.0, 1.0)) * (1.0 - 0.45 * clamp(water_ * 1.5 * dim, 0.0, 1.0)) * mix(1.0, 0.66, wet.y);     // wet at once, and darker and bluer as it goes down
	NORMAL = FRONT_FACING || kind > 0.5 ? NORMAL : -NORMAL;     // lit as the part above is
	ROUGHNESS = 1.0;
	ALPHA = c * through * exp(-water_ * murk * dim) * (spread ? smoothstep(-0.3, -0.1, depth_) : smoothstep(0.0, 0.04, depth_)) * (1.0 - smoothstep(0.6, 1.15, depth_));
}
