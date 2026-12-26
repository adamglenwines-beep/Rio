shader_type spatial;
render_mode cull_disabled;
// H2: the fish in the crate: as many as he has caught. UV2.x: when in the filling each comes (0 to 1); full: how full the crate is.
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
instance uniform float full : instance_index(0) = 0.0;

void vertex() {
	if (UV2.x > full) {
		VERTEX = vec3(0.27, -0.2, -1.25);         // not there yet: all its corners in one place, under the boards
	}
}

void fragment() {
	vec4 t = texture(colour, UV);
	ALBEDO = t.rgb;
	ROUGHNESS = t.a * 0.6;
	SPECULAR = 0.6;
	NORMAL_MAP = texture(bumps, UV).rgb;
}
