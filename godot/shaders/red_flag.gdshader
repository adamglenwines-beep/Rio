shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// ROUGH1: the red flag at a dock, a pier head or a boat ramp (scripts/red_flags.gd). The cloth lies from x = 0 (its pole) to x = long; it flutters more the further from the pole.
global uniform float sea_now;                // the one clock of all that moves by itself: it stands still in a pause
uniform vec3 cloth : source_color = vec3(0.72, 0.05, 0.04);
uniform float wide = 1.2;
uniform float stir = 0.16;                   // metres it swings at its free end
uniform float pace = 7.0;

void vertex() {
	float out_ = VERTEX.x / wide;
	float t = sea_now * pace + MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.4;
	float a = VERTEX.x * 5.2 - t;
	VERTEX.z += stir * out_ * (sin(a) + 0.35 * sin(a * 1.9 + VERTEX.y * 3.0));
	VERTEX.y -= 0.10 * out_ * out_ + 0.04 * out_ * sin(a * 0.6);
	NORMAL = normalize(vec3(-stir * 5.2 * out_ * cos(a), 0.0, 1.0));
}

void fragment() {
	ALBEDO = cloth * (0.86 + 0.14 * sin(UV.x * 9.0 + UV.y * 2.0));
	ROUGHNESS = 1.0;
	BACKLIGHT = cloth * 0.45;
}
