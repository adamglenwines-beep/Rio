#[compute]
#version 450
// BOOK3: what the small view saw, laid down in a row for the pen: first the colour of every dot (4 bytes), then how far off it is (book_eye.gd).
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D seen;
layout(set = 0, binding = 1) uniform sampler2D deep;
layout(set = 0, binding = 2, std430) writeonly buffer Out { uint o[]; };
layout(push_constant) uniform Size { ivec2 size; ivec2 pad; };

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (p.x >= size.x || p.y >= size.y) {
		return;
	}
	int i = p.y * size.x + p.x;
	o[i] = packUnorm4x8(vec4(pow(clamp(texelFetch(seen, p, 0).rgb, 0.0, 1.0), vec3(1.0 / 2.2)), 1.0));
	o[size.x * size.y + i] = floatBitsToUint(texelFetch(deep, p, 0).r);
}
