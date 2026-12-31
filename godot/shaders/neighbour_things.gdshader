shader_type spatial;
// NEIGH1: everything of the neighbour town that has a plain colour or a picture of its own (trims, sills, iron, the church, stalls, crates ...) in one go.
// All pictures lie as layers in two stacks. UV2 = which layer (0: none), how rough. COLOR = its colour with the baked contact shade, as the root of the light.
uniform sampler2DArray pics : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray bumps : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float deep = 1.0;
varying flat float layer;
varying float rough;

void vertex() {
	layer = UV2.x;
	rough = UV2.y;
}

void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb;
	if (layer > 0.5) {
		c *= texture(pics, vec3(UV, layer)).rgb;
		vec2 b = texture(bumps, vec3(UV, layer)).rg * 2.0 - 1.0;
		// which way the picture lies on the thing, from one dot to the next
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec2 ux = dFdx(UV);
		vec2 uy = dFdy(UV);
		vec3 s = cross(NORMAL, py) * -ux.x + cross(px, NORMAL) * -uy.x;
		vec3 t = cross(NORMAL, py) * -ux.y + cross(px, NORMAL) * -uy.y;
		float k = inversesqrt(max(max(dot(s, s), dot(t, t)), 1e-12));
		float z = sqrt(max(0.0, 1.0 - dot(b, b)));
		b *= deep * (1.0 - smoothstep(25.0, 60.0, length(VERTEX)));
		NORMAL = normalize(NORMAL * max(z, 0.3) - s * k * b.x + t * k * b.y);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
