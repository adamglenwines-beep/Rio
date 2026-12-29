// GROUND5 (29 Dec 2026): the depth between stones, close by: how far a floor's picture slides under the eye, so that stones stand out against their joints. For paving.gdshader and ground.gdshader.
// As before, but looked up where it can be seen: the ray used to go down in 10 to 28 steps at every dot, each with a slow kind of look-up (textureGrad), though from 20 m the whole slide is one or two
// dots of the picture. Now it takes two steps for each dot of the picture's copy that is in use here, and that copy is worked out once. ht's red = height.
// Which copy of the picture a look here would use. Ask outside of every if.
float depth_lod(sampler2D ht, vec2 uv, bool held) {
	vec2 dots = uv * vec2(textureSize(ht, 0));
	vec2 dx = dFdx(dots);
	vec2 dy = dFdy(dots);
	float lod = 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-8));
	return held ? max(lod, 0.0) : lod;
}

// to_eye: x and y along the picture, z out of it. mode 1 = one look, capped; mode 2 = down the ray.
vec2 depth_slide(sampler2D ht, vec2 uv, float lod, vec3 to_eye, float depth_uv, int mode) {
	if (mode == 1) {
		return -to_eye.xy * (1.0 - textureLod(ht, uv, lod).r) * depth_uv;
	}
	vec2 all = to_eye.xy / max(to_eye.z, 0.22) * depth_uv;                          // the whole way down to the joints' floor
	float dots = length(all) * float(textureSize(ht, 0).x) * exp2(-lod);
	float layers = clamp(ceil(dots * 2.0), 2.0, mix(28.0, 10.0, clamp(to_eye.z, 0.0, 1.0)));
	float stp = 1.0 / layers;
	vec2 duv = all * stp;
	vec2 p = uv;
	float ray = 0.0;
	float d = 1.0 - textureLod(ht, p, lod).r;
	float prev_d = d;
	for (int i = 0; i < 28; i++) {
		if (ray >= d) {
			break;
		}
		prev_d = d;
		p -= duv;
		ray += stp;
		d = 1.0 - textureLod(ht, p, lod).r;
	}
	float after = d - ray;
	float before = prev_d - (ray - stp);
	float w = clamp(after / (after - before - 0.0001), 0.0, 1.0);
	return p + duv * w - uv;
}
