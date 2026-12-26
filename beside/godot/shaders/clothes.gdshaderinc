// The clothes of the people (people.gdshader, crew.gdshader): which part of the figure (UV2.x) takes which dye.

// a cloth's own colour, dyed: rgb the dye, a how much of it
const vec4 TOP[6] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(0.80, 0.93, 1.12, 0.85), vec4(1.16, 0.94, 0.68, 0.8), vec4(0.80, 0.80, 0.80, 0.85), vec4(1.12, 0.78, 0.62, 0.75), vec4(1.0, 1.0, 1.0, 0.0) };
const vec4 MEN[6] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(1.25, 0.96, 0.68, 0.95), vec4(0.95, 0.95, 0.98, 0.95), vec4(1.0, 1.0, 1.0, 0.0), vec4(0.98, 1.02, 0.74, 0.9), vec4(0.70, 0.62, 0.55, 0.95) };
const vec4 WOMEN[6] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(0.62, 0.95, 1.55, 0.97), vec4(1.20, 1.02, 0.72, 0.95), vec4(0.78, 1.15, 0.80, 0.95), vec4(1.0, 0.96, 0.94, 0.97), vec4(1.0, 1.0, 1.0, 0.0) };
const vec4 CAP[6] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(0.26, 0.34, 0.55, 0.97), vec4(0.62, 0.15, 0.11, 0.96), vec4(0.40, 0.36, 0.33, 0.95), vec4(0.95, 0.80, 0.60, 0.8), vec4(0.32, 0.41, 0.30, 0.95) };

vec3 dyed(vec3 c, vec4 d) {
	return mix(c, vec3(dot(c, vec3(0.30, 0.55, 0.15))) * d.rgb, d.a);
}

vec3 clothed(vec3 c, int p, vec3 who, bool lady) {
	if (p == 1) { c = dyed(c, TOP[int(who.r * 5.99)]); }
	else if (p == 2) { c = dyed(c, lady ? WOMEN[int(who.g * 5.99)] : MEN[int(who.g * 5.99)]); }
	else if (p == 3) { c = dyed(c, CAP[int(who.b * 5.99)]); }
	else if (p == 4) { c *= mix(vec3(1.04, 1.02, 1.0), vec3(0.80, 0.74, 0.70), fract(who.g * 7.3)); }
	return c;
}
