shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
// LEAF1 (28 Dec 2026): the leaf cards of the carob, cypress, fig, olive, oleander and palm. Each card is stored once and drawn from both sides
// (tools/kit/props/leaf_once.py). Apart from that it does just what the plain material did that they had before, so the trees look the same.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float cut = 0.5;
uniform vec3 through : source_color = vec3(0.16, 0.19, 0.08);
void fragment() {
	vec4 t = texture(tex, UV) * COLOR;
	ALBEDO = t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	if (!FRONT_FACING) NORMAL = -NORMAL;                         // the light follows the crown, whichever side is seen
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	BACKLIGHT = through;
}
