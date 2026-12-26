shader_type spatial;
// X4: the white line round a building in use: the building drawn eight times, each time a few pixels to another side, and only where the building
// itself is not seen (in_use_mask.gdshader). So the line is as wide all round, whatever the building's shape, from near and far.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 1;
uniform float line = 0.0036;                                  // a share of the screen's height
uniform float nearer = 0.06;                                  // metres nearer to the eye: the same as in_use_mask.gdshader
uniform float share = 0.001;                                  // and this share of the distance
uniform float ground = 0.02;                                  // the ground just below the building's foot lies nearer to the eye than the foot itself: at most this share of the distance
uniform float foot = 1.2;                                     // metres over the building's floor: from here up nothing is put on the ground
uniform vec4 colour : source_color = vec4(1.0, 0.99, 0.93, 1.0);

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float far = max(length(v.xyz), 1.0);
	float a = float(INSTANCE_ID) * TAU / 8.0;
	vec2 to = vec2(cos(a) * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, sin(a)) * line * 2.0;
	// Moved a few pixels down the screen, a point on the wall's foot would lie in the ground, which comes towards the eye there. So it is put on the
	// level ground seen at that pixel, and no nearer: pulled further, the line would shine through an awning that stands in front of the building.
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 there = v.xyz + vec3(to.x * -v.z / PROJECTION_MATRIX[0][0], to.y * -v.z / PROJECTION_MATRIX[1][1], 0.0);
	float below = dot(v.xyz, up);
	float below_there = dot(there, up);
	float level = below < -0.01 && below_there < -0.01 ? clamp(below / below_there, 1.0 - ground, 1.0) : 1.0;
	// Only at the building's foot: a pergola's top or a roof's edge pulled that far would show through the awning or the roof in front of it.
	float high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
	level = mix(level, 1.0, smoothstep(0.5, foot, high));
	v.xyz *= level * (1.0 - min((nearer + share * far) / far, 0.5));
	vec4 c = PROJECTION_MATRIX * v;
	c.xy += to * c.w;
	POSITION = c;
}

void fragment() {
	ALBEDO = colour.rgb;
	ALPHA = colour.a;
}
