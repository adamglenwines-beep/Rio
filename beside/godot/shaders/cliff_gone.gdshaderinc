// D1 (plots, checks and cliffs run): where people have trodden or built, or something stands in the sea, the cliffs' rock sinks out of the way
// (cliff_solid.gdshader) and the ground under it, which had given way to it, comes up again (field.gdshader). Both ask here, so that they agree.
// Needs isles.gdshaderinc and wear_tex, wear_rect, cut_tex, cut_rect of the shader it is used in.
uniform sampler2D works_tex : filter_linear, repeat_disable, hint_default_black;     // red: piers, breakwalls, boat ramps, berths, green: placed buildings on land (Cliffs.keep_clear); lies as wear_tex
uniform float clear = 0.7;                     // how much more room it makes than what is built takes (metres each way)

// 0: the rock stays, 1: it is gone
float cliff_gone(vec3 p) {
	// (the points of a flat face lie up to a few metres apart, so each looks a little way round itself too)
	vec3 spot = isle_spot(p.xz);
	float worn = 0.0;
	float cut = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 q = spot.xy + (i == 0 ? vec2(0.0) : vec2(i < 3 ? clear : -clear, (i & 1) == 0 ? clear : -clear));
		worn = max(worn, textureLod(wear_tex, (q - wear_rect.xy) * wear_rect.zw, 0.0).r);
		cut = max(cut, textureLod(cut_tex, (q - cut_rect.xy) * cut_rect.zw, 0.0).r);
	}
	vec2 works = textureLod(works_tex, (spot.xy - wear_rect.xy) * wear_rect.zw, 0.0).rg;
	cut = max(cut, max(works.g, p.y < 4.5 ? works.r : 0.0) - 0.3);              // for what is in the sea only the low rock at the water makes room
	return spot.z * max(smoothstep(0.12, 0.4, worn), step(0.05, cut));
}
