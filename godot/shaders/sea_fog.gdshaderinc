// FOG1 (30 Dec 2026): how much of the cover over the unknown sea lies on a spot. Read by the cover (sea_fog.gdshader) and by the sea (water.gdshader),
// which is not painted where the cover hides it wholly. The pictures come from scripts/unknown_sea.gd, told by scripts/sea_fog.gd.
uniform float fog_on = 0.0;
uniform sampler2D fog_now : repeat_disable, filter_linear;            // its strength (alpha): what has been seen is open
uniform sampler2D fog_was : repeat_disable, filter_linear;            // the same as it was before the island that opens just now
uniform vec4 fog_rect = vec4(0.0, 0.0, 1.0, 1.0);                     // the map's corner, and 1 / its size
uniform vec3 fog_open = vec3(0.0, 0.0, 1e6);                          // from where it opens (x, z), and how far it has by now

float fog_at(vec2 p) {
	vec2 q = (p - fog_rect.xy) * fog_rect.zw;
	float now = textureLod(fog_now, q, 0.0).a;
	if (fog_open.z < 1e5) {
		now = max(now, min(textureLod(fog_was, q, 0.0).a, smoothstep(-60.0, 0.0, length(p - fog_open.xy) - fog_open.z)));
	}
	return now;
}

// nothing can be seen here, nor so far round it as the cover's edge swings
bool fog_all(vec2 p) {
	return min(min(fog_at(p + vec2(20.0, 20.0)), fog_at(p - vec2(20.0, 20.0))), min(fog_at(p + vec2(-20.0, 20.0)), fog_at(p + vec2(20.0, -20.0)))) > 0.998;
}
