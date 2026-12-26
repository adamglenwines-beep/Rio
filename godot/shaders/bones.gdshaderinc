// Y9 (26 Dec 2026, a test): a movement kept as bones (tools/kit/people/bones/pack_bones.py): where each bone lies at each moment, which four bones a point belongs to, and a few folds of the
// clothes on top. `bones`: row 0 = every bone's middle at rest; row 1 on = one moment each, two texels a bone (its turn as four numbers, where its middle is, seen from `about`), then how much of each
// fold there is. The card itself blends two rows, so a turn is blended as a turn: an arm does not grow short between two moments. `folds`: one row a point of the clothes, two texels a fold (place, direction).
// CUSTOM0: the four bones, CUSTOM1: how much of each, both as parts of 255. UV2.y: the point's row in `folds`, -1 = skin.
uniform sampler2D bones : filter_linear, repeat_disable;
uniform sampler2D folds : filter_nearest, repeat_disable;
uniform int fold_count = 0;
uniform int fold_first = 0;                                                   // where the amounts of these folds begin in a row (a man of two pieces has two lots of folds)
uniform int bone_count = 1;
uniform vec3 about = vec3(0.0);
uniform float dir_part = 0.03;
instance uniform float row : instance_index(0) = 0.0;                         // which moment: 0 = the first, 1.5 = half way from the second to the third

vec4 told(int x, vec2 one) {
	return textureLod(bones, vec2((float(x) + 0.5) * one.x, (row + 1.5) * one.y), 0.0);
}

vec3 turn(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

void bend(inout vec3 v, inout vec3 n, vec4 who, vec4 share, int cloth) {
	vec2 one = 1.0 / vec2(textureSize(bones, 0));
	if (cloth >= 0) {
		vec4 much = vec4(0.0);
		vec3 dn = vec3(0.0);
		for (int k = 0; k < fold_count; k++) {
			if ((k & 3) == 0) {
				much = told(bone_count * 2 + ((fold_first + k) >> 2), one);
			}
			v += (texelFetch(folds, ivec2(k * 2, cloth), 0).xyz * 255.0 - 128.0) / 127.0 * much[k & 3];
			dn += (texelFetch(folds, ivec2(k * 2 + 1, cloth), 0).xyz * 255.0 - 128.0) / 127.0 * much[k & 3];
		}
		n += dn / dir_part;
	}
	vec3 at = vec3(0.0);
	vec3 X = vec3(0.0);                                                       // how the three axes of the figure at rest lie now
	vec3 Y = vec3(0.0);
	vec3 Z = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		if (share[i] > 0.0) {
			int b = int(who[i] * 255.0 + 0.5) * 2;
			vec4 q = normalize(told(b, one));
			at += share[i] * (turn(q, v - texelFetch(bones, ivec2(b + 1, 0), 0).xyz) + told(b + 1, one).xyz);
			X += share[i] * turn(q, vec3(1.0, 0.0, 0.0));
			Y += share[i] * turn(q, vec3(0.0, 1.0, 0.0));
			Z += share[i] * turn(q, vec3(0.0, 0.0, 1.0));
		}
	}
	v = at + about;
	n = cross(Y, Z) * n.x + cross(Z, X) * n.y + cross(X, Y) * n.z;               // (as directions go when places are pressed or stretched)
}
