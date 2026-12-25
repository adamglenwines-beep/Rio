shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// T1: the yard, the sails and all the ropes of a tartana or a leudo (scripts/big_rig.gd makes the mesh, data/big_boats.json has the
// numbers). Nothing stands still in the mesh: every corner only knows WHAT it is a corner of, and its place is worked out here from a few
// numbers for each boat, so that T2 can hoist, fill, swing over and shake the sail without a new mesh and without the processor.
// Frame: the boat's own, bow at +z, port at +x, the water at y = 0.
//
// UV2.y what it is: 0 a fixed block, 1 a rope, 2 the big sail, 3 the jib, 4 the yard.
// sail: CUSTOM0.xy = (s, t): s along the yard (0 the fore end, 1 the peak), t down along the cloth to the free edge below (0 the yard).
// yard: CUSTOM0.xyz = how far along the yard (0 to 1), and off its middle downwards and to port; NORMAL in those three directions too.
// rope: CUSTOM0 and CUSTOM1 its two ends (see `place`), CUSTOM2 = (how thick, how far it hangs through, when it is seen, 1 = it runs), UV2.x = how
// far along it is (0 to 1), UV.x = which edge (-1 or 1).

// for each boat, all of them 0 to 1 unless said otherwise. T2 feeds them.
instance uniform vec4 sail = vec4(0.0, 1.0, 0.0, 0.0);      // x: how far it is set (0 = rolled up along the yard); y: the side it lies on
                                                            // (1 = port, -1 = starboard, 0 = on its way over); z: how full; w: how much it flutters
instance uniform vec4 trim = vec4(1.0, 0.4, 0.0, 0.0);      // x: how high the yard hangs (1 = up); y: how far the sheet is let out;
                                                            // z: how far the jib is set; w: this boat's own share of a wave, so that no two flutter alike

instance uniform float pulled = 0.0;                        // T2: metres of the halyard's fall that have run down through the hands of the man at the ropes

uniform vec3 flog = vec3(9.0, 14.5, 11.0);                 // T2, 25 Dec: how quickly a slack sail flaps (big sail: its two beats; jib), and how much
uniform float flog_wild = 1.0;                              // wilder it flaps when it hangs quite slack (data/big_boats.json, sailing.flap)
uniform vec2 cast_off = vec2(0.36, 0.6);                    // T2, 25 Dec: how far the sail is set when the side ropes on its side are cast off, and when they are fast at the mast (sailing.side_ropes)
uniform vec3 brought = vec3(1.15, 0.7, 0.35);              // where they are made fast on the mast: metres above the deck; how far ahead of the mast their ends go round, clear of the man; how far a loose one bows out
uniform vec3 mast_foot;                                     // the middle of the mast on the deck
uniform float mast_round;                                   // its radius there
uniform float clock = 0.0;                                  // seconds; stands still while the game is paused (BigBoats.tick)
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // alpha: how bleached the canvas is
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dye : source_color = vec3(0.8);                // the canvas, fresh
uniform vec3 faded : source_color = vec3(0.9);              // and where sun and salt have been at it
uniform vec3 rope_colour : source_color = vec3(0.5, 0.42, 0.28);
uniform vec3 wood_colour : source_color = vec3(0.5, 0.38, 0.26);
uniform float through = 0.3;                                // how much of the sun shines through the canvas
uniform vec4 bands = vec4(0.8, 0.85, 0.9, 1.0);             // where in the picture the canvas ends and the strips start: rolled cloth, wood, rope
const vec3 ROPE_MEAN = vec3(0.396, 0.381, 0.339);           // the rope's strip in the picture, averaged (rig/canvas.py prints it)
uniform float least = 1.2;                                  // no rope is thinner on the screen than so many dots
uniform vec2 rope_far = vec2(260.0, 420.0);                 // metres from the eye: ropes start to fade, and are gone
uniform vec2 rope_plain = vec2(2.0, 6.0);                   // dots wide on the screen: below the first a rope is one plain colour, above the second its twist shows whole
uniform float rope_power = 0.75;                            // how a widened rope fades (1 = as much as it was widened)

uniform vec3 fore_end;                                      // the yard: its fore end when it is up, where it hangs, its length
uniform vec3 hangs;
uniform float yard_length;
uniform float hang_at;                                      // how far along the yard the halyard holds it
uniform float yard_bend;                                    // metres its ends bend down
uniform float yard_round;                                   // radius of the mast and the yard together: how far it lies beside the mast
uniform vec3 mast_way;                                      // up along the mast
uniform float drop;                                         // metres it is lowered when trim.x = 0
uniform vec2 laced;                                         // the part of the yard the canvas is laced to
uniform vec2 clew_at;                                       // the free corner when set: how far along the yard its foot is, metres from the yard
uniform vec4 swing;                                         // the yard's and the canvas' angle with the sheet in and out: yard in, yard out, cloth in, cloth out
uniform vec4 belly;                                         // depth of the belly in the middle, along the foot, along the leech; how far the foot is cut down
uniform vec4 roll;                                          // the rolled-up canvas: radius, how much the ties pull it in, how far it hangs between them; ties along the yard
uniform vec4 roll_shape = vec4(0.75, 0.55, 0.45, 0.0);      // T4, 25 Dec: its middle's place under the yard, in its own radius; how thick it is at the fore end and how much it grows from there; 0: towards the peak, 1: towards the middle, and thin again at the peak
uniform vec3 roll_pale = vec3(0.0, 0.0, 1.0);               // T4, 25 Dec: the rolled canvas: bleached at least so far; how much softer its painted creases are; how bright
const vec3 ROLL_MEAN = vec3(0.84, 0.82, 0.79);              // the rolled cloth's strip in the picture, without its creases
uniform vec2 shake;                                         // flutter: metres at the edge, waves to the metre
uniform vec3 jib_tack;                                      // the jib: its foot on the bowsprit, its head on the forestay, its free corner to port, its place on the bowsprit when down
uniform vec3 jib_head;
uniform vec3 jib_clew;
uniform vec3 jib_down;
uniform vec4 jib_roll;                                      // radius, pulled in, hangs, ties
uniform float jib_belly;
uniform float shade_off = 0.3;                              // metres the canvas stands further from the sun for its own shadow, at the least,
uniform float shade_most = 2.5;                             // and at the most: the more the light grazes it, the more it needs
const float SHADE_SHEET = 2048.0;                           // dots of the shadow picture for one part of the distance (project: 4096 for 2 by 2 parts)
uniform vec2 graze = vec2(0.10, 0.38);                      // light that meets the canvas flatter than the first throws no shadow on it, steeper than the second a whole one

varying flat int what;
varying vec4 v_data;                                        // rope: (-, length so far, how thick, how plain); sail: (s, t, how far set, ties)
varying vec3 v_uv2;
varying float v_dim;
varying vec3 v_cloth;                                       // the canvas' own direction, without the bumps
varying vec2 v_rope;                                        // a rope's half width, and how far off its middle this is, in dots of the screen

float ease(float x) { return x * x * (3.0 - 2.0 * x); }

vec3 turned(vec3 v, float a) { return vec3(v.x * cos(a) + v.z * sin(a), v.y, v.z * cos(a) - v.x * sin(a)); }

// The yard's own three directions (along it, away below it, to port) and the point it hangs at, for this boat now.
void yard_frame(out vec3 h, out vec3 along, out vec3 down, out vec3 side) {
	float s = sail.y;
	vec3 up = normalize(mast_way);
	h = hangs - up * drop * (1.0 - trim.x);
	float fore = hang_at * yard_length;                       // let down, its fore end stays as high as it was and goes out over the bow
	float high = min(h.y - fore_end.y, fore * 0.98);
	along = vec3(0.0, high, -sqrt(fore * fore - high * high)) / fore;
	float a = -s * radians(mix(swing.x, swing.y, trim.y)) * max(sail.x, 0.15);
	along = turned(along, a);
	side = turned(vec3(1.0, 0.0, 0.0), a);
	down = normalize(along * along.y - vec3(0.0, 1.0, 0.0));
	h += vec3(s, 0.0, sqrt(max(0.0, 1.0 - s * s)) - 1.0) * yard_round;   // beside the mast; on its way over it goes round in front
}

vec3 on_yard(float y, vec3 h, vec3 along, vec3 down) {
	float m = (y - hang_at) * yard_length;
	float k = (y - hang_at) / max(hang_at, 1.0 - hang_at);
	return h + along * m + down * yard_bend * k * k;
}

float hum(float x) { return sin(x) * 0.6 + sin(x * 2.3 + 1.7) * 0.4; }

// A rolled-up sail in a cut across the roll: how far down and how far to the side its cloth is. n: which stretch between two ties, c: how far into it.
vec2 rolled(float s, float t, vec4 r, float grows, float seed, float lies) {
	float u = s * r.w;
	float n = floor(u + 0.0001);
	float c = u - n;
	float mid = pow(max(sin(c * PI), 0.0), 0.7);
	float size = r.x * grows * mix(1.0 - r.y, 1.0, mid) * (0.9 + 0.2 * fract(sin((n + seed) * 12.9898) * 43758.5453) * mid);
	float a = t * TAU + 0.5;
	float folds = 1.0 + mid * (0.13 * sin(a * 3.0 + n * 2.1 + c * 2.0) + 0.08 * sin(a * 5.0 - n * 1.3 - c * 3.0));
	return vec2(size * (lies + r.z * mid * (0.6 + 0.4 * fract(sin((n + seed) * 78.233) * 437.5453))) - cos(a) * size * folds * 1.05, sin(a) * size * folds * 0.86);
}

// The ties are not all as far apart.
float uneven(float s) { return 0.013 * sin(s * 41.0) * min(1.0, (1.0 - s) * 6.0) * min(1.0, s * 6.0); }

vec3 big_sail(float s, float t, vec3 h, vec3 along, vec3 down, vec3 side) {
	float o = clamp(sail.x * 1.4 - 0.4 * s, 0.0, 1.0);       // the fore end opens first, the peak last
	o = ease(o);
	vec3 at = on_yard(mix(laced.x, laced.y, s), h, along, down);
	vec3 set = at;
	vec3 peak = on_yard(laced.y, h, along, down);
	float a = radians(mix(swing.z, swing.w, trim.y)) * sail.y;
	vec3 clew = on_yard(clew_at.x, h, along, down) + clew_at.y * (down * cos(a) + side * sin(a));
	vec3 leech = clew - peak;
	vec3 out_ = normalize(cross(leech, along));               // away from the canvas, to port
	out_ *= sign(dot(out_, side));
	float wc = t * s, wp = s * (1.0 - t), wf = 1.0 - s;
	set += leech * wc + down * 0.02 * (1.0 - t);
	float deep = belly.x * 27.0 * wf * wp * wc + belly.y * 4.0 * wf * wc + belly.z * 4.0 * wp * wc;
	set += out_ * deep * sail.z * sail.y;
	set -= vec3(0.0, belly.w * 4.0 * wf * wc * t, 0.0);
	float wild = sail.w * (1.0 + flog_wild * sail.w);                     // T2: hanging slack the whole canvas flogs, not only its edge
	if (sail.w > 0.0) {                                       // it shakes from the free edges inwards
		float near = pow(t, mix(1.5, 0.9, sail.w)) * s + 0.35 * pow(s, 6.0) * wc;
		float run = clock + trim.w * 40.0;
		float d = wc * clew_at.y * shake.y;
		set += out_ * wild * shake.x * near * (sin(d * 1.0 - run * flog.x + s * 5.0) * 0.65 + sin(d * 1.9 - run * flog.y - s * 9.0) * 0.35);
	}
	vec2 r = rolled(s, t, roll, roll_shape.y + roll_shape.z * mix(sqrt(s), pow(max(sin(s * PI), 0.0), 0.6), roll_shape.w), 0.0, roll_shape.x);
	vec3 up = on_yard(mix(laced.x, laced.y, s + uneven(s)), h, along, down) + down * (r.x - 0.012) + side * r.y;
	float bunch = o * (1.0 - o);                              // half way it hangs in folds from the yard
	return mix(up, set, o) + out_ * bunch * 0.7 * sin(s * roll.w * PI * 1.5 + t * 2.0) * t * min(1.0, s * 3.0);
}

vec3 jib(float s, float t) {
	float o = ease(clamp(trim.z, 0.0, 1.0));
	vec3 clew = jib_clew * vec3(sail.y, 1.0, 1.0);
	vec3 luff = mix(jib_tack, jib_head, s);
	float wc = t * (1.0 - s), wh = s, wk = (1.0 - s) * (1.0 - t);
	vec3 set = luff + (clew - jib_tack) * wc;
	vec3 out_ = normalize(cross(jib_head - jib_tack, clew - jib_tack));
	out_ *= out_.x < 0.0 ? -1.0 : 1.0;
	set += out_ * jib_belly * sail.y * sail.z * (27.0 * wc * wh * wk * 0.8 + 4.0 * wc * wh * 0.45 + 4.0 * wc * wk * 0.6);
	if (sail.w > 0.0) {
		set += out_ * sail.w * (1.0 + flog_wild * sail.w) * shake.x * 0.6 * t * (1.0 - s) * sin(wc * 6.0 - (clock + trim.w * 40.0) * flog.z + s * 7.0);
	}
	vec3 along = normalize(jib_down - jib_tack);
	vec3 side = normalize(cross(along, vec3(0.0, 1.0, 0.0)));
	vec3 over = cross(side, along);
	vec2 r = rolled(s, t, jib_roll, 0.5 + 0.7 * sqrt(max(0.0, sin(clamp(s, 0.02, 0.98) * PI))), 5.0, 0.75);
	vec3 rolled_up = mix(jib_tack, jib_down, s) + over * (jib_roll.x * 0.9 - r.x * 0.6) + side * r.y;
	return mix(rolled_up, set, o) + out_ * o * (1.0 - o) * 0.4 * sin(s * 20.0 + t * 3.0) * t;
}

// T2, 25 Dec: how far the side rope with its foot at p is on its way from the rail (0) to the mast (1): only the one on the sail's side, and only
// when the canvas is about to come over.
float loose(vec3 p) {
	float later = clamp(0.3 - p.z, 0.0, 2.0) * 0.07;           // one after the other, the foremost first
	return smoothstep(0.15, 0.7, sail.y * sign(p.x)) * smoothstep(cast_off.x + later, cast_off.y + later, sail.x);
}

// And where its foot is then. It drops from the rail on to the deck, goes round ahead of the man at the ropes and up to the mast, where it is
// made fast. (It used to go straight across the deck, cut off in the air and through the man.)
vec3 loosed(vec3 p) {
	float a = loose(p);
	vec3 fast = mast_foot + normalize(mast_way) * (brought.x + p.z * 0.12);     // (one a little above the other)
	fast += vec3(sign(p.x) * (mast_round + 0.02), 0.0, p.z * 0.05);
	vec3 round_ = vec3(p.x * 0.8, 0.0, mast_foot.z + brought.y * 2.0);           // (a bend: it comes half as far)
	vec3 at = mix(mix(p, round_, a), mix(round_, fast, a), a);
	at.y = mix(mix(p.y, mast_foot.y + 0.05, smoothstep(0.0, 0.22, a)), fast.y, smoothstep(0.7, 1.0, a));
	return at;
}

// Where a rope is made fast. p.w: 0 a fixed place; 1 on the yard (how far along, metres below, metres to port); 2 the big sail's free corner;
// 3 a fixed place on the side the sail lies on; 4 the jib's free corner; 5 on the canvas (s, t); 6 so far below a place on the canvas (s, t, metres);
// 7 the foot of a shroud: the one on the sail's side is cast off and brought in to the mast (`loosed`); 8 the point the yard hangs at; 9 a fixed place on the other side
vec3 place(vec4 p, vec3 h, vec3 along, vec3 down, vec3 side) {
	int k = int(p.w + 0.5);
	if (k == 1) return on_yard(p.x, h, along, down) + down * p.y + side * p.z;
	if (k == 2) return big_sail(1.0, 1.0, h, along, down, side);
	if (k == 3) return p.xyz * vec3(ease(sail.y * 0.5 + 0.5) * 2.0 - 1.0, 1.0, 1.0);
	if (k == 9) return p.xyz * vec3(1.0 - ease(sail.y * 0.5 + 0.5) * 2.0, 1.0, 1.0);
	if (k == 4) return jib(0.0, 1.0);
	if (k == 5) return big_sail(p.x, p.y, h, along, down, side) + side * p.z;
	if (k == 6) return big_sail(p.x, p.y, h, along, down, side) - vec3(0.0, abs(p.z), 0.0) + side * (p.z > 0.0 ? 0.03 : -0.03);
	if (k == 7) return loosed(p.xyz);
	if (k == 8) return h + along * p.x + down * p.y;
	return p.xyz;
}

void vertex() {
	what = int(UV2.y + 0.5);
	v_dim = 1.0;
	v_rope = vec2(0.0);
	v_cloth = vec3(0.0);
	vec3 h, along, down, side;
	yard_frame(h, along, down, side);
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
	bool flat_eye = PROJECTION_MATRIX[3][3] > 0.5;                   // (the sun looks at the shadows without perspective)
	vec3 look = normalize((inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[2].xyz, 0.0)).xyz);
	float shade_dot = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * SHADE_SHEET);   // metres of a dot of the shadow picture
	float dot_ = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	if (what == 2 || what == 3) {
		float s = CUSTOM0.x, t = CUSTOM0.y;
		float e = 0.004;
		float s0 = min(s, 1.0 - e), t0 = min(t, 1.0 - e);
		float ss = max(s0, 0.03);
		vec3 p0, ps, pt;
		if (what == 2) {
			VERTEX = big_sail(s, t, h, along, down, side);
			p0 = big_sail(ss, t0, h, along, down, side);
			ps = big_sail(ss + e, t0, h, along, down, side);
			pt = big_sail(ss, t0 + e, h, along, down, side);
		} else {
			ss = min(s0, 0.97);
			VERTEX = jib(s, t);
			p0 = jib(ss, t0);
			ps = jib(ss + e, t0);
			pt = jib(ss, t0 + e);
		}
		TANGENT = normalize(ps - p0);
		vec3 dt = normalize(pt - p0);
		NORMAL = normalize(cross(dt, TANGENT));
		if (flat_eye) {                                          // the sun sees the canvas a little further off than it is, the more so the flatter light meets it: it shades the deck, but not itself in teeth and scales
			float c = max(abs(dot(NORMAL, look)), 0.02);
			VERTEX -= look * clamp(shade_dot * 3.5 * sqrt(1.0 - c * c) / c, shade_off, shade_most);
		}
		v_cloth = normalize(transpose(mat3(INV_VIEW_MATRIX)) * (mat3(MODEL_MATRIX) * NORMAL));
		BINORMAL = dt;
		v_data = vec4(s, t, what == 2 ? ease(clamp(sail.x * 1.4 - 0.4 * s, 0.0, 1.0)) : ease(trim.z), s * (what == 2 ? roll.w : jib_roll.w));
	} else if (what == 4) {
		vec3 mid = on_yard(CUSTOM0.x, h, along, down);
		vec2 off = CUSTOM0.yz;
		float far = flat_eye ? shade_dot * 0.8 : distance(eye, mid) * dot_ * 0.6;   // a thin end is no thinner than a dot either, nor is its shadow: it broke up into dashes
		vec2 way = NORMAL.yz;
		VERTEX = mid + down * off.x + side * off.y + (down * way.x + side * way.y) * max(0.0, far - CUSTOM0.w);
		if (flat_eye && UV2.x > 0.5) {                           // the lashings round the two spars throw no shadow: in grazing light it stood on the canvas as a row of teeth
			VERTEX = mid;
		}
		TANGENT = abs(NORMAL.x) > 0.5 ? down : along;            // (its two sawn ends look along it)
		NORMAL = normalize(along * NORMAL.x + down * NORMAL.y + side * NORMAL.z);
		BINORMAL = cross(NORMAL, TANGENT);
		float s = (CUSTOM0.x - laced.x) / (laced.y - laced.x);
		v_data = vec4((s - uneven(s)) * roll.w, 0.0, 0.0, 0.0);
	} else if (what == 1) {
		vec3 a = place(CUSTOM0, h, along, down, side);
		vec3 b = place(CUSTOM1, h, along, down, side);
		float u = UV2.x;
		float len = distance(a, b);
		vec3 bow = vec3(0.0, -CUSTOM2.y, 0.0);
		if (CUSTOM1.w > 6.5 && CUSTOM1.w < 7.5) {                // T2: a side rope that was cast off is slack until it is fast again, and lies beside the mast then, not in it
			float gone = loose(CUSTOM1.xyz);
			bow = vec3(sign(CUSTOM1.x) * brought.z, 0.0, brought.z * 0.6) * sin(gone * PI);
			a.x += sign(CUSTOM1.x) * mast_round * gone;
		}
		vec3 mid = mix(a, b, u) + bow * 4.0 * u * (1.0 - u);
		vec3 way = normalize(b - a + bow * 4.0 * (1.0 - 2.0 * u));
		vec3 to_eye = flat_eye ? look : normalize(eye - mid);
		vec3 across = normalize(cross(way, to_eye) + vec3(0.00001));
		float thick = CUSTOM2.x;
		float far = distance(eye, mid);
		float least_ = flat_eye ? shade_dot * 1.4 : far * dot_ * least;   // (its shadow is no thinner than a dot of the shadow picture, or it lies there as a dashed line)
		float wide = max(thick, least_);
		int when = int(CUSTOM2.z + 0.5);                       // 1 only with the sail set, 2 only with the jib set, 3 only with the sail rolled up
		float seen = when == 1 ? smoothstep(0.45, 0.8, sail.x) : (when == 2 ? smoothstep(0.1, 0.35, trim.z) : (when == 3 ? 1.0 - smoothstep(0.0, 0.2, sail.x) : 1.0));
		bool on_cloth = CUSTOM1.w > 5.5 && CUSTOM1.w < 6.5;      // the short cords that hang on the canvas: their shadows ran down it like drips
		v_dim = flat_eye ? (on_cloth ? 0.0 : step(0.5, seen) * step(wide, thick * 1.3)) : seen * pow(thick / wide, rope_power) * (1.0 - smoothstep(rope_far.x, rope_far.y, far));   // a rope's shadow is only there where the shadow picture is fine enough for it (some 20 m): coarser, it lay on canvas and sea as a chain of dots
		if (v_dim < 0.01) {
			wide = 0.0;
		}
		float dots = wide / max(far * dot_, 0.00001);           // the strip is a dot wider on both sides than the rope: its edge fades out there (fragment), so that
		float soft = flat_eye || wide == 0.0 ? 0.0 : 2.0;        // a rope a dot wide does not break up into beads at every step of a slanting line, which the sharpened picture (FSR) made plain
		VERTEX = mid + across * wide * 0.5 * (1.0 + soft / max(dots, 0.00001)) * UV.x;
		NORMAL = normalize(cross(across, way) + across * UV.x * 0.8);
		TANGENT = way;
		BINORMAL = across;
		v_rope = vec2(dots * 0.5, UV.x * (dots + soft) * 0.5) * (flat_eye ? 1000.0 : 1.0);
		v_data = vec4(0.0, u * len - CUSTOM2.w * pulled, thick, 1.0 - smoothstep(rope_plain.x, rope_plain.y, thick / max(least_, 0.00001) * least));
	} else {
		TANGENT = normalize(cross(NORMAL, vec3(0.3, 0.9, 0.2)));
		BINORMAL = cross(NORMAL, TANGENT);
		v_data = vec4(0.0);
	}
}

// One look into the colour picture and one into the bumps, whatever this is a dot of: with looks of their own for rolled cloth, rope and
// lashings every dot of a sail near the eye paid for all of them where the drawing is done by the processor, a third of the whole picture's time.
void fragment() {
	bool cloth = what == 2 || what == 3;
	bool rope = what == 1;
	bool yard = what == 4 && UV2.x < 0.5;
	vec2 at = UV;
	float open = cloth ? smoothstep(0.0, 0.45, v_data.z) : 1.0;     // 0: rolled up, with folds and a tie round it every metre
	if (cloth && open < 0.5) {
		at = vec2(v_data.w * 0.25, mix(bands.x + 0.004, bands.y - 0.004, v_data.y));
	}
	if (rope) {
		at = vec2(v_data.y * 0.5, mix(bands.z + 0.004, 0.996, clamp(v_rope.y / max(v_rope.x, 0.001), -1.0, 1.0) * 0.5 + 0.5));
	}
	vec4 c = texture(colour, at);
	vec3 n = texture(bumps, at).rgb;
	float to = abs(fract((cloth ? v_data.w : v_data.x) + 0.5) - 0.5);   // how far from the nearest tie
	float tie = 1.0 - smoothstep(0.03, 0.045, to);
	ROUGHNESS = cloth || rope ? 0.92 : 0.8;
	SPECULAR = 0.25;
	if (cloth) {
		float up = 1.0 - open;
		vec3 set = mix(c.rgb, ROLL_MEAN, roll_pale.y * up) * mix(dye, faded, max(c.a, roll_pale.x * up)) * mix(1.0, roll_pale.z, up);
		set *= mix(mix(0.72, 1.0, smoothstep(0.03, 0.2, to)), 1.0, open);
		tie *= step(0.5, v_data.w) * (1.0 - smoothstep(0.0, 0.06, v_data.z));
		ALBEDO = mix(set, rope_colour * 0.9, tie);
		BACKLIGHT = set * through * v_data.z;
	} else if (rope) {
		n = vec3(0.5, 0.5, 1.0);
		ALBEDO = rope_colour * mix(c.rgb, ROPE_MEAN, v_data.w) * 1.6;   // a rope a dot or two wide has one plain colour: its twist would make a dotted line of it
	} else {
		ALBEDO = c.rgb * (UV2.x > 0.5 ? rope_colour * 1.5 : wood_colour * 1.6);
		if (yard) {                                              // the lashings that hold the canvas to the yard
			ALBEDO = mix(ALBEDO * mix(0.75, 1.0, smoothstep(0.04, 0.09, to)), rope_colour * ROPE_MEAN * 1.5, tie);
		}
	}
	ALPHA = rope ? clamp(v_dim, 0.0, 1.0) * clamp(min(v_rope.x + 0.5 - abs(v_rope.y), v_rope.x * 2.0), 0.0, 1.0) : 1.0;
	NORMAL_MAP = n;
}


// The same light as Godot's own (Lambert, GGX, light through the canvas), but where light only grazes the canvas its shadow map counts for
// nothing: there it holds little more than the canvas itself, seen edge on, which drew rows of scales and teeth on the sail.
void light() {
	float shade = ATTENUATION;
	if ((what == 2 || what == 3) && LIGHT_IS_DIRECTIONAL) {
		shade = mix(1.0, shade, smoothstep(graze.x, graze.y, abs(dot(normalize(v_cloth), LIGHT))));
	}
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * shade * (vec3(nl) + (what == 2 || what == 3 ? BACKLIGHT * (1.0 - nl) : vec3(0.0))) / PI;
	vec3 half_ = normalize(VIEW + LIGHT + NORMAL * 0.00001);
	float nh = clamp(dot(NORMAL, half_), 0.0, 1.0), nv = max(abs(dot(NORMAL, VIEW)), 0.0001);
	float lh = clamp(dot(LIGHT, half_), 0.0, 1.0);            // (a hair over 1 with the sun right behind the eye: below, that was not a number, and the glow made a white ball of it)
	float a = ROUGHNESS * ROUGHNESS;
	float d = a / (nh * nh * (a * a - 1.0) + 1.0);
	float f = mix(0.01, 0.5, pow(1.0 - lh, 5.0));            // (SPECULAR 0.25)
	SPECULAR_LIGHT += LIGHT_COLOR * shade * SPECULAR_AMOUNT * nl * d * d / PI * f * 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 0.0001);
}
