shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// DECO2 (30 Dec 2026): the lines of bunting and of lights (scripts/decor_view.gd). COLOR = its stuff, a = 1: laid of three strands, 0: a smooth wire. UV = round it (0 to 1), metres along it.
varying float twist;

void vertex() {
	twist = COLOR.a;
}

void fragment() {
	float lay = UV.x * 3.0 + UV.y * 26.0;
	float s = abs(fract(lay) - 0.5) * 2.0;                      // 0 in the middle of a strand, 1 between two
	float fine = twist * (1.0 - smoothstep(0.25, 0.7, fwidth(lay)));
	ALBEDO = COLOR.rgb * mix(1.0, mix(1.12, 0.52, s * s), fine) * mix(1.0, 0.94, twist * (1.0 - fine));
	ROUGHNESS = 1.0;
}
