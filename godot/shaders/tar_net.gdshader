shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, shadows_disabled, depth_draw_never;
// T3-net (25 Dec 2026): the tartana's net and its corks. VERTEX.x, VERTEX.y say which knot of the net this is; `places` has where every knot is at every moment
// (kit/props/bigboats/tar_net.res); a smooth curve runs through the moments. What is under water is drawn on the water where the eye sees it (the sea itself
// cannot be seen through), a little nearer to the surface than it is, fainter and bluer the deeper it is.
uniform sampler2D places : filter_nearest, repeat_disable;
uniform float nv = 13.0;
uniform float nu = 73.0;
uniform vec3 cord : source_color;
uniform vec3 cork : source_color;
uniform vec3 sea : source_color = vec3(0.03, 0.16, 0.24);
uniform vec2 cork_size = vec2(0.1, 1.1);
uniform float cord_wide = 0.1;
uniform float meshes = 4.0;
uniform float deep = 0.55;
instance uniform vec3 water = vec3(0.0);         // how the water lies in the boat's own frame: height, and its slope to port and to the bow (tar_show.gd ride)
instance uniform float faint = 0.0;              // 1 = not to be seen (while a piece is left out, tar_show.gd)
uniform float patch = 0.5;                       // try 2: how dark the net under water lies there from afar, where its meshes are too fine to see
instance uniform float moment = 0.0;             // which moment it is (seconds x 8)
varying float under;
varying float ball;
varying float far_;                              // a cork drawn bigger than it is, because it is far away: paler as well
varying float shut;                              // 1 = gathered to a bundle or lying in the heap: no meshes to be seen, only dark wet cord

vec3 at(float i, float j, float f) {
	return texelFetch(places, ivec2(int(clamp(i, 0.0, nu - 1.0) * nv + clamp(j, 0.0, nv - 1.0)), int(f)), 0).xyz;
}

vec3 knot(float i, float j) {
	float last = float(textureSize(places, 0).y) - 1.0;
	float f = floor(moment);
	float u = moment - f;
	vec3 a = at(i, j, max(f - 1.0, 0.0)), b = at(i, j, min(f, last)), c = at(i, j, min(f + 1.0, last)), d = at(i, j, min(f + 2.0, last));
	return b + 0.5 * u * (c - a + u * (2.0 * a - 5.0 * b + 4.0 * c - d + u * (3.0 * (b - c) + d - a)));
}

void vertex() {
	vec3 p = knot(VERTEX.x, VERTEX.y);
	ball = UV2.x;
	shut = 0.0;
	vec3 n = normalize(NORMAL);
	if (ball < 0.5) {
		vec3 a = knot(VERTEX.x + 1.0, VERTEX.y) - knot(VERTEX.x - 1.0, VERTEX.y), b = knot(VERTEX.x, VERTEX.y + 1.0) - knot(VERTEX.x, VERTEX.y - 1.0);
		n = normalize(cross(a, b) + vec3(0.0, 1e-5, 0.0));
		shut = p.y > 0.1 ? smoothstep(0.028, 0.010, length(cross(a, b))) : 0.0;
	}
	vec3 w = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	if (ball > 0.5) {
		float dot_ = 2.0 * distance(w, CAMERA_POSITION_WORLD) / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
		far_ = smoothstep(1.0, 2.5, cork_size.y * dot_ / cork_size.x);
		w += mat3(MODEL_MATRIX) * NORMAL * max(cork_size.x, cork_size.y * dot_);
		w.y += p.y < 0.2 ? 0.05 : 0.0;
	}
	under = 0.0;
	float top = (MODEL_MATRIX * vec4(p.x, water.x + water.y * p.x + water.z * p.z, p.z, 1.0)).y + 0.05;
	if (w.y < top && CAMERA_POSITION_WORLD.y > top + 0.25) {
		under = top - w.y;
		w.y = top - under * 0.72;
		w = CAMERA_POSITION_WORLD + (w - CAMERA_POSITION_WORLD) * ((CAMERA_POSITION_WORLD.y - top - 0.02) / (CAMERA_POSITION_WORLD.y - w.y));
	}
	// the waves are livelier than the plain slope of `water`: what floats or hangs clear of the hull is drawn a little nearer to the eye, on the very same dot
	float near = smoothstep(1.9, 3.4, p.x) * (1.0 - smoothstep(0.3, 0.8, p.y));
	w = mix(w, CAMERA_POSITION_WORLD, near * min(1.4 / distance(w, CAMERA_POSITION_WORLD), 0.2));
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * n, 0.0)).xyz);
}

void fragment() {
	NORMAL = FRONT_FACING || ball > 0.5 ? NORMAL : -NORMAL;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	float fade = exp(-under * deep);
	if (ball > 0.5) {
		ALBEDO = mix(sea, mix(cork, vec3(0.95, 0.88, 0.74), far_), fade);
		ALPHA = fade * (1.0 - faint);
	} else {
		vec2 g = UV * vec2(nu - 1.0, nv - 1.0) * meshes;
		vec2 r = vec2(g.x + g.y, g.x - g.y);             // meshes standing on a corner
		vec2 px = fwidth(r) + 1e-5;
		vec2 d = abs(fract(r) - 0.5);
		vec2 line = smoothstep(0.5 - cord_wide - px, vec2(0.5 - cord_wide) + px * 0.2, d);
		float c = max(line.x, line.y);
		c = mix(c, cord_wide * 3.4, smoothstep(0.35, 0.9, max(px.x, px.y)));     // too fine to see: as much of it as is covered
		float edge = smoothstep(1.6, 0.4, UV.y * (nv - 1.0) * meshes) * 0.9;     // the head rope
		c = max(c, edge * (1.0 - smoothstep(0.35, 0.9, px.x) * 0.4));
		float small = smoothstep(0.35, 0.9, max(px.x, px.y));
		c = mix(c, max(c, patch), small * step(1e-4, under));
		c = mix(c, 0.94, shut);
		ALBEDO = mix(sea, cord * (1.0 + 0.6 * shut * sin(UV.x * 900.0) * sin(UV.y * 60.0)), fade * 0.8 + 0.2);
		ALBEDO *= 1.0 - 0.6 * small * step(1e-4, under);
		ALPHA = c * mix(fade, sqrt(fade), small) * (under > 0.0 ? 0.85 : 1.0) * (1.0 - faint);
	}
}
