// D2 (plots, checks and cliffs run): where a point of a terrace wall stands. Shared by the wall and the shade at its foot.
// One two-metre stretch of wall is one instance. Its place holds: the middle of its top edge; X = from there to its right end;
// Y = one metre up the face (it leans); Z = straight out from it, shorter than 1 where the stones must keep back (a lane at its foot). INSTANCE_CUSTOM = how four things change from the middle to the
// right end (and the other way to the left): x = the lean, y = the height, z = the way it faces (radians), w = how far the middle of
// the top edge bows out (metres). COLOR.a = the height in the middle / 4 (always under 1), plus 1 where the wall stops at
// the left end of this stretch and 2 where it stops at the right end. So two
// stretches side by side share their joint exactly, at the top and at the foot, and the wall runs round a bend without a kink.
uniform float upright = 0.5;      // share of the lean the wall does without: its top stands out from the ground's edge by this much
uniform float stand_out = 0.08;   // metres the face stands in front of the ground's own face

struct Wall {
	vec3 top;      // this place along the wall's top edge
	vec3 out_dir;  // straight out from the wall here
	vec3 along;    // along the wall
	float lean;    // metres out for each metre down
	float high;    // height of the wall here
	float push;    // how far the top edge stands out from the edge of the ground
	float thick;   // how far the stones stand out, as a share
	float drawn;   // 0 = this stretch is hidden (something is built there)
};

bool free_left(float a) {
	return mod(floor(a), 2.0) > 0.5;
}

bool free_right(float a) {
	return a >= 2.0;
}

Wall wall_at(mat4 m, vec4 more, float high4, float u) {
	Wall w;
	w.drawn = step(0.01, length(m[0].xyz));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 o = normalize(vec3(m[2].x, 0.0, m[2].z) + vec3(0.0, 0.0, 1e-7));
	float turn = more.z * u;
	w.out_dir = o * cos(turn) + cross(up, o) * sin(turn);
	w.along = cross(up, w.out_dir);
	w.lean = max(0.0, -dot(m[1].xyz, o) + more.x * u);
	w.high = max(0.05, fract(high4) * 4.0 + more.y * u);
	w.push = w.lean * w.high * upright / max(0.05, 1.0 - upright);
	w.thick = length(m[2].xyz);
	w.top = m[3].xyz + m[0].xyz * u + o * more.w * (1.0 - u * u);
	return w;
}
