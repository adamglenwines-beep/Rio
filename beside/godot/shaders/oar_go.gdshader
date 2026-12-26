shader_type spatial;
// H2: the two oars while he lays them in or puts them out: rigid, each at the place and the way it has at that moment (NetShow.oars; the movement:
// tools/kit/props/gozzo_new/net/oars.py). VERTEX is the oar's own shape, along +x from the end of its handle, the blade broad along z; UV2.y: 0 the one over +x, 1 the other.
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float wood = 0.86;
#include "res://shaders/oar.gdshaderinc"
instance uniform vec3 from_a : instance_index(1) = vec3(0.0);
instance uniform vec3 way_a : instance_index(2) = vec3(1.0, 0.0, 0.0);
instance uniform vec3 broad_a : instance_index(3) = vec3(0.0, 1.0, 0.0);
instance uniform vec3 from_b : instance_index(5) = vec3(0.0);
instance uniform vec3 way_b : instance_index(6) = vec3(-1.0, 0.0, 0.0);
instance uniform vec3 broad_b : instance_index(7) = vec3(0.0, 1.0, 0.0);

void vertex() {
	bool b = UV2.y > 0.5;
	mat3 turn;
	turn[0] = b ? way_b : way_a;
	turn[2] = b ? -broad_b : -broad_a;                       // (the blade is broad along the shape's own z)
	turn[1] = cross(turn[2], turn[0]);
	VERTEX = (b ? from_b : from_a) + turn * VERTEX;
	NORMAL = turn * NORMAL;
	VERTEX.y += dipped(VERTEX);
}

void fragment() {
	vec4 t = texture(colour, UV);
	ALBEDO = t.rgb * wood;
	ROUGHNESS = t.a;
	SPECULAR = 0.35;
	NORMAL_MAP = texture(bumps, UV).rgb;
}
