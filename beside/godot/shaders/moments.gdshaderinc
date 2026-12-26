// H2: a movement made beforehand and played by the graphics card (tools/kit/props/gozzo_new/net). `places` holds where every point is at every
// kept moment: `points` texels for one moment, then the next, in rows of 2048. rows: the four moments round now; part: how much each counts
// (a smooth curve through them, worked out once a frame by scripts/net_show.gd), so that hand and net, played with the same numbers, stay together.
uniform sampler2D places : filter_nearest, repeat_disable;
uniform int points = 1;
instance uniform vec4 rows : instance_index(0) = vec4(0.0);
instance uniform vec4 part : instance_index(1) = vec4(0.0, 1.0, 0.0, 0.0);

ivec2 texel(float row, int p) {
	int i = int(row + 0.5) * points + p;
	return ivec2(i & 2047, i >> 11);
}

vec4 place(int p) {
	return texelFetch(places, texel(rows.x, p), 0) * part.x + texelFetch(places, texel(rows.y, p), 0) * part.y
		+ texelFetch(places, texel(rows.z, p), 0) * part.z + texelFetch(places, texel(rows.w, p), 0) * part.w;
}
