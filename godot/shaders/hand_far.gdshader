shader_type spatial;
// E2: what somebody far off carries, as one simple shape (scripts/hand_loads.gd): COLOR is its sides, INSTANCE_CUSTOM its top.

varying flat vec3 tint;

void vertex() {
	tint = NORMAL.y > 0.5 ? INSTANCE_CUSTOM.rgb : COLOR.rgb;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.9;
	SPECULAR = 0.5;
}
