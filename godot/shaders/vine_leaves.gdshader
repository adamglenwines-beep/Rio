shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;
// C1 (stone and quay run): a vine. Cards of leaves (a spray cut from the kit's vine picture) round a stake; the stake's own
// faces carry their colour and have UV2.x = 1. Lit from both sides as part of one round bush. Numbers: data/cliff_look.json vines.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 mean : source_color = vec3(0.40, 0.47, 0.25);   // the leaves' average: small copies of the picture take in what lies beside them
uniform vec3 tint = vec3(1.0);
uniform vec3 through : source_color = vec3(0.16, 0.19, 0.06);
varying flat vec3 tone;

void vertex() {
	tone = INSTANCE_CUSTOM.rgb;
	if (UV2.x < 0.5) {                                         // GROW1: a young vine: fewer leaves, low on its stake
		float g = INSTANCE_CUSTOM.a;
		VERTEX = vec3(VERTEX.x * g, VERTEX.y * mix(0.55, 1.0, g) * mix(0.6, 1.0, g), VERTEX.z * g);
	}
}

void fragment() {
	if (UV2.x > 0.5) {
		ALBEDO = COLOR.rgb;
	} else {
		vec4 t = texture(tex, UV);
		vec2 px = UV * vec2(textureSize(tex, 0));
		float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
		if (t.a * (1.0 + 0.3 * mip) < 0.42) {
			discard;
		}
		ALBEDO = mix(t.rgb, mean, smoothstep(4.0, 6.0, mip)) * tint * COLOR.rgb * tone;
		BACKLIGHT = through;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
