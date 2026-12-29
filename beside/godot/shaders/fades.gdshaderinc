// Y8 (26 Dec 2026): somebody who fades in or out is drawn with dots left out, one by one, and stays as solid as ever in between (see-through people sort badly: their backs show through).
// seen: 1 = all of him, 0 = nothing.
bool left_out(vec2 at, float seen) {
	return seen < 1.0 && fract(52.9829189 * fract(dot(floor(at), vec2(0.06711056, 0.00583715)))) >= seen;
}
