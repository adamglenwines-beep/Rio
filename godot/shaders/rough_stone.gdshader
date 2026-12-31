shader_type spatial;
#include "res://shaders/rain_wet.gdshaderinc"
// T1: a quarried block of stone, as cargo on a deck, on a cart or in somebody's hands (prop stone_block): the quay's own stone with its bumps,
// laid on from three sides, the faces a little uneven, the corners knocked off paler. Numbers: data/rough_stone.json.
uniform vec3 col : source_color = vec3(0.5, 0.47, 0.42);
uniform sampler2D stone_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 0.8;                                   // metres of the block for one breadth of the picture
uniform float deep = 1.6;                                   // how strong the bumps are
uniform float uneven = 0.05;                                // metres the faces go in and out
uniform vec3 half_size = vec3(0.565, 0.29, 0.36);           // the block's own half sizes, its middle at half its height
uniform float worn = 0.35;                                  // how much paler the edges are
uniform float strong = 0.55;                                // how much of the picture's light and dark shows
uniform vec3 mean = vec3(0.569, 0.518, 0.465);                 // the picture, averaged
uniform float bright = 1.75;                                // the picture is darker than white: made up for here
uniform float differ = 0.22;                                // how much smaller some blocks are than others, along and up
instance uniform float own = 0.0;                           // 0 to 1: which of all blocks this is

varying vec3 v_at;
varying vec3 v_way;

float lumps(vec3 p) { return sin(p.x * 6.1 + p.y * 3.7 + 1.3) * sin(p.y * 7.3 - p.z * 4.1 + 0.4) * 0.6 + sin(p.z * 9.7 + p.x * 5.3 + 2.1) * 0.4; }

void vertex() {
	vec3 seed = vec3(own * 13.0, own * 7.0, own * 29.0);
	vec3 p = VERTEX;
	v_at = p + seed;
	v_way = NORMAL;
	vec3 out_ = p - vec3(0.0, half_size.y, 0.0);
	out_ /= half_size;                                       // (the same push for corners in the same place, so no gap opens)
	p += vec3(lumps(p + seed) * out_.x, lumps(p.yzx + seed + 3.0) * max(out_.y, 0.0), lumps(p.zxy + seed + 5.0) * out_.z) * uneven;
	p *= vec3(1.0 - differ * fract(own * 5.7), 1.0 - differ * fract(own * 9.1), 1.0 - differ * 0.6 * fract(own * 3.3));
	VERTEX = p;
}

void fragment() {
	vec3 w = pow(abs(normalize(v_way)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec2 qx = v_at.zy / tile, qy = v_at.xz / tile + 0.37, qz = v_at.xy / tile + 0.71;
	vec3 c = texture(stone_c, qx).rgb * w.x + texture(stone_c, qy).rgb * w.y + texture(stone_c, qz).rgb * w.z;
	vec2 bx = texture(stone_n, qx).rg * 2.0 - 1.0, by = texture(stone_n, qy).rg * 2.0 - 1.0, bz = texture(stone_n, qz).rg * 2.0 - 1.0;
	c = mix(mean, c, strong);
	vec3 bump = vec3(0.0, -bx.y, bx.x) * w.x + vec3(by.x, 0.0, -by.y) * w.y + vec3(bz.x, -bz.y, 0.0) * w.z;
	float grey = dot(c, vec3(0.333));
	vec3 soft = normalize(v_way);
	float edge = 1.0 - smoothstep(0.75, 0.98, max(abs(soft.x), max(abs(soft.y), abs(soft.z))));   // the knocked-off corners look neither way
	ALBEDO = rained_on(col * bright * mix(vec3(grey), c, 0.6) * COLOR.rgb * (1.0 + worn * edge * smoothstep(0.35, 0.6, grey)), (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(bump * deep * 0.5, 0.0)).xyz / max(length(MODEL_MATRIX[0].xyz), 0.001));
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
