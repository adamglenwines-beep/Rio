shader_type spatial;
render_mode diffuse_lambert, shadows_disabled;
// DECO1, made anew for DECO2: the cap, the socket and the glowing wire of a bulb (scripts/decor_view.gd); its thin glass is decor_glass. COLOR.a = 1: the wire. INSTANCE_CUSTOM: g = its own chance number. lit = how far the lamps are lit (0 by day, 1 at night).
uniform vec3 flame : source_color = vec3(1.0, 0.66, 0.32);
uniform float strength = 5.0;
uniform float lit = 0.0;
varying flat float own;

void vertex() {
	own = INSTANCE_CUSTOM.g;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	EMISSION = mix(flame, vec3(1.0, 0.92, 0.74), 0.7) * (strength * (1.0 + 0.3 * own) * lit + 0.10) * COLOR.a;
}
