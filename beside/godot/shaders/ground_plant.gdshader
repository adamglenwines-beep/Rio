shader_type spatial;
render_mode cull_disabled;
global uniform float sea_now;                // the one clock of all that moves by itself (scripts/sea.gd, tick): it stands still in a pause
// Low ground plants (scripts/ground_cover.gd): colour comes from the mesh and the instance; a
// slow sway grows with height along the leaf (UV.y). Lit softly and the same from both sides.
uniform float sway = 0.035;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = sea_now * 1.3 + wpos.x * 0.35 + wpos.z * 0.27;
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
}
