shader_type spatial;
// V11 (26 Dec 2026): window glass with a room behind it. The room is not built: for each dot of the pane the shader works out where the line of
// sight would meet the walls, floor, ceiling and three see-through layers of furniture of a room 4.8 m wide, 4.2 m deep and 2.75 m high, and takes the
// colour there from a picture (tools/windows/make_rooms.py). So everything inside shifts as the camera moves, as in a real room.
// The panes of the kit are drawn in the measures of their own piece of wall: x = 0 is the middle of the window, y = 0 the floor, +z looks out.
// Which room, when it is lit: scripts/window_rooms.gd. From flat_m metres on a pane is one flat colour and none of this is worked out.
render_mode blend_mix, depth_draw_opaque, cull_back;
global uniform float sea_now;                // the one clock of all that moves by itself (scripts/sea.gd, tick): it stands still in a pause

uniform sampler2DArray rooms : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 glass : source_color = vec3(0.07, 0.08, 0.09);     // (a paint colour: Godot turns it into light, about 0.007, nearly black)
uniform vec3 abt[12];            // for each picture (a room has two, K8): how far behind the glass the two standing layers are, how high the table is
uniform vec3 far_col[12];        // for each picture: its colour seen from far away
uniform float hour = 12.0;
uniform float lamps = 0.0;       // the old way (rooms_on = false): every window glows alike at night
uniform float day = 1.0;
uniform float soft = 0.2;
uniform float strength = 1.0;
uniform float further = 1.9;
uniform float further_from = 10.0;
uniform float further_full = 45.0;
uniform float far_strength = 1.0;
uniform vec3 candle = vec3(1.0);
uniform float spread = 0.35;
uniform float warm = 0.5;
uniform float day_hint = 0.05;
uniform float day_m = 22.0;
uniform float room_m = 48.0;
uniform float flat_m = 72.0;
uniform bool rooms_on = true;

instance uniform vec4 evening = vec4(99.0, 100.0, 99.0, 100.0);     // lit at, out at; in the morning lit at, out at
instance uniform vec4 inside = vec4(0.0, 0.0, 0.5, 0.9);            // which picture (2 * room + version), which curtain, its own number from 0 to 1, how bright its lamps are

instance uniform float one_glass = 0.0;      // FPS2: 1 = all panes of a house in one mesh (scripts/house_pack.gd): what each window knows stands in its corners
varying flat vec4 inside_;       // "inside" of this pane, wherever it came from
varying vec2 at;                 // place on the pane, metres
varying vec3 look;               // from the eye to the pane, in the wall's own directions (z: into the room)
varying flat float light;        // how far it is lit now

const float W = 4.8;
const float D = 4.2;
const float H = 2.75;
const float DOTS = 102.40;       // dots of the picture for a metre of the room
// where each part lies in the picture (make_rooms.py prints these)
const vec4 BACK = vec4(0.011719, 0.023438, 0.239746, 0.274414);
const vec4 LEFT = vec4(0.274902, 0.023438, 0.209473, 0.274414);
const vec4 RIGHT = vec4(0.507812, 0.023438, 0.209473, 0.274414);
const vec4 FLOOR = vec4(0.011719, 0.344727, 0.239746, 0.418945);
const vec4 CEIL = vec4(0.538086, 0.344727, 0.179688, 0.274414);
const vec4 TOP = vec4(0.274902, 0.344727, 0.239746, 0.418945);
const vec4 NEAR_L = vec4(0.740723, 0.023438, 0.239746, 0.274414);
const vec4 FAR_L = vec4(0.741211, 0.344727, 0.239746, 0.274414);

void vertex() {
	vec3 bx = MODEL_MATRIX[0].xyz;
	float sx = length(bx);
	at = vec2(VERTEX.x * sx, VERTEX.y);
	vec3 along = bx / sx;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 out_ = normalize(MODEL_MATRIX[2].xyz);
	vec4 evening_ = evening;
	inside_ = inside;
	if (one_glass > 0.5) {
		at = UV;
		evening_ = CUSTOM0;
		inside_ = CUSTOM1;
		along = normalize(mat3(MODEL_MATRIX) * CUSTOM2.xyz);
		out_ = cross(along, up) * CUSTOM2.w;
	}
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	look = vec3(dot(v, along), dot(v, up), -dot(v, out_));
	float h = hour < 12.0 ? hour + 24.0 : hour;
	float eve = smoothstep(evening_.x, evening_.x + soft, h) * (1.0 - smoothstep(evening_.y, evening_.y + soft, h));
	float morn = smoothstep(evening_.z, evening_.z + soft, hour) * (1.0 - smoothstep(evening_.w, evening_.w + soft, hour));
	light = max(eve, morn);
}

// The pictures were painted for the screen: back to light, with lamps and flames really bright.
vec3 bright(vec3 c) {
	vec3 q = min(c, vec3(0.95));
	c = (q / 0.8) / (1.0 - q);
	return c / (1.0 + 0.30 * max(c.r, max(c.g, c.b)));
}

vec4 pic(vec4 r, vec2 uv, float room, float lod) {
	return textureLod(rooms, vec3(r.xy + clamp(uv, 0.0, 1.0) * r.zw, room), min(lod, 4.0));
}

void fragment() {
	ALBEDO = glass * COLOR.rgb;
	METALLIC = 0.3;
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	float far = length(look);
	int k = int(inside_.x + 0.5);
	float seed = inside_.z;
	if (!rooms_on) {
		EMISSION = vec3(1.0, 0.448, 0.107) * lamps;             // v1.404: (1.0, 0.70, 0.36) as paint
	} else if (light > 0.002 || (far < day_m && day_hint * day > 0.001)) {
		float s2 = fract(seed * 7.31);
		float s3 = fract(seed * 3.77);
		// lamps differ a little: some redder and dimmer, some paler
		vec3 tone = mix(vec3(1.0, 0.84, 0.62), vec3(1.0, 1.12, 1.30), 0.5 + (s2 - 0.5) * 2.0 * warm);
		float power = inside_.w * (1.0 + (s3 - 0.5) * 2.0 * spread) * light;
		int cur = int(inside_.y + 0.5);
		vec3 flat_c = far_col[k] * (cur == 3 ? 0.6 : (cur == 0 ? 1.0 : 0.9)) * far_strength;
		vec3 room_c = flat_c;
		float nearby = 1.0 - smoothstep(room_m, flat_m, far);
		if (nearby > 0.001) {
			vec2 wob = (texture(noise_tex, at * 0.30 + seed * 5.0).rg - 0.5) * 0.010;          // old glass is never quite flat
			vec3 rd = normalize(look);
			rd = normalize(vec3(rd.xy + wob, max(rd.z, 0.02)));
			vec2 p = at;
			p.x += (s2 - 0.5) * 1.5;                                                        // the window is not always in the middle of its room
			float cx = at.x;
			float rx = rd.x;
			if (seed > 0.5 && k / 2 != 1) {                                                     // half of the rooms the other way round
				rd.x = -rd.x;
				p.x = -p.x;
			}
			vec3 iv = 1.0 / rd;
			float tx = ((rd.x > 0.0 ? W * 0.5 : -W * 0.5) - p.x) * iv.x;
			float ty = ((rd.y > 0.0 ? H : 0.0) - p.y) * iv.y;
			float tz = D * iv.z;
			float t = min(tx, min(ty, tz));
			vec3 h = vec3(p, 0.0) + rd * t;
			float lod = log2(2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y) * DOTS) - 0.35;  // (how many dots of the picture one dot of the screen covers, a metre away)
			lod = max(lod, -20.0);
			vec4 r;
			vec2 uv;
			float gz;
			vec2 e;
			if (t == tz) {
				r = BACK; uv = vec2(h.x / W + 0.5, 1.0 - h.y / H); gz = rd.z;
				e = vec2(W * 0.5 - abs(h.x), min(h.y, H - h.y));
			} else if (t == ty) {
				gz = abs(rd.y);
				r = rd.y < 0.0 ? FLOOR : CEIL;
				uv = vec2(h.x / W + 0.5, rd.y < 0.0 ? 1.0 - h.z / D : h.z / D);
				e = vec2(W * 0.5 - abs(h.x), D - h.z);
			} else {
				gz = abs(rd.x);
				r = rd.x < 0.0 ? LEFT : RIGHT;
				uv = vec2(rd.x < 0.0 ? h.z / D : 1.0 - h.z / D, 1.0 - h.y / H);
				e = vec2(min(h.y, H - h.y), D - h.z);
			}
			vec3 c = bright(pic(r, uv, inside_.x, max(0.0, lod + log2(far + t) - 0.5 * log2(max(gz, 0.15)))).rgb);
			c *= 0.72 + 0.28 * smoothstep(0.0, 0.5, min(e.x, e.y));                          // the corners of a room are darker
			// furniture: the far standing layer, the near one, and the table seen from above, whichever comes first last
			float ta = abt[k].x * iv.z;
			float tb = abt[k].y * iv.z;
			float tt = rd.y < 0.0 ? (abt[k].z - p.y) * iv.y : 1000.0;
			for (int i = 0; i < 3; i++) {
				bool top_b = tt > tb;
				bool top_a = tt > ta;
				int n = i == 0 ? (top_b ? 2 : 1) : (i == 1 ? (top_b ? 1 : (top_a ? 2 : 0)) : (top_a ? 0 : 2));
				float q = n == 0 ? ta : (n == 1 ? tb : tt);
				if (q <= 0.0 || q >= t) {
					continue;
				}
				vec3 a = vec3(p, 0.0) + rd * q;
				vec2 u = vec2(a.x / W + 0.5, n == 2 ? 1.0 - a.z / D : 1.0 - a.y / H);
				if (u.x < 0.0 || u.x > 1.0 || u.y < 0.0 || u.y > 1.0) {
					continue;
				}
				vec4 s = pic(n == 0 ? NEAR_L : (n == 1 ? FAR_L : TOP), u, inside_.x, max(0.0, lod + log2(far + q)));
				c = mix(c, bright(s.rgb), smoothstep(0.12, 0.75, s.a));
			}
			// curtains hang just inside the glass
			if (cur > 0) {
				vec2 a = at + vec2(rx, rd.y) * 0.10 * iv.z;
				float yy = clamp((a.y - 0.95) / 1.45, 0.0, 1.0);
				float al;
				float fold;
				if (cur == 1) {
					float open = yy > 0.3 ? 0.36 - 0.27 * pow((yy - 0.3) / 0.7, 1.5) : 0.36 - 0.05 * smoothstep(0.3, 0.0, yy);
					al = smoothstep(open, open + 0.012, abs(a.x));
					fold = 0.5 + 0.5 * sin(abs(a.x) * 78.0 + seed * 30.0);
				} else if (cur == 2) {
					al = smoothstep(1.62, 1.60, a.y) * 0.86;
					fold = 0.5 + 0.5 * sin(a.x * 62.0 + sin(a.y * 4.0) * 0.6);
				} else {
					al = 0.985;
					fold = 0.5 + 0.5 * sin(a.x * 74.0 + sin(a.y * 3.0 + seed * 9.0) * 0.8);
				}
				fold = mix(0.5, fold, 1.0 - smoothstep(14.0, 30.0, far));                     // (the folds would shimmer from further off)
				vec3 cloth = mix(vec3(0.92, 0.72, 0.42), vec3(0.88, 0.50, 0.26), s3);
				c = mix(c, cloth * (cur == 3 ? 1.0 : 0.55) * (0.62 + 0.60 * fold), al);
			}
			// by day only a hint of the room, and only close up
			float hint = day * day_hint * (1.0 - smoothstep(day_m * 0.5, day_m, far));
			room_c = mix(flat_c, c * candle * strength * mix(1.0, further, smoothstep(further_from, further_full, far)), nearby);
			EMISSION = room_c * tone * power * (1.0 + 0.035 * sin(sea_now * 7.3 + seed * 40.0) * sin(sea_now * 3.1 + seed * 17.0)) + c * hint * (1.0 - light);
		} else {
			EMISSION = flat_c * tone * power;
		}
	}
}
