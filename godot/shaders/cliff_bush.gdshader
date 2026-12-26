shader_type spatial;
render_mode cull_disabled, specular_disabled;
global uniform float sea_now;                // the one clock of all that moves by itself (scripts/sea.gd, tick): it stands still in a pause
// D1 (plots, checks and cliffs run): the bushes of the sea cliffs (scripts/cliff_bush.gd). As ground_plant.gdshader, but lit like the
// rock they stand in: a share of the sky's blue light and a little warm light of their own by day.
uniform float sway = 0.035;
uniform float sky_share = 0.5;
uniform vec3 own_light = vec3(0.0);

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = sea_now * 1.3 + wpos.x * 0.35 + wpos.z * 0.27;
	float h = UV.y * UV.y;
	VERTEX.x += sin(t) * sway * h;
	VERTEX.z += cos(t * 0.8) * sway * 0.6 * h;
}

// A sprig: a stem and small pointed leaves by twos. p: -1 to 1 across, 0 to 1 along. Returns 0 outside, else how light it is.
float sprig(vec2 p) {
	const float ROWS = 4.0;
	float s = p.x < 0.0 ? -1.0 : 1.0;
	float x = abs(p.x);
	float r = floor(p.y * ROWS + (s > 0.0 ? 0.4 : 0.0));
	float best = x < 0.05 && p.y < 0.9 ? 0.5 : 0.0;
	for (float k = 0.0; k < 2.0; k++) {
		float y0 = (r - k - (s > 0.0 ? 0.4 : 0.0)) / ROWS;
		vec2 d = vec2(x, (p.y - y0) * 1.9);                          // (a card is about twice as long as it is wide)
		float long = 1.12 - 0.45 * max(y0, 0.0);
		float a = (d.x * 0.80 + d.y * 0.60) / long;
		float b = abs(d.y * 0.80 - d.x * 0.60);
		if (a > 0.0 && a < 1.0 && y0 > -0.12 && b < 1.42 * a * (1.0 - a) * (1.0 - a)) {
			best = max(best, 0.75 + 0.35 * a + 0.3 * (fract((r - k) * 0.618 + s * 0.27) - 0.5) - (b < 0.02 ? 0.2 : 0.0));
		}
	}
	return best;
}

void fragment() {
	float light = 1.0;
	if (UV2.x > -5.0) {
		light = sprig(UV2);
		if (light <= 0.0) {
			discard;
		}
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 c = COLOR.rgb * light;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	AO = sky_share;
	AO_LIGHT_AFFECT = 0.0;
	EMISSION = c * own_light;
}
