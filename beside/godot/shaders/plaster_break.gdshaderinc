// L2 (stone and quay run): where plaster has fallen off a wall. Used by the houses' plaster (plaster.gdshader) and the chapel's
// (weathered_plaster.gdshader). wall_broken: 0 = as before, 1 = on (global, set with the switch "New hillside and plaster").
// m = how far gone the plaster is here (falls off above thr); uv = metres along and up the wall.
// x = the hole, y = the sandy undercoat still on the stones round its inside, z = paler dried plaster round it outside,
// w = shade under the upper edge (below 0) and light on the lower one (above 0).
global uniform float wall_broken;

float break_rag(sampler2D nt, vec2 uv) {
	return (texture(nt, uv * 0.83 + vec2(0.31, 0.77)).g - 0.5) * 0.16 + (texture(nt, uv * 2.9 + vec2(0.63, 0.21)).b - 0.5) * 0.07;
}

vec4 plaster_break(sampler2D nt, float m, float thr, vec2 uv, vec2 dx, vec2 dy, float mx, float my) {
	float det = dx.x * dy.y - dx.y * dy.x;
	float up = abs(det) > 1e-9 ? clamp((my * dx.x - mx * dy.x) / det, -1.0, 1.0) : 0.0;      // how m changes, going up the wall
	float px = max(length(dx), length(dy));
	float lip = max(0.022, px * 0.8);
	float soft = 0.006 + px * 0.05;
	float here = m + break_rag(nt, uv);
	float above = m + up * lip + break_rag(nt, uv + vec2(0.0, lip));
	float hole = smoothstep(thr - soft, thr + soft, here);
	float hole_up = smoothstep(thr - soft, thr + soft, above);
	float close = 1.0 - smoothstep(0.03, 0.09, px);
	float under = hole * (1.0 - smoothstep(thr + 0.012, thr + 0.05, here + (texture(nt, uv * 1.37).r - 0.5) * 0.10));
	float pale = smoothstep(thr - 0.055, thr - 0.005, here) * (1.0 - hole);
	return vec4(hole, under, pale, (hole_up * (1.0 - hole) - hole * (1.0 - hole_up)) * close);
}
