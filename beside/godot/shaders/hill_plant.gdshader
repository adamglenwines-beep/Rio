shader_type spatial;
render_mode cull_disabled, specular_disabled;
// X3 (plots, checks and cliffs run): the plants of the hills (scripts/hill_plants.gd), drawn as leaf pictures. Numbers: data/hill_plants.json light.
// UV2.x = how far this corner may bend (0 at the ground, 1 at the tip); UV2.y > 0.5 = plain colour without a picture (agaves, dark middles), 0.3 = lying on top of a bush.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint = vec3(1.06, 1.0, 0.9);
uniform float grey = 0.2;
uniform vec3 through = vec3(0.17, 0.19, 0.08);
uniform float cut = 0.42;
uniform float thick = 0.3;
uniform vec2 thin_edge = vec2(0.04, 0.22);
uniform vec2 thin_top = vec2(0.12, 0.38);

void vertex() {
	// V7, one wind: the bend goes here, times UV2.x. (Parked by Adam, 25 Dec 2026: they stand still, as the bushes before them did.)
}

void fragment() {
	vec3 c = tint;
	BACKLIGHT = vec3(0.0);
	if (UV2.y < 0.5) {
		vec4 t = texture(tex, UV);
		vec2 px = UV * vec2(textureSize(tex, 0));
		float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
		float solid = t.a * (1.0 + thick * mip);              // a small copy of the picture is thinner than the picture: made up for here
		if (!IN_SHADOW_PASS) {
			vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			vec2 thin = UV2.y > 0.15 ? thin_top : thin_edge;       // (a top seen from its edge would hover over its bush like a lid)
			solid *= smoothstep(thin.x, thin.y, abs(dot(face, VIEW)));
		}
		if (solid < cut) {
			discard;
		}
		c = mix(t.rgb, vec3(dot(t.rgb, vec3(0.3, 0.59, 0.11))), grey) * tint;
		BACKLIGHT = through;
	}
	ALBEDO = c * COLOR.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
