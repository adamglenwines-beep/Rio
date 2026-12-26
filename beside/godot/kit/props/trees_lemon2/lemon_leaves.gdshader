shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;
// Leaf cards stored once and drawn from both sides. The normal always follows the crown, whichever side is seen.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.45;
uniform vec3 through : source_color = vec3(0.16, 0.19, 0.08);
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 px = UV * vec2(textureSize(tex, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	vec3 g = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = smoothstep(0.05, 0.28, abs(dot(g, VIEW)));      // cards seen edge-on fade out: no thin streaks
	bool solid = UV.x > 0.965 && UV.y > 0.965;                   // the lemons
	if (!solid && t.a * (1.0 + 0.28 * mip) * edge < cut) discard;
	ALBEDO = t.rgb * COLOR.rgb;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;                                              // no sky mirrored in the leaves: it turned them teal in shade
	BACKLIGHT = through;
}
