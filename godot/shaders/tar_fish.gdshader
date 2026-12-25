shader_type spatial;
render_mode cull_disabled;
// T3-net (26 Dec 2026): the fish out of the tartana's net (scripts/tar_catch.gd). VERTEX is a corner of a fish one metre long that swims along z; CUSTOM0: where it comes to
// lie (the boat's metres) and its number (0 to 1); CUSTOM1: when it falls out of the bag, which way it lies, how long it is, a number of its own. UV: along it, and round it.
instance uniform vec4 now = vec4(-1.0, 0.0, 0.0, 0.0);   // the second; the first and the last of them that lie there (the rest are in the crates, or were never caught); is there a tuna
instance uniform vec3 bag = vec3(0.6, 1.0, -1.5);       // where the bag is
uniform float jump = 0.24;
uniform float tires = 7.0;
varying float kind;

float rnd(float a) {
	return fract(sin(a * 91.7 + 3.1) * 4375.5);
}

void vertex() {
	float nr = CUSTOM0.w;
	float own = CUSTOM1.w;
	kind = own > 1.5 ? 1.0 : 0.0;
	float s = now.x - CUSTOM1.x;
	bool here = kind > 0.5 ? now.w > 0.5 && now.z > now.y : nr >= now.y && nr < now.z;
	if (!here || now.x < 49.8) {
		VERTEX = vec3(0.0, -0.4, -2.0);           // all its corners in one place under the deck
	} else {
		const float FALL = 0.55;
		float alive = exp(-max(s - FALL, 0.0) / tires);
		float t = s - FALL;
		float up = 0.0;
		float busy = s < FALL ? 1.0 : 0.0;       // 1 = in the air or beating with its tail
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
		p *= CUSTOM1.z;
		// lying on its side, turned as it fell
		float roll = 1.45 * (rnd(own + 5.0) > 0.5 ? 1.0 : -1.0) + 0.25 * sin(own * 30.0) + turn * 1.3;
		float yaw = CUSTOM1.y + turn * 0.6;
		float dive = turn * 0.4;
		vec3 at = CUSTOM0.xyz + vec3(0.0, up, 0.0);
		if (s < FALL) {                            // in the bag, then through the air
			float w = clamp(s / FALL, 0.0, 1.0);
			vec3 in_bag = bag + (vec3(rnd(own + 1.0), rnd(own + 2.0), rnd(own + 3.0)) - 0.5) * vec3(0.30, 0.34, 0.34);
			at = mix(in_bag, CUSTOM0.xyz, w);
			at.y = mix(in_bag.y, CUSTOM0.y, w * w) + 0.22 * w * (1.0 - w) * 4.0 * 0.5;
			dive = mix((1.35 - 0.6 * rnd(own + 4.0)) * (rnd(own + 8.0) > 0.4 ? 1.0 : -1.0), 0.0, smoothstep(0.2, 1.0, w));   // it hangs in the bag, head or tail down
			roll += (1.0 - w) * 2.0 * (rnd(own + 6.0) - 0.5) + 0.25 * sin(now.x * 9.0 + own * 60.0) * (1.0 - w);
			p *= smoothstep(49.8, 50.6, now.x);
		}
		mat3 R = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)))
			* mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(dive), sin(dive)), vec3(0.0, -sin(dive), cos(dive)))
			* mat3(vec3(cos(roll), sin(roll), 0.0), vec3(-sin(roll), cos(roll), 0.0), vec3(0.0, 0.0, 1.0));
		VERTEX = at + R * p;
		if (s >= FALL) {
			VERTEX.y = max(VERTEX.y, CUSTOM0.y - 0.03 * CUSTOM1.z);
		}
		NORMAL = R * n;
	}
}

void fragment() {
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
