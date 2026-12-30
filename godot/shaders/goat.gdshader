shader_type spatial;
render_mode cull_disabled;
// GOAT1 (30 Dec 2026): one goat (tools/kit/goat/goat.py made it, scripts/goats_view.gd puts them up, a pen's in one MultiMesh). It walks, grazes and lies down here, on the card.
// CUSTOM0 = what the mask of the coat says: r 1 the first colour, 0 the second; g horn, hoof, nose; b light lost in the folds; a eye.
// UV = (which leg: 1, 2 before, 3, 4 behind, how far down it), UV2 = (0 the body, to 1 up the neck, to 2 the head; 1 ear, 2 tail).
// INSTANCE_CUSTOM: x = where in the stride (0 to 1), y = how much it walks, z = its head: 0 up, 1 at the ground, w = the coat's number + 0.9 when it lies.

uniform vec3 first[8] : source_color;
uniform vec3 second[8] : source_color;
uniform vec3 third[8] : source_color;
uniform vec4 where_[8];                     // how much of the third colour: the face, the flanks, the lower legs, the belly
uniform vec3 horn : source_color = vec3(0.36, 0.31, 0.25);
uniform vec3 hoof : source_color = vec3(0.13, 0.11, 0.10);
uniform float clock = 0.0;                  // seconds, standing still in a pause
uniform float swing = 0.34;                 // how far a leg swings (radians)
varying flat int coat;
varying vec4 mask;
varying vec3 rest;                          // where this spot is on a goat that stands still
varying float head;
varying flat float who;

vec2 turn(vec2 p, float a) {                 // (y, z): a leg that hangs down goes forward for a > 0
	float s = sin(a);
	float c = cos(a);
	return vec2(p.x * c + p.y * s, p.y * c - p.x * s);
}

void about(inout vec3 p, inout vec3 n, vec2 at, float a) {
	p.yz = at + turn(p.yz - at, a);
	n.yz = turn(n.yz, a);
}

float hash(float x) {
	return fract(sin(x * 78.233) * 43758.5453);
}

void vertex() {
	mask = CUSTOM0;
	rest = VERTEX;
	head = UV2.y > 0.5 ? 0.0 : clamp(UV2.x - 1.0, 0.0, 1.0);
	who = hash(float(INSTANCE_ID) * 3.7 + 0.31);
	coat = int(floor(INSTANCE_CUSTOM.w + 0.01));
	float lie = clamp((INSTANCE_CUSTOM.w - float(coat)) / 0.9, 0.0, 1.0);
	float walk = INSTANCE_CUSTOM.y;
	float graze = INSTANCE_CUSTOM.z;
	float ph = INSTANCE_CUSTOM.x;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	int leg = int(UV.x + 0.5);
	if (leg > 0) {
		bool fore = leg < 3;
		bool right = leg == 2 || leg == 4;
		float t = fract(ph + (fore ? 0.25 : 0.0) + (right ? 0.5 : 0.0));
		float a;
		float lift = 0.0;
		if (t < 0.62) {
			a = mix(swing, -swing, t / 0.62);
		} else {
			float u = (t - 0.62) / 0.38;
			a = mix(-swing, swing, smoothstep(0.0, 1.0, u));
			lift = sin(u * PI);
		}
		vec2 hip = fore ? vec2(0.50, 0.245) : vec2(0.58, -0.25);
		vec2 knee = fore ? vec2(0.232, 0.240) : vec2(0.280, -0.352);
		float low = 1.0 - smoothstep(knee.x - 0.035, knee.x + 0.035, p.y);
		float high = smoothstep(0.06, 0.42, UV.y);
		float bend = walk * lift * (fore ? -0.95 : 0.55) + lie * (fore ? -2.75 : 0.10);
		about(p, n, knee, bend * low);
		about(p, n, hip, (a * walk + lie * (fore ? 1.36 : 1.30)) * high);
		p.x += lie * sign(p.x) * 0.035 * high;
	}
	if (UV2.y > 1.5) {
		float g = hash(float(INSTANCE_ID) + 3.1);
		float wag = smoothstep(0.80, 0.90, sin(clock * (0.5 + 0.4 * g) + g * 40.0));
		p.x += (p.y - 0.69) * 0.9 * wag * sin(clock * 21.0);
	} else {
		if (UV2.y > 0.5) {
			float g = hash(float(INSTANCE_ID) * 1.7 + sign(p.x));
			p.y -= abs(p.x) * 0.55 * smoothstep(0.93, 0.98, sin(clock * (0.8 + g) + g * 30.0)) + abs(p.x) * 0.10 * graze;
		}
		float up = clamp(UV2.x, 0.0, 1.0);
		if (up > 0.0) {
			float hd = clamp(UV2.x - 1.0, 0.0, 1.0);
			float nod = walk * 0.05 * sin(ph * TAU * 2.0);
			about(p, n, vec2(0.945, 0.505), hd * (graze * 1.12 + lie * 0.05));
			about(p, n, vec2(0.63, 0.27), -(up * (graze * 1.90 + nod)));
		}
	}
	p.y += walk * 0.010 * cos(ph * TAU * 2.0) - lie * 0.335;
	if (lie > 0.0) {                          // what would be under the ground is pressed flat on it
		p.y = mix(p.y, max(p.y, 0.012 + 0.10 * max(p.y, 0.0)), lie);
	}
	VERTEX = p;
	NORMAL = normalize(n);
	COLOR = vec4(1.0);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = i.x + i.y * 57.0 + i.z * 113.0 + vec4(0.0, 57.0, 113.0, 170.0);
	vec4 l = fract(sin(a * 0.1031) * 43758.5453);
	vec4 r = fract(sin((a + 1.0) * 0.1031) * 43758.5453);
	vec4 m = mix(l, r, f.x);
	vec2 q = mix(m.xz, m.yw, f.y);
	return mix(q.x, q.y, f.z);
}

void fragment() {
	vec4 w = where_[coat];
	// the edge of a patch is never a straight line; each goat has its own
	float edge = noise(rest * 17.0 + who * 40.0) * 0.6 + noise(rest * 41.0) * 0.4 - 0.5;
	vec3 c = mix(second[coat], first[coat], smoothstep(0.25, 0.75, mask.r));
	float white = w.x * head * smoothstep(0.008, -0.008, abs(rest.x) - 0.020 - edge * 0.016) * step(rest.y, 0.965);
	vec3 f = vec3(0.0, rest.y - 0.56 - 0.10 * (who - 0.5), rest.z + 0.05 - 0.16 * (rest.x > 0.0 ? who : 1.0 - who));
	white = max(white, step(0.02, w.y) * smoothstep(0.02, -0.02, length(f.yz * vec2(1.0, 0.85)) - (0.05 + 0.13 * w.y) - edge * 0.13) * step(rest.z, 0.32));
	white = max(white, w.z * smoothstep(0.02, -0.02, rest.y - 0.25 - edge * 0.14));
	white = max(white, w.w * smoothstep(0.02, -0.02, rest.y - 0.43 - edge * 0.07) * step(0.32, rest.y));
	c = mix(c, third[coat], clamp(white, 0.0, 1.0));
	// a short rough coat: strands that hang down
	float strand = noise(vec3(rest.x * 60.0, rest.y * 14.0, rest.z * 95.0)) * 0.6 + noise(rest * vec3(130.0, 34.0, 190.0)) * 0.4;
	c *= 0.80 + 0.40 * strand;
	c *= 0.92 + 0.16 * who;
	c = mix(c, rest.y > 0.80 ? horn * (0.82 + 0.30 * step(0.5, fract(length(rest.yz - vec2(0.97, 0.51)) * 38.0))) : hoof, clamp(mask.g, 0.0, 1.0));
	ALBEDO = c * mask.b;
	ROUGHNESS = mix(0.92, 0.25, step(0.5, mask.a));
	SPECULAR = mix(0.15, 0.5, step(0.5, mask.a));
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
