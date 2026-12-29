shader_type spatial;
render_mode cull_disabled, shadows_disabled, skip_vertex_transform;
// H2: the small splashes where the leads come down, and the drops from the wet net: one mesh of little squares, each with its own flight.
// CUSTOM0: where it starts (the boat's metres) and when (seconds of the movement); CUSTOM1: its speed and how long it lasts. UV: corner; UV2.x: size.
instance uniform float now : instance_index(0) = 0.0;
instance uniform vec3 water : instance_index(2) = vec3(0.0);
instance uniform vec4 bend : instance_index(4) = vec4(0.0);
uniform vec3 tint : source_color = vec3(0.86, 0.94, 0.97);
uniform float least_px = 0.55;
varying float fade;

void vertex() {
	float s = now - CUSTOM0.w;
	if (s <= 0.0 || s >= CUSTOM1.w) {
		VERTEX = vec3(0.0, 0.0, 1.0);
		fade = 0.0;
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	} else {
		vec3 p = CUSTOM0.xyz + CUSTOM1.xyz * s - vec3(0.0, 4.9 * s * s, 0.0);
		if (p.x > 1.2) {
			vec2 d = clamp(p.xz - bend.xy, vec2(-3.2), vec2(3.2));
			p.y += water.x + water.y * p.x + water.z * p.z + bend.z * d.x * d.x + bend.w * d.y * d.y;
		}
		vec3 v = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
		vec3 way = mat3(MODELVIEW_MATRIX) * (CUSTOM1.xyz - vec3(0.0, 9.8 * s, 0.0));
		vec2 along = length(way.xy) > 0.001 ? normalize(way.xy) : vec2(0.0, 1.0);
		float px = -v.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5);
		float size = max(UV2.x, px * least_px);
		float long_ = size * (1.0 + min(length(way.xy) * 0.35, 1.6));
		v.xy += along * UV.y * long_ + vec2(-along.y, along.x) * UV.x * size;
		VERTEX = v;
		fade = min(1.0, UV2.x / (px * least_px)) * smoothstep(0.0, 0.03, s);
		POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
	}
	NORMAL = vec3(0.0, 0.4, 0.9);
}

void fragment() {
	float r = length(UV);
	if (r > 1.0 || fade * smoothstep(1.0, 0.6, r) + 0.15 < fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584))))) {
		discard;
	}
	ALBEDO = tint;
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
}
