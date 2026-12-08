shader_type spatial;
// Calm stylised harbour water: turquoise by the quay, deeper blue further out,
// slow drifting ripples that catch the sun.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float shore_z = 14.0;
uniform vec3 shallow : source_color = vec3(0.06, 0.27, 0.33);
uniform float ripple = 1.0;
uniform float gloss = 0.5;
uniform vec3 deep : source_color = vec3(0.025, 0.12, 0.25);

// Floating kit boats: the sea is left out inside each hull (x, z, cos yaw, sin yaw), using the
// hull's half-width along its length at the waterline (29 samples, 0.25 m apart).
uniform int boat_count = 0;
uniform vec4 boats[12];
uniform float hull[29];

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	for (int i = 0; i < boat_count; i++) {
		vec2 dv = wpos.xz - boats[i].xy;
		float lx = dv.x * boats[i].z - dv.y * boats[i].w;
		float lz = dv.x * boats[i].w + dv.y * boats[i].z;
		float f = lz / 0.25 + 14.0;
		if (f > 0.0 && f < 28.0) {
			int k = int(floor(f));
			if (abs(lx) < mix(hull[k], hull[k + 1], fract(f)) - 0.015) {
				discard;
			}
		}
	}
	vec2 uv = wpos.xz;
	float t = TIME;
	vec3 n1 = texture(noise_tex, uv * 0.035 + vec2(t * 0.006, t * 0.004)).rgb;
	vec3 n2 = texture(noise_tex, uv * 0.11 + vec2(-t * 0.012, t * 0.009)).rgb;
	float d = clamp((wpos.z - shore_z) / 50.0, 0.0, 1.0);
	vec3 col = mix(shallow, deep, smoothstep(0.0, 1.0, d));
	col *= mix(0.88, 1.10, n1.r * 0.6 + n2.g * 0.4);
	// pale flecks where ripples crest
	col += vec3(0.10) * smoothstep(0.72, 0.80, n2.r * 0.6 + n1.b * 0.4);
	vec3 wn = normalize(vec3(((n1.g - 0.5) * 0.55 + (n2.b - 0.5) * 0.4) * ripple, 1.0, ((n1.b - 0.5) * 0.55 + (n2.r - 0.5) * 0.4) * ripple));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = 0.08;
	SPECULAR = gloss;
	METALLIC = 0.1;
}
