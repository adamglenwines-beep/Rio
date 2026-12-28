// H2: the round net, its leads, its line and the fish in it: one mesh. UV2.x is the point's number; COLOR.r (times 4) says what a corner is:
// 0 a knot of the net (UV: how far round 0 to 1, and which row from the horn), 1 the lead line round its edge and 2 the hand line (ribbons turned to the
// eye; UV: side -1 or 1, and metres along; UV2.y the next point), 3 a fish (VERTEX is its own shape, UV2.y its number).
#include "res://shaders/moments.gdshaderinc"
instance uniform vec3 water : instance_index(2) = vec3(0.0);     // how the sea lies beside the boat, in the boat's frame: height, and how it slants to +x and +z
instance uniform vec4 bend : instance_index(4) = vec4(0.0);      // a swell is bent: round this place (x, z) it curves so much along x and along z
instance uniform vec2 wet : instance_index(3) = vec2(0.0);       // x: how far the net follows that water (0 in his hands, 1 when it lands); y: how wet it is
uniform float net_rows = 28.0;
uniform float net_round = 80.0;
uniform float reach = 2.5;             // metres from the horn to the leads
uniform float cell = 0.0755;            // metres from cord to cord where the net is pulled open
uniform float cord = 0.0034;           // half as thick as a cord is drawn
uniform float far_cover = 0.5;         // how much of the light the open net stops when its cords are too fine to see
uniform float line_half = 0.0065;
uniform float lead_half = 0.0085;
uniform float least_px = 0.55;         // half as many dots wide a line is drawn at least
// (the shaders that take this in have: varying float kind, open_, depth_; varying vec3 at_)

float sea_at(vec3 p) {
	vec2 d = clamp(p.xz - bend.xy, vec2(-3.2), vec2(3.2));
	return water.x + water.y * p.x + water.z * p.z + bend.z * d.x * d.x + bend.w * d.y * d.y;
}

vec3 lifted(vec3 p) {                  // out over the water, the net goes by the water that is there
	p.y += sea_at(p) * wet.x * smoothstep(1.3, 2.6, p.x);
	return p;
}

void shape(vec3 own, vec2 uv, vec2 uv2, float k, mat4 mv, mat4 proj, vec2 screen, out vec3 pos, out vec3 nor, out float kind_, out float open_here, out float deep, out vec3 at_here) {
	int p = int(uv2.x + 0.5);
	kind_ = floor(k * 4.0 + 0.5);
	vec4 here = place(p);
	open_here = here.a;
	vec3 c = lifted(here.xyz);
	if (kind_ < 0.5) {
		int ns = int(net_round);
		int row = p / ns;
		int j = p % ns;
		vec3 up_ = place(max(row - 1, 0) * ns + j).xyz;
		vec3 dn = place(min(row + 1, int(net_rows) - 1) * ns + j).xyz;
		vec3 a = place(row * ns + (j + 1) % ns).xyz;
		vec3 b = place(row * ns + (j + ns - 1) % ns).xyz;
		vec3 n = cross(dn - up_, a - b);
		nor = length(n) > 1e-9 ? normalize(n) : vec3(0.0, 1.0, 0.0);
		pos = (mv * vec4(c, 1.0)).xyz;
		// from far off the light on the open net evens out: every fold drawn sharp from edge to middle would be the spokes of a parasol
		nor = normalize(mix(nor, vec3(0.0, nor.y < 0.0 ? -1.0 : 1.0, 0.0), 0.45 * smoothstep(12.0, 32.0, -pos.z) * smoothstep(0.35, 0.7, here.a)));
		nor = normalize(mat3(mv) * nor);
	} else if (kind_ < 2.5) {
		vec3 q = lifted(place(int(uv2.y + 0.5)).xyz);
		vec3 a = (mv * vec4(c, 1.0)).xyz;
		vec3 b = (mv * vec4(q, 1.0)).xyz;
		vec3 along = b - a;
		vec3 eye = normalize(a);
		vec3 side = cross(along, eye);
		side = length(side) > 1e-7 ? normalize(side) : vec3(1.0, 0.0, 0.0);
		float px = -a.z / (abs(proj[1][1]) * screen.y * 0.5);
		float half_ = max(kind_ < 1.5 ? lead_half : line_half, px * least_px);
		pos = a + side * uv.x * half_ - eye * half_;
		nor = normalize(-eye + side * uv.x * 0.8);
	} else {
		vec3 d = normalize(place(p + 1).xyz);
		vec3 u = abs(d.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
		vec3 s = normalize(cross(u, d));
		u = cross(d, s);
		mat3 m = mat3(s, u, d);
		c += m * own;
		pos = (mv * vec4(c, 1.0)).xyz;
		nor = normalize(mat3(mv) * (m * normalize(own * vec3(1.0, 0.5, 0.1) + vec3(0.0, 0.0001, 0.0))));
	}
	at_here = c;
	float side_x = 0.97 + (c.y > 0.0 ? 0.42 : 0.95) * c.y;          // how wide the hull is at this height: what hangs outside it may be under water
	deep = c.x > min(side_x, 1.08) || c.y < -0.45 ? sea_at(c) - c.y : -1.0;
}

// the hand line is drawn at least a dot wide; from far off, where it is much finer than that, it is fainter instead (else the net looks like a pan
// with a handle from 150 m)
float thin(float away, float proj_y, float high) {
	return clamp(pow(line_half / (away / (abs(proj_y) * high * 0.5) * least_px), 0.65), 0.12, 1.0);
}

// how much of the light the cords stop here (0 to 1): knots in a slanting mesh, more of them the further from the horn. plain: 0 = as thin as they
// are, 1 = as much as far_cover says, so that the open net can still be made out when a cord is much finer than a dot
float mesh_of(vec2 uv, vec2 dx, vec2 dy, float n, float half_, float plain) {      // n: how many slanting cords there are round it here
	mat2 m = mat2(vec2(n, n), vec2(1.0, -1.0));
	vec2 s = m * uv;
	vec2 f = min(abs(m * dx) + abs(m * dy), vec2(4.0));
	vec2 d = min(fract(s), 1.0 - fract(s));
	vec2 near = clamp((half_ - d) / max(f, vec2(0.001)) + 0.5, 0.0, 1.0);
	vec2 flat_ = vec2(clamp(mix(half_ * 2.0, max(half_ * 2.0, 1.0 - sqrt(1.0 - far_cover)), plain), 0.0, 1.0));
	vec2 c = mix(near, flat_, smoothstep(0.35, 0.9, f));
	return 1.0 - (1.0 - c.x) * (1.0 - c.y);
}

float cords(vec2 uv, float open_here, float plain) {
	float r = uv.y / (net_rows - 1.0) * reach;
	vec2 q = vec2(uv.x, r / (cell * 1.25));
	vec2 dx = dFdx(q);
	vec2 dy = dFdy(q);
	// twice as many cords each time it has become twice as wide; not at one line round it (that showed as a circle in the open net) but little by little, here sooner, there later
	float level = log2(max(r, 0.02) / reach) + 1.0 + 0.16 * sin(uv.x * TAU * 5.0 + 1.0) + 0.10 * sin(uv.x * TAU * 13.0);
	float band = clamp(floor(level), -4.0, 0.0);
	float half_ = cord / cell / clamp(open_here, 0.12, 1.0) * 1.25;
	float c = mesh_of(q, dx, dy, 208.0 * exp2(band), half_, plain);
	float t = clamp((level - band) / 0.7, 0.0, 1.0);
	if (t < 1.0 && band > -3.5) {
		c = mix(mesh_of(q, dx, dy, 104.0 * exp2(band), half_, plain), c, t);
	}
	return c;
}
