shader_type spatial;
// GULL1 (30 Dec 2026): one gull (scripts/gull_mesh.gd made it, scripts/gulls_view.gd puts them up, all in one MultiMesh). The wings beat, open and fold here, on the card.
// INSTANCE_CUSTOM: x = where in the beat (0 to 1), y = how strongly it beats, z = folded (0 in the air, 1 sitting), w = how much of it is there.
// COLOR of the instance: r = which way the head looks (0 to 1, 0.5 = ahead), g = legs out (0 to 1), b = hands drawn back (0 to 1), a = a little lighter or darker.
// UV2: x = the part: 0 body, 1 open wing, 2 folded wing, 3 legs, 4 head; y = side (1 left, -1 right).
// UV: on a wing: along it (0 shoulder, 1 tip) and across it (0 front edge, 1 back edge); on the body: x = what colour (0 white, 1 grey, 2 beak, 3 red spot, 4 legs, 5 eye).
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 white : source_color;
uniform vec3 grey : source_color;
uniform vec3 black : source_color;
uniform vec3 beak : source_color;
uniform vec3 spot : source_color;
uniform vec3 legs : source_color;
uniform vec3 eye : source_color;
uniform vec2 glide;                     // radians: arm up, hand down
uniform vec2 beat;                      // radians
uniform float late;
uniform float through;
const vec2 SHOULDER = vec2(0.05, 0.035);    // x, y
const float ARM = 0.27;                 // metres from the shoulder to the wrist

varying flat float part;
varying flat float there;
varying flat float shade;

vec2 turn(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void vertex() {
	part = UV2.x;
	there = INSTANCE_CUSTOM.w;
	shade = mix(0.92, 1.06, COLOR.a);
	float fold = INSTANCE_CUSTOM.z;
	float side = UV2.y;
	if (part > 0.5 && part < 1.5) {
		// the open wing: the arm turns at the shoulder, the hand at the wrist, a little later
		float ph = INSTANCE_CUSTOM.x * TAU;
		float amp = INSTANCE_CUSTOM.y;
		float up = sin(ph);
		float hand_up = sin(ph - late * TAU);
		float arm = glide.x + amp * beat.x * (up + 0.12);
		float hand = glide.y + amp * (beat.y * hand_up - 0.10);
		vec3 p = VERTEX;
		vec3 n = NORMAL;
		p.x *= side;
		n.x *= side;
		// folding: the whole wing swings back and in
		float shut = smoothstep(0.0, 0.8, fold);
		float back = COLOR.b * 0.35 + amp * 0.25 * max(cos(ph), 0.0);         // (on the way up the hand is drawn back)
		vec2 at = p.xy - SHOULDER;
		float over = at.x - ARM;
		if (over > 0.0) {
			vec2 h = turn(vec2(over, at.y), hand);
			at = vec2(ARM + h.x, h.y);
			n.xy = turn(n.xy, hand);
			p.z -= over * back;
		}
		at = turn(at, arm * (1.0 - shut));
		n.xy = turn(n.xy, arm * (1.0 - shut));
		vec2 lie = turn(vec2(at.x, p.z - 0.05), -shut * 1.35);                 // (seen from above)
		at.x = lie.x;
		p.z = lie.y + 0.05;
		p.xy = at + SHOULDER;
		float left = 1.0 - smoothstep(0.55, 0.85, fold);
		p = mix(vec3(SHOULDER.x, SHOULDER.y, 0.03), p, left);
		p.x *= side;
		n.x *= side;
		VERTEX = p;
		NORMAL = n;
	} else if (part > 1.5 && part < 2.5) {
		float on = smoothstep(0.45, 0.85, fold);
		VERTEX = mix(vec3(0.03 * side, 0.02, 0.0), VERTEX, on);
	} else if (part > 2.5 && part < 3.5) {
		VERTEX.y = mix(-0.03, VERTEX.y, COLOR.g);                             // drawn up into the belly
		VERTEX.xz *= COLOR.g;
	}
	if (part < 0.5 || part > 3.5) {
		// sitting, it holds its neck up; the head turns by itself
		float nk = clamp(VERTEX.z - 0.09, 0.0, 0.12);
		if (part > 3.5) {
			float a = (COLOR.r - 0.5) * 3.6;
			vec2 q = turn(VERTEX.xz - vec2(0.0, 0.215), -a);
			VERTEX.xz = q + vec2(0.0, 0.215);
			NORMAL.xz = turn(NORMAL.xz, -a);
			nk = 0.12;
		}
		VERTEX.y += fold * nk * 0.82;
		VERTEX.z -= fold * nk * 0.55;
	}
	COLOR = vec4(1.0);
}

void fragment() {
	// coming and going: a fine grain that thins out (no blending, so the order of painting does not matter)
	if (there < 0.995) {
		float g = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (g >= there) {
			discard;
		}
	}
	vec3 c = white;
	bool wing = part > 0.5 && part < 2.5;
	if (wing) {
		float s = UV.x;
		float t = UV.y;
		float soft = max(fwidth(s), 0.004);
		float tip = smoothstep(-soft, soft, s - 0.77 + 0.10 * t);              // black, slanting back along the hand
		float mirror = 1.0 - smoothstep(0.018, 0.018 + soft, length(vec2((s - 0.955) * 1.0, (t - 0.45) * 0.10)));
		bool top = FRONT_FACING || part > 1.5;
		c = top ? grey : white * 0.97;
		if (top) {
			float edge = max(fwidth(t), 0.01);
			c = mix(c, white, smoothstep(0.83 - edge, 0.83 + edge, t));        // the white edge at the back
			c *= 1.0 - 0.05 * smoothstep(0.0, 1.0, fract(t * 4.0)) * smoothstep(0.05, 0.02, edge);
		}
		c = mix(c, black, tip);
		c = mix(c, white, mirror);
		if (part < 1.5) {
			BACKLIGHT = vec3(through) * (1.0 - tip);
		}
	} else {
		float k = UV.x;
		c = k < 0.5 ? white : (k < 1.5 ? grey : (k < 2.5 ? beak : (k < 3.5 ? spot : (k < 4.5 ? legs : eye))));
	}
	ALBEDO = c * shade;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
