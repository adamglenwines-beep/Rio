shader_type spatial;
// V5 (26 Dec 2026): the shadows of the clouds. One sheet over the finished picture, painted after the land, the houses and the see-through sea, and
// before every mark and number of the game. For each dot it asks how far away that dot is (the depth picture), works out where on the map it lies and
// darkens it by the clouds over that place. So land, roofs, trees, boats and sea all carry the same patch, and none of their own shaders knows of it.
// The clouds are looked up straight above a place, not along the sun: the edges are so wide that nobody can tell, and so the patches do not race over
// the hills when the hours go by quickly. Numbers from scripts/cloud_shadows.gd (data/look.json v5).
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D clouds : repeat_enable, filter_linear;
uniform mat2 turn_a;             // from metres on the map to the picture of the clouds, for its two copies
uniform mat2 turn_b;
uniform vec2 shift_a;            // how far each has drifted (in pictures, 0 to 1)
uniform vec2 shift_b;
uniform float share_b = 0.4;
uniform vec2 edge = vec2(0.5, 0.7);       // no shadow under the first, full shadow over the second
uniform float dark = 0.3;                 // how much of the light goes in full shadow, at this hour
uniform vec3 deep = vec3(0.007);          // towards this near-black it goes, so what lies in shade already loses less than what the sun shines on
uniform vec2 far = vec2(900.0, 3200.0);  // it grows even between these distances: far off a patch is thinner than a dot

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec3 from = INV_VIEW_MATRIX[3].xyz;
	vec3 way = mat3(INV_VIEW_MATRIX) * (v.xyz / v.w);
	vec3 p = from + way;
	// the sea lets one see its floor: the shadow lies on its surface, at height 0
	if (p.y < 0.0 && from.y > 0.0) {
		way *= from.y / (from.y - p.y);
		p = from + way;
	}
	float n = mix(textureLod(clouds, turn_a * p.xz - shift_a, 0.0).r, textureLod(clouds, turn_b * p.xz - shift_b, 0.0).r, share_b);
	float c = smoothstep(edge.x, edge.y, n);
	c *= 1.0 - smoothstep(far.x, far.y, length(way));
	c *= (depth <= 0.0 && way.y >= 0.0) ? 0.0 : 1.0;                  // nothing on the sky
	ALBEDO = deep;
	ALPHA = dark * c;
}
