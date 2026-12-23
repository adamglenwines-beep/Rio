shader_type spatial;
render_mode cull_disabled, specular_disabled;
// D1 (plots, checks and cliffs run): the bushes of the sea cliffs (scripts/cliff_bush.gd). As ground_plant.gdshader, but lit like the
// rock they stand in: a share of the sky's blue light and a little warm light of their own by day.
uniform float sway = 0.035;
uniform float sky_share = 0.5;
uniform vec3 own_light = vec3(0.0);

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.3 + wpos.x * 0.35 + wpos.z * 0.27;
	float h = UV.y * UV.y;
	VERTEX.x += sin(t) * sway * h;
	VERTEX.z += cos(t * 0.8) * sway * 0.6 * h;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	AO = sky_share;
	AO_LIGHT_AFFECT = 0.0;
	EMISSION = COLOR.rgb * own_light;
}
