shader_type spatial;
render_mode cull_disabled;
// T3-net (26 Dec 2026): the fish out of the tartana's net (scripts/tar_catch.gd). VERTEX is a corner of a fish one metre long that swims along z; CUSTOM0: where it comes to
// lie (the boat's metres) and its number (0 to 1); CUSTOM1: when it falls out of the bag, which way it lies, how long it is, a number of its own. UV: along it, and round it.
instance uniform vec4 now = vec4(-1.0, 0.0, 0.0, 0.0);   // the second; the first and the last of them that lie there (the rest are in the crates, or were never caught); how many tuna
instance uniform vec3 bag = vec3(0.6, 1.0, -1.5);       // where the middle of the bag is
instance uniform vec2 full = vec2(0.24, 0.30);          // half its width and its height
instance uniform vec3 hang = vec3(0.0, -1.0, 0.0);      // which way the bag hangs from its neck (it swings aslant as it is heaved over the rail)
instance uniform vec3 water = vec3(0.0);                // how the sea lies round the boat (as in tar_net.gdshader)
instance uniform float own_boat = 0.5;                  // this boat's own number: its heap is turned and as big as its own
uniform vec2 heap = vec2(-0.36, -2.13);                 // the middle of the heap
varying float under;
uniform float jump = 0.24;
uniform float tires = 7.0;
uniform float falls = 0.55;                              // seconds from the bag to the deck
varying float kind;

float rnd(float a) {
	return fract(sin(a * 91.7 + 3.1) * 4375.5);
}

void vertex() {
	float nr = CUSTOM0.w;
	float own = CUSTOM1.w;
	kind = own > 1.5 ? 1.0 : 0.0;
	float s = now.x - CUSTOM1.x;
	bool here = kind > 0.5 ? nr < now.w : nr >= now.y && nr < now.z;
	under = 0.0;
	vec3 lies = CUSTOM0.xyz;
	float size = CUSTOM1.z;
	if (kind < 0.5) {
		float g = own_boat * TAU;
		lies.xz = heap + mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * (lies.xz - heap);
		size *= 0.92 + 0.16 * own_boat;
	}
	if (!here) {
		VERTEX = vec3(0.0, -0.4, -2.0);           // all its corners in one place under the deck
	} else {
		float alive = exp(-max(s - falls, 0.0) / tires);
		float t = s - falls;
		float up = 0.0;
		float busy = s < falls ? 1.0 : 0.0;       // 1 = in the air or beating with its tail
		float turn = 0.0;
		if (t > 0.0) {
			float each = 0.55 + 0.5 * rnd(own);
			float k = floor(t / each + own);
			float u = fract(t / each + own) * each;
			float h = jump * alive * (0.35 + 0.9 * rnd(k + own * 7.0)) * (kind > 0.5 ? 0.5 : 1.0);
			float air = 2.0 * sqrt(2.0 * h / 9.8);
			float does = step(rnd(k * 1.7 + own * 13.0), 0.10 + 0.75 * alive) * step(0.04, alive);
			float w = clamp(u / air, 0.0, 1.0);
			up = does * h * 4.0 * w * (1.0 - w);
			turn = does * sin(PI * w) * (rnd(k + own) - 0.5) * 2.0;
			busy = max(does * smoothstep(0.0, 0.05, u) * smoothstep(air + 0.18, air, u), 0.0);
		}
		// its own shape: it beats with its tail
		vec3 p = VERTEX;
		vec3 n = NORMAL;
		float beat = sin(now.x * (38.0 + 12.0 * own) + own * 40.0) * busy;
		float back = 0.35 - p.z;
		float bend = (0.10 * beat + 0.05 * sin(own * 50.0)) * (back * back + 0.4 * (p.z - 0.1) * (p.z - 0.1));
		p.x += bend;
		p *= size;
		// lying on its side, turned as it fell
		float roll = 1.45 * (rnd(own + 5.0) > 0.5 ? 1.0 : -1.0) + 0.25 * sin(own * 30.0) + turn * 1.3;
		float yaw = CUSTOM1.y + turn * 0.6;
		float dive = turn * 0.4;
		vec3 at = lies + vec3(0.0, up, 0.0);
		mat3 leans = mat3(1.0);
		if (s < falls) {                            // in the bag, then through the air
			float w = clamp(s / falls, 0.0, 1.0);
			float a = rnd(own + 1.0) * TAU;
			float tall_ = rnd(own + 2.0) * 1.25 - 1.0;                      // the fish lie one on the other from its bottom up, inside the meshes
			float r = sqrt(max(1.0 - tall_ * tall_, 0.0)) * sqrt(rnd(own + 3.0));
			vec3 in_bag = vec3(cos(a) * r, tall_, sin(a) * r) * max(vec3(full.x, full.y, full.x) - 0.30 * size, vec3(0.03));
			if (kind > 0.5) {                          // a tuna is as long as the bag is tall: they stand steep in it, side by side
				a = (nr + 0.17) * TAU / 3.0;
				in_bag = vec3(cos(a) * full.x * 0.22, (0.03 * nr - 0.10) * full.y, sin(a) * full.x * 0.22);
			}
			in_bag = mix(in_bag, vec3(0.0, -full.y, 0.0), smoothstep(-0.35, 0.0, s));      // out at the bottom
			vec3 up_ = normalize(mix(-hang, vec3(0.0, 1.0, 0.0), w));
			vec3 fore = normalize(vec3(0.0, 0.0, 1.0) - up_ * up_.z);
			leans = mat3(cross(up_, fore), up_, fore);
			in_bag = bag + leans * in_bag;
			at = mix(in_bag, lies, w);
			at.y = mix(in_bag.y, lies.y, w * w);
			dive = mix((kind > 0.5 ? 1.22 : 1.2 * rnd(own + 4.0)) * (rnd(own + 8.0) > 0.4 ? 1.0 : -1.0), 0.0, smoothstep(0.2, 1.0, w));   // it hangs in the bag, head or tail down
			roll += (1.0 - w) * 2.0 * (rnd(own + 6.0) - 0.5) + 0.25 * sin(now.x * 9.0 + own * 60.0) * (1.0 - w);
		}
		mat3 R = leans * mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)))
			* mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(dive), sin(dive)), vec3(0.0, -sin(dive), cos(dive)))
			* mat3(vec3(cos(roll), sin(roll), 0.0), vec3(-sin(roll), cos(roll), 0.0), vec3(0.0, 0.0, 1.0));
		VERTEX = at + R * p;
		if (s >= falls) {
			VERTEX.y = max(VERTEX.y, lies.y - 0.03 * size);
		} else {
			float top = water.x + water.y * VERTEX.x + water.z * VERTEX.z + 0.05;
			if (VERTEX.x < 1.40) {
				VERTEX.y = max(VERTEX.y, 0.46);         // aboard: not through the deck
			}
			if (VERTEX.y < top) {                      // still under water: drawn on the water where the eye sees it, fainter the deeper it is
				vec3 eye_ = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
				if (eye_.y > top + 0.25) {
					under = top - VERTEX.y;
					VERTEX.y = top - under * 0.72;
					VERTEX = eye_ + (VERTEX - eye_) * ((eye_.y - top - 0.03) / (eye_.y - VERTEX.y));
				}
			}
		}
		NORMAL = R * n;
	}
}

void fragment() {
	if (under > 0.0 && fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.99, 78.23))) * 43758.5) > 0.75 * exp(-under * 0.9)) {
		discard;
	}
	float round_ = abs(UV.y - 0.5) * 2.0;             // 1 = back, 0 = belly
	float wave = 0.5 + 0.5 * sin(UV.x * 62.0 + 3.0 * sin(round_ * 9.0));
	vec3 back = mix(vec3(0.045, 0.13, 0.17), vec3(0.012, 0.03, 0.045), smoothstep(0.35, 0.65, wave));
	back = mix(back, vec3(0.014, 0.028, 0.06), kind);
	float edge = smoothstep(0.52, 0.66, round_ + 0.05 * (wave - 0.5) * (1.0 - kind));
	vec3 c = mix(mix(vec3(0.60, 0.60, 0.56), vec3(0.34, 0.41, 0.44), smoothstep(0.1, 0.45, round_)), back, edge);
	float eye = distance(vec2(UV.x * 2.2, round_), vec2(0.90 * 2.2, 0.60));
	c = mix(c, vec3(0.75, 0.72, 0.55), smoothstep(0.075, 0.06, eye));
	c = mix(c, vec3(0.01), smoothstep(0.045, 0.035, eye));
	c = mix(c, back * 1.5, step(UV.x, 0.09));         // tail
	ALBEDO = c;
	METALLIC = 0.25 * (1.0 - edge);
	ROUGHNESS = 0.24;
	SPECULAR = 0.65;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
